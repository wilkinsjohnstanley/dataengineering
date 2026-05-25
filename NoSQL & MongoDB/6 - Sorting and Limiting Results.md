# Sorting and Limiting Results

When querying MongoDB, we often need to control the order and quantity of results. The **`sort()`**, **`limit()`**, and **`skip()`** methods handle this, and they can be chained together with `find()` to shape the result set.

---

## Sorting

The **`sort()`** method orders the results by one or more fields. Pass a document where each field is set to `1` (ascending) or `-1` (descending):

```javascript
// Sort users by age, youngest first
db.users.find().sort({ age: 1 })

// Sort users by age, oldest first
db.users.find().sort({ age: -1 })
```

### Sorting by Multiple Fields

When sorting by multiple fields, MongoDB applies them in order — it sorts by the first field, then breaks ties with the second:

```javascript
// Sort by department (A-Z), then by age (oldest first) within each department
db.users.find().sort({ department: 1, age: -1 })
```

### Sorting with a Query

`sort()` is chained after `find()`, so it works with any query filter:

```javascript
// Find all Engineering users, sorted by name alphabetically
db.users.find({ department: "Engineering" }).sort({ name: 1 })
```

---

## Limiting Results

The **`limit()`** method restricts the number of documents returned:

```javascript
// Return only the first 5 users
db.users.find().limit(5)

// Find the 3 most expensive products
db.products.find().sort({ price: -1 }).limit(3)
```

`limit(0)` is equivalent to no limit — it returns all matching documents.

---

## Skipping Results

The **`skip()`** method skips a specified number of documents before returning results. Combined with `limit()`, this enables pagination:

```javascript
// Skip the first 10 results, then return the next 5
db.users.find().skip(10).limit(5)
```

### Pagination Pattern

A common pattern for paginating results:

```javascript
const pageSize = 10
const pageNumber = 3  // zero-indexed: page 0, 1, 2, ...

db.products.find()
  .sort({ name: 1 })
  .skip(pageNumber * pageSize)
  .limit(pageSize)
```

**A word of caution:** `skip()` becomes inefficient on large collections because MongoDB still has to scan through the skipped documents. For high-volume pagination, consider **range-based pagination** — using a query filter based on the last seen value (e.g., `{ _id: { $gt: lastSeenId } }`) instead of `skip()`.

---

## Chaining Order

When chaining `sort()`, `limit()`, and `skip()`, MongoDB always applies them in this order regardless of the order you write them:

1. **sort** — Order the documents
2. **skip** — Skip past the specified count
3. **limit** — Return up to the specified count

So these two lines produce identical results:

```javascript
db.users.find().sort({ age: 1 }).skip(5).limit(10)
db.users.find().limit(10).skip(5).sort({ age: 1 })
```

That said, writing them in the logical order (`sort` → `skip` → `limit`) makes the intent clearer.

---

## Practical Examples

```javascript
// The 5 newest users (assuming a createdAt field)
db.users.find().sort({ createdAt: -1 }).limit(5)

// The cheapest product in the "electronics" category
db.products.findOne({ category: "electronics" }, {}, { sort: { price: 1 } })
// Or equivalently:
db.products.find({ category: "electronics" }).sort({ price: 1 }).limit(1)

// Page 2 of users sorted by name, 20 per page
db.users.find().sort({ name: 1 }).skip(20).limit(20)
```
