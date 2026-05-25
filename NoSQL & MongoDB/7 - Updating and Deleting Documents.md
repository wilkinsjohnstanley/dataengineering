# Updating and Deleting Documents

## Updating Documents

MongoDB provides several methods for modifying existing documents. All update operations require two things: a **filter** to identify which documents to update, and an **update document** that specifies what changes to make.

### updateOne()

Updates the first document that matches the filter:

```javascript
// Set Alice's department to "Data Engineering"
db.users.updateOne(
  { name: "Alice Chen" },
  { $set: { department: "Data Engineering" } }
)
```

MongoDB returns a result object:

```json
{
  "acknowledged": true,
  "matchedCount": 1,
  "modifiedCount": 1
}
```

### updateMany()

Updates all documents that match the filter:

```javascript
// Set all Marketing users to "Growth" department
db.users.updateMany(
  { department: "Marketing" },
  { $set: { department: "Growth" } }
)
```

### replaceOne()

Replaces an entire document (except the `_id` field) with a new document. Unlike `updateOne()`, this doesn't use update operators — you provide the complete replacement document:

```javascript
db.users.replaceOne(
  { name: "Bob Rivera" },
  { name: "Bob Rivera", email: "bob.rivera@newdomain.com", department: "Growth", age: 29 }
)
```

Be careful — `replaceOne()` removes any fields that aren't in the replacement document.

---

## Update Operators

Update operators are the `$`-prefixed keywords that tell MongoDB *how* to modify fields.

### $set — Set Field Values

Sets a field to a specified value. If the field doesn't exist, `$set` creates it:

```javascript
db.users.updateOne(
  { name: "Alice Chen" },
  { $set: { title: "Senior Engineer", age: 35 } }
)
```

### $unset — Remove Fields

Removes a field from a document:

```javascript
db.users.updateOne(
  { name: "Alice Chen" },
  { $unset: { title: "" } }
)
```

The value passed to `$unset` doesn't matter — it's the field name that counts.

### $inc — Increment a Value

Increases (or decreases with a negative number) a numeric field:

```javascript
// Increase age by 1
db.users.updateOne({ name: "Alice Chen" }, { $inc: { age: 1 } })

// Decrease stock by 5
db.products.updateOne({ name: "Widget" }, { $inc: { stock: -5 } })
```

### $rename — Rename a Field

Changes a field's name without altering its value:

```javascript
db.users.updateMany({}, { $rename: { "department": "team" } })
```

### $push and $pull — Modify Arrays

**$push** adds an element to an array:

```javascript
db.users.updateOne(
  { name: "Alice Chen" },
  { $push: { skills: "Kafka" } }
)
```

**$pull** removes elements from an array that match a condition:

```javascript
db.users.updateOne(
  { name: "Alice Chen" },
  { $pull: { skills: "Spark" } }
)
```

**$addToSet** adds an element only if it doesn't already exist in the array (prevents duplicates):

```javascript
db.users.updateOne(
  { name: "Alice Chen" },
  { $addToSet: { skills: "Kafka" } }
)
```

### Combining Multiple Operators

You can use multiple update operators in a single update:

```javascript
db.users.updateOne(
  { name: "Alice Chen" },
  {
    $set: { department: "Platform" },
    $inc: { age: 1 },
    $push: { skills: "Terraform" }
  }
)
```

---

## Upsert

An **upsert** inserts a new document if no document matches the filter. Enable it by passing `{ upsert: true }` as the third argument:

```javascript
db.users.updateOne(
  { email: "newuser@example.com" },
  { $set: { name: "New User", department: "Engineering" } },
  { upsert: true }
)
```

If a document with that email exists, it's updated. If not, MongoDB creates a new document with the filter fields and the `$set` fields combined.

---

## Deleting Documents

### deleteOne()

Deletes the first document that matches the filter:

```javascript
db.users.deleteOne({ name: "Dan Park" })
```

Returns:

```json
{ "acknowledged": true, "deletedCount": 1 }
```

### deleteMany()

Deletes all documents that match the filter:

```javascript
// Delete all inactive users
db.users.deleteMany({ status: "inactive" })

// Delete ALL documents in the collection (careful!)
db.users.deleteMany({})
```

Passing an empty filter `{}` to `deleteMany()` removes every document but keeps the collection itself. To remove the collection entirely (including indexes and metadata), use `db.users.drop()` instead.

---

## Common Pitfalls

- **Forgetting the update operator.** Writing `db.users.updateOne({ name: "Alice" }, { age: 35 })` without `$set` will throw an error in modern MongoDB versions. In older versions, it would replace the entire document with `{ age: 35 }`, deleting all other fields.
- **updateOne vs. updateMany.** If your filter matches multiple documents and you use `updateOne()`, only the first match is updated. Use `updateMany()` when you intend to modify all matches.
- **deleteMany with an empty filter.** `db.collection.deleteMany({})` deletes everything. Always double-check your filter before running delete operations.
