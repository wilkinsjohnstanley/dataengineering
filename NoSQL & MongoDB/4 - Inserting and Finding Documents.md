# Inserting and Finding Documents

## Inserting Documents

MongoDB provides two main methods for inserting documents into a collection.

### insertOne()

Inserts a single document:

```javascript
db.users.insertOne({
  name: "Alice Chen",
  email: "alice@example.com",
  age: 34,
  department: "Engineering"
})
```

MongoDB returns an acknowledgment with the generated `_id`:

```json
{
  "acknowledged": true,
  "insertedId": ObjectId("64a7f2e3b1c2d3e4f5a6b7c8")
}
```

### insertMany()

Inserts multiple documents in a single operation. Pass an array of documents:

```javascript
db.users.insertMany([
  { name: "Bob Rivera", email: "bob@example.com", age: 28, department: "Marketing" },
  { name: "Carol Davis", email: "carol@example.com", age: 41, department: "Engineering" },
  { name: "Dan Park", email: "dan@example.com", age: 35, department: "Sales" }
])
```

MongoDB returns the `_id` of each inserted document:

```json
{
  "acknowledged": true,
  "insertedIds": {
    "0": ObjectId("..."),
    "1": ObjectId("..."),
    "2": ObjectId("...")
  }
}
```

By default, `insertMany()` performs an **ordered insert** — if one document fails (e.g., duplicate `_id`), it stops and doesn't insert the remaining documents. To continue inserting despite errors, pass `{ ordered: false }` as a second argument:

```javascript
db.users.insertMany(
  [doc1, doc2, doc3],
  { ordered: false }
)
```

### Things to Know About Inserts

- If the collection doesn't exist, MongoDB creates it automatically on the first insert.
- If you don't provide an `_id`, MongoDB generates an ObjectId.
- Documents don't need to share the same fields — each document is independent.
- BSON documents have a maximum size of **16 MB**.

---

## Finding Documents

The **`find()`** method retrieves documents from a collection.

### Find All Documents

With no arguments, `find()` returns every document in the collection:

```javascript
db.users.find()
```

The shell displays results in batches (typically 20 at a time). Type `it` to iterate through additional results.

To make the output readable, chain `.pretty()` (in older shell versions — `mongosh` formats output by default):

```javascript
db.users.find().pretty()
```

### findOne()

Returns a single document that matches the query. Useful when you only need one result:

```javascript
db.users.findOne({ name: "Alice Chen" })
```

If multiple documents match, `findOne()` returns the first one it encounters (based on natural order or index order).

### Find with a Query Filter

Pass a query document to `find()` to filter results. The query document specifies the conditions documents must match:

```javascript
// Find all users in Engineering
db.users.find({ department: "Engineering" })

// Find the user with a specific email
db.users.find({ email: "bob@example.com" })

// Find users who are 34 years old
db.users.find({ age: 34 })
```

### Multiple Conditions

When you include multiple fields in the query document, MongoDB treats them as an implicit **AND** — all conditions must be true:

```javascript
// Find users in Engineering who are over 30
db.users.find({ department: "Engineering", age: { $gt: 30 } })
```

### Projection — Choosing Which Fields to Return

By default, `find()` returns all fields in matching documents. The second argument to `find()` is a **projection** that controls which fields are included or excluded:

```javascript
// Return only name and email (plus _id, which is included by default)
db.users.find({}, { name: 1, email: 1 })

// Return everything except the email field
db.users.find({}, { email: 0 })

// Exclude _id explicitly
db.users.find({}, { name: 1, email: 1, _id: 0 })
```

Projections use `1` for inclusion and `0` for exclusion. You cannot mix inclusion and exclusion in the same projection (except for `_id`, which can always be explicitly excluded).

### Counting Documents

To count how many documents match a query:

```javascript
// Count all documents in the collection
db.users.countDocuments()

// Count documents matching a filter
db.users.countDocuments({ department: "Engineering" })
```
