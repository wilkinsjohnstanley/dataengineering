# Indexing

## Why Indexes Matter

Without an index, MongoDB must perform a **collection scan** — examining every document in a collection to find the ones that match a query. For a collection with millions of documents, this is slow and resource-intensive.

An **index** is a data structure that stores a small portion of the collection's data in a sorted, easily traversable form. When a query can use an index, MongoDB looks up matching documents through the index instead of scanning the entire collection. The difference in performance can be enormous — what takes seconds with a collection scan might take milliseconds with an index.

The trade-off: indexes speed up reads but slow down writes. Every time a document is inserted, updated, or deleted, MongoDB must also update all relevant indexes. Collections with many indexes can see slower write performance.

---

## The Default _id Index

Every collection automatically has an index on the `_id` field. This is why lookups by `_id` are always fast. This index cannot be dropped.

---

## Creating Indexes

Use `createIndex()` to add an index to a collection. The argument specifies which field(s) to index and the sort direction (`1` for ascending, `-1` for descending):

```javascript
// Index on the email field (ascending)
db.users.createIndex({ email: 1 })

// Index on age (descending)
db.users.createIndex({ age: -1 })
```

The sort direction matters for range queries and for queries that sort results. For simple equality queries, the direction makes no practical difference.

---

## Compound Indexes

A **compound index** includes multiple fields. Field order matters — it determines which queries the index can support:

```javascript
// Compound index on department (ascending) and age (descending)
db.users.createIndex({ department: 1, age: -1 })
```

This index supports:
- Queries filtering on `department` alone
- Queries filtering on `department` and `age` together
- Queries sorting by `department` then `age`

It does **not** efficiently support queries filtering only on `age` — the index starts with `department`, so MongoDB can't jump straight to `age` values. This is the **prefix rule**: a compound index supports queries on any prefix of its fields, from left to right.

---

## Unique Indexes

A **unique index** ensures no two documents can have the same value for the indexed field:

```javascript
db.users.createIndex({ email: 1 }, { unique: true })
```

After this, inserting a document with a duplicate email value will fail. This is useful for enforcing business rules at the database level.

---

## Viewing and Dropping Indexes

List all indexes on a collection:

```javascript
db.users.getIndexes()
```

Drop a specific index by name:

```javascript
db.users.dropIndex("email_1")
```

The index name is typically the field name followed by the sort direction (e.g., `email_1`). You can also pass the index specification:

```javascript
db.users.dropIndex({ email: 1 })
```

Drop all indexes except `_id`:

```javascript
db.users.dropIndexes()
```

---

## Explaining Queries

The **`explain()`** method shows how MongoDB executes a query — whether it used an index, how many documents it examined, and how long it took:

```javascript
db.users.find({ email: "alice@example.com" }).explain("executionStats")
```

Key fields in the output:

- **winningPlan.stage** — `IXSCAN` means an index was used; `COLLSCAN` means a full collection scan
- **totalDocsExamined** — How many documents MongoDB looked at
- **totalKeysExamined** — How many index entries MongoDB traversed
- **executionTimeMillis** — How long the query took

If you see `COLLSCAN` on a query that runs frequently, that's a strong signal to add an index.

---

## Index Types

Beyond the standard single-field and compound indexes, MongoDB supports several specialized index types:

**Text indexes** — Enable full-text search on string fields:

```javascript
db.articles.createIndex({ content: "text" })
db.articles.find({ $text: { $search: "mongodb indexing" } })
```

**TTL (Time-To-Live) indexes** — Automatically delete documents after a specified period. Useful for session data, logs, or temporary records:

```javascript
// Documents expire 24 hours after their createdAt timestamp
db.sessions.createIndex({ createdAt: 1 }, { expireAfterSeconds: 86400 })
```

**Sparse indexes** — Only index documents that contain the indexed field. Useful when many documents don't have the field:

```javascript
db.users.createIndex({ phone: 1 }, { sparse: true })
```

---

## Indexing Best Practices

- **Index fields you query frequently.** If a field appears regularly in `find()` filters, it's a candidate for an index.
- **Don't over-index.** Each index consumes memory and slows writes. Only create indexes that serve actual query patterns.
- **Use compound indexes strategically.** A well-designed compound index can serve multiple queries. Put high-cardinality fields (many distinct values) first.
- **Use `explain()` to verify.** After adding an index, confirm it's actually being used with `explain()`.
- **Monitor index size.** Indexes must fit in RAM for optimal performance. Use `db.collection.stats()` to check index sizes.
