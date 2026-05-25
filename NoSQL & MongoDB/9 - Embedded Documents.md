# Embedded Documents

## What Are Embedded Documents?

An **embedded document** (also called a nested document or subdocument) is a document stored as a value inside another document. This is one of MongoDB's most powerful features — instead of spreading related data across multiple tables and joining them at query time, we can nest related data directly within a single document.

```javascript
{
  _id: ObjectId("64a7f2e3b1c2d3e4f5a6b7c8"),
  name: "Alice Chen",
  email: "alice@example.com",
  address: {
    street: "123 Main St",
    city: "Seattle",
    state: "WA",
    zip: "98101"
  },
  employment: {
    company: "Acme Corp",
    title: "Data Engineer",
    startDate: ISODate("2023-06-15")
  }
}
```

Here, `address` and `employment` are embedded documents. They have their own fields and structure, but they live inside the parent document rather than in separate collections.

---

## Querying Embedded Documents

### Dot Notation

To query fields within an embedded document, use **dot notation** — the parent field name, a dot, then the nested field name. The dotted path must be wrapped in quotes:

```javascript
// Find users in Seattle
db.users.find({ "address.city": "Seattle" })

// Find users with the title "Data Engineer"
db.users.find({ "employment.title": "Data Engineer" })

// Combine with operators
db.users.find({ "address.state": { $in: ["WA", "OR", "CA"] } })
```

Dot notation works to any depth:

```javascript
db.orders.find({ "shipping.address.zip": "98101" })
```

### Exact Match on Embedded Document

You can also match an entire embedded document, but it requires an **exact match** — all fields must be present, in the same order:

```javascript
// This only matches if the address has exactly these fields in this order
db.users.find({
  address: {
    street: "123 Main St",
    city: "Seattle",
    state: "WA",
    zip: "98101"
  }
})
```

In practice, dot notation is almost always preferred because it's more flexible and doesn't depend on field order.

---

## Arrays of Embedded Documents

A common pattern is storing an array of embedded documents — for example, an order with multiple line items:

```javascript
{
  _id: ObjectId("..."),
  customer: "Alice Chen",
  orderDate: ISODate("2025-01-15"),
  items: [
    { product: "Widget", quantity: 2, price: 9.99 },
    { product: "Gadget", quantity: 1, price: 24.99 },
    { product: "Doohickey", quantity: 5, price: 3.49 }
  ],
  total: 62.42
}
```

### Querying Arrays of Embedded Documents

Dot notation works with arrays — MongoDB checks each element:

```javascript
// Find orders that include a "Widget"
db.orders.find({ "items.product": "Widget" })

// Find orders with any item priced above 20
db.orders.find({ "items.price": { $gt: 20 } })
```

### $elemMatch for Multiple Conditions

When you need multiple conditions to apply to the *same* array element, use `$elemMatch`:

```javascript
// Find orders where a single item has quantity > 3 AND price < 5
db.orders.find({
  items: { $elemMatch: { quantity: { $gt: 3 }, price: { $lt: 5 } } }
})
```

Without `$elemMatch`, the query `{ "items.quantity": { $gt: 3 }, "items.price": { $lt: 5 } }` would match if *any* item has quantity > 3 and *any* item (possibly a different one) has price < 5. `$elemMatch` ensures both conditions hit the same element.

---

## Updating Embedded Documents

Use dot notation with update operators to modify specific fields within embedded documents:

```javascript
// Update Alice's city
db.users.updateOne(
  { name: "Alice Chen" },
  { $set: { "address.city": "Portland", "address.state": "OR" } }
)

// Add a field to the employment subdocument
db.users.updateOne(
  { name: "Alice Chen" },
  { $set: { "employment.level": "Senior" } }
)
```

### Updating Elements in an Array of Embedded Documents

The **positional operator `$`** identifies the first array element that matches the query condition:

```javascript
// Update the price of "Widget" in an order
db.orders.updateOne(
  { "items.product": "Widget" },
  { $set: { "items.$.price": 11.99 } }
)
```

The `$` is replaced by the index of the first matching element.

The **`$[]` operator** updates all elements in an array:

```javascript
// Apply a 10% discount to all items in an order
db.orders.updateOne(
  { _id: ObjectId("...") },
  { $mul: { "items.$[].price": 0.9 } }
)
```

The **`$[<identifier>]` filtered positional operator** updates array elements that match a condition:

```javascript
// Only discount items priced above 10
db.orders.updateOne(
  { _id: ObjectId("...") },
  { $mul: { "items.$[item].price": 0.9 } },
  { arrayFilters: [{ "item.price": { $gt: 10 } }] }
)
```

---

## Embedding vs. Referencing

MongoDB gives us two ways to model relationships:

**Embedding** — Store related data inside the document (as we've been discussing):

```javascript
// Embedded: address lives inside the user document
{
  name: "Alice",
  address: { city: "Seattle", state: "WA" }
}
```

**Referencing** — Store the related data in a separate collection and link to it by `_id`:

```javascript
// Reference: user document points to a separate address document
{ name: "Alice", addressId: ObjectId("...") }

// In a separate "addresses" collection:
{ _id: ObjectId("..."), city: "Seattle", state: "WA" }
```

### When to Embed

- The related data is always accessed together with the parent (e.g., an order and its line items)
- The relationship is one-to-one or one-to-few
- The embedded data doesn't change independently or grow without bound
- Read performance is the priority — one query gets everything

### When to Reference

- The related data is large or grows unboundedly (e.g., comments on a popular post)
- The related data is shared across many documents (e.g., a product referenced by thousands of orders)
- The related data needs to be queried or updated independently
- The document would exceed the 16 MB size limit with embedding

In practice, embedding is the default choice in MongoDB. Start with embedding and move to referencing when you hit a specific reason not to embed.
