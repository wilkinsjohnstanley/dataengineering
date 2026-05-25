# Querying and Filtering

MongoDB's query system uses **query operators** — special keywords prefixed with `$` — to express conditions beyond simple equality. These operators let us build precise filters for finding exactly the documents we need.

---

## Comparison Operators

These operators compare a field's value against a specified value.

| Operator | Meaning                  | Example                              |
|----------|--------------------------|--------------------------------------|
| `$eq`    | Equal to                 | `{ age: { $eq: 30 } }`              |
| `$ne`    | Not equal to             | `{ status: { $ne: "inactive" } }`   |
| `$gt`    | Greater than             | `{ age: { $gt: 25 } }`              |
| `$gte`   | Greater than or equal to | `{ age: { $gte: 25 } }`             |
| `$lt`    | Less than                | `{ price: { $lt: 100 } }`           |
| `$lte`   | Less than or equal to    | `{ price: { $lte: 100 } }`          |
| `$in`    | Matches any value in an array | `{ status: { $in: ["active", "pending"] } }` |
| `$nin`   | Matches none of the values    | `{ status: { $nin: ["deleted", "archived"] } }` |

Simple equality doesn't require the `$eq` operator — `{ age: 30 }` and `{ age: { $eq: 30 } }` are equivalent.

```javascript
// Find products priced between 10 and 50 (inclusive)
db.products.find({ price: { $gte: 10, $lte: 50 } })

// Find users whose department is either Engineering or Sales
db.users.find({ department: { $in: ["Engineering", "Sales"] } })
```

---

## Logical Operators

Logical operators combine multiple conditions.

**$and** — All conditions must be true. This is usually implicit (multiple fields in a query document are ANDed automatically), but the explicit `$and` is needed when you have multiple conditions on the same field:

```javascript
// Implicit AND (different fields)
db.products.find({ price: { $gt: 10 }, category: "electronics" })

// Explicit $and (multiple conditions on the same field)
db.products.find({
  $and: [
    { price: { $gt: 10 } },
    { price: { $lt: 50 } }
  ]
})
```

**$or** — At least one condition must be true:

```javascript
// Find users in Engineering OR users older than 40
db.users.find({
  $or: [
    { department: "Engineering" },
    { age: { $gt: 40 } }
  ]
})
```

**$not** — Inverts a condition:

```javascript
// Find products where price is NOT greater than 50
db.products.find({ price: { $not: { $gt: 50 } } })
```

**$nor** — None of the conditions are true:

```javascript
// Find users who are neither in Sales nor inactive
db.users.find({
  $nor: [
    { department: "Sales" },
    { status: "inactive" }
  ]
})
```

---

## Element Operators

These check for the existence or type of a field.

**$exists** — Matches documents where a field does or doesn't exist:

```javascript
// Find documents that have a phone field
db.users.find({ phone: { $exists: true } })

// Find documents missing the phone field
db.users.find({ phone: { $exists: false } })
```

**$type** — Matches documents where a field is a specific BSON type:

```javascript
// Find documents where age is stored as a string (data quality check)
db.users.find({ age: { $type: "string" } })
```

---

## Array Operators

Operators specifically for querying array fields.

**$all** — The array must contain all specified elements (order doesn't matter):

```javascript
// Find users who have both "Python" and "MongoDB" in their skills
db.users.find({ skills: { $all: ["Python", "MongoDB"] } })
```

**$size** — The array must be exactly the specified length:

```javascript
// Find users with exactly 3 skills
db.users.find({ skills: { $size: 3 } })
```

**$elemMatch** — At least one array element must match all specified conditions. This is essential when querying arrays of embedded documents:

```javascript
// Find orders where at least one item has quantity > 5 AND price > 20
db.orders.find({
  items: {
    $elemMatch: { quantity: { $gt: 5 }, price: { $gt: 20 } }
  }
})
```

Without `$elemMatch`, MongoDB could match documents where one item has `quantity > 5` and a *different* item has `price > 20`. `$elemMatch` ensures both conditions apply to the same array element.

---

## Querying Arrays Directly

When a field contains an array, simple queries work intuitively:

```javascript
// Find users who have "Python" anywhere in their skills array
db.users.find({ skills: "Python" })
```

MongoDB checks if any element in the array matches the value. This is one of the conveniences of the document model — no joins or junction tables needed to search for values in a list.

---

## Regular Expressions

Use `$regex` to match string patterns:

```javascript
// Find users whose name starts with "A"
db.users.find({ name: { $regex: /^A/ } })

// Case-insensitive search for "alice"
db.users.find({ name: { $regex: /alice/i } })
```

Regular expression queries can be slow on large collections if they don't use a prefix pattern (like `^A`). Prefix patterns can leverage indexes; patterns like `/alice/` require a full collection scan.

---

## Combining Operators

Operators compose naturally. Here's a more complex query:

```javascript
// Find active Engineering users over 25 who know Python or JavaScript
db.users.find({
  department: "Engineering",
  status: "active",
  age: { $gt: 25 },
  skills: { $in: ["Python", "JavaScript"] }
})
```

Each field condition is ANDed together. The `$in` on the `skills` array checks if any element in the array matches any value in the specified list.
