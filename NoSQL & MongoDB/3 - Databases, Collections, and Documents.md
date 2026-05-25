# Databases, Collections, and Documents

MongoDB organizes data in a three-level hierarchy: **databases** contain **collections**, and collections contain **documents**. If you're coming from a relational background, the rough analogy is: database → database, collection → table, document → row. But the similarities are surface-level — MongoDB's model is fundamentally different from relational tables.

---

## Databases

A **database** in MongoDB is a container for collections. A single MongoDB server can host multiple databases, each fully independent with its own collections and permissions.

To see all databases on the server:

```javascript
show dbs
```

To switch to a specific database (or create one by using it):

```javascript
use myDatabase
```

MongoDB creates a database lazily — it doesn't actually exist on disk until you insert data into it. Running `use myDatabase` followed by `show dbs` won't show `myDatabase` until it contains at least one document.

MongoDB includes a few built-in databases:

- **admin** — Used for administrative commands and authentication
- **local** — Stores data specific to the single server (replication data, etc.)
- **config** — Used internally by sharded clusters to store metadata

To see which database you're currently working in:

```javascript
db
```

To drop (delete) a database:

```javascript
db.dropDatabase()
```

---

## Collections

A **collection** is a group of documents within a database. Collections are analogous to tables in relational databases, with one critical difference: collections do not enforce a schema. Documents within the same collection can have completely different fields and structures.

To see all collections in the current database:

```javascript
show collections
```

To create a collection explicitly:

```javascript
db.createCollection("users")
```

However, collections are also created implicitly — if you insert a document into a collection that doesn't exist, MongoDB creates it automatically:

```javascript
db.products.insertOne({ name: "Widget", price: 9.99 })
// The "products" collection now exists
```

To drop a collection:

```javascript
db.users.drop()
```

---

## Documents

A **document** is the basic unit of data in MongoDB. Documents are stored in **BSON** (Binary JSON), which is a binary-encoded extension of JSON. When we interact with documents through the shell or drivers, we work with them as JSON.

A document is a set of **key-value pairs** (also called field-value pairs):

```json
{
  "_id": ObjectId("64a7f2e3b1c2d3e4f5a6b7c8"),
  "name": "Alice Chen",
  "email": "alice@example.com",
  "age": 34,
  "department": "Engineering",
  "skills": ["Python", "MongoDB", "Spark"],
  "address": {
    "city": "Seattle",
    "state": "WA"
  }
}
```

### Key-Value Pairs

Every document is composed of **key-value pairs**. The key (or field name) is always a string. The value can be any supported BSON data type:

- **String** — `"name": "Alice"`
- **Number** — integers (`"age": 34`) and doubles (`"price": 19.99`)
- **Boolean** — `"active": true`
- **Array** — `"skills": ["Python", "MongoDB"]`
- **Embedded document** (nested object) — `"address": { "city": "Seattle" }`
- **ObjectId** — `"_id": ObjectId("...")`
- **Date** — `"created": ISODate("2025-01-15T10:30:00Z")`
- **Null** — `"middleName": null`

This flexibility is a core strength of the document model. A `users` collection could contain one document with a `phone` field and another without it — no migration needed.

### The _id Field

Every document in MongoDB must have an **`_id`** field, which acts as the primary key. If you don't provide one when inserting a document, MongoDB automatically generates an **ObjectId** — a 12-byte unique identifier.

```javascript
// MongoDB generates _id automatically
db.users.insertOne({ name: "Bob" })

// Or you can provide your own
db.users.insertOne({ _id: "user_001", name: "Bob" })
```

The `_id` field is always indexed and must be unique within a collection.

### Documents vs. Rows

In a relational database, a row is flat — it has a fixed set of columns with scalar values. A MongoDB document can contain nested objects and arrays, which means related data can live together in a single document rather than being spread across multiple tables.

For example, in SQL you might have a `users` table and a separate `addresses` table joined by a foreign key. In MongoDB, the address can be embedded directly in the user document:

```json
{
  "name": "Alice Chen",
  "address": {
    "street": "123 Main St",
    "city": "Seattle",
    "state": "WA",
    "zip": "98101"
  }
}
```

This **denormalized** approach reduces the need for joins and can significantly improve read performance — at the cost of potential data duplication if the same address appears in multiple documents.

---

## How It All Fits Together

```
MongoDB Server
├── Database: "ecommerce"
│   ├── Collection: "products"
│   │   ├── Document: { _id: ..., name: "Widget", price: 9.99 }
│   │   └── Document: { _id: ..., name: "Gadget", price: 24.99, color: "blue" }
│   └── Collection: "orders"
│       └── Document: { _id: ..., customer: "Alice", items: [...] }
└── Database: "analytics"
    └── Collection: "events"
        └── Document: { _id: ..., type: "click", timestamp: ... }
```

Notice that the two product documents have different fields (`color` only exists on one). This is perfectly valid — each document is self-describing and carries its own structure.
