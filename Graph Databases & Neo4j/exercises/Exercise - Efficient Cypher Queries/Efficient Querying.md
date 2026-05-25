# Exercise: Efficient Cypher Queries

This exercise gives us hands-on practice with indexing, batching, and filtering against the RevStore dataset. At every step, we'll use `EXPLAIN` (and sometimes `PROFILE`) to see exactly what the planner is doing and how our changes affect the plan.

The graph has `User`, `Product`, and `Merchant` nodes, with `:PURCHASED`, `:RETURNED`, and `:REVIEWED` relationships between users and products.

---

## Part 1: Indexing

The import script created indexes on `User.id`, `Product.id`, and `Merchant.id`. We'll work with a *different* property to see what happens without an index and how the plan changes once we add one.

### 1.1 Baseline — Querying Without an Index

Confirm the current indexes:

```cypher
SHOW INDEXES
```

Now query products by category — a property that isn't indexed:

```cypher
EXPLAIN
MATCH (p:Product)
WHERE p.category = 'Electronics'
RETURN p
```

Look at the plan and note:
- The operator used to find products (should be `NodeByLabelScan`)
- The estimated row count flowing out of that operator

### 1.2 Add an Index and Re-check the Plan

Create an index on `Product.category`:

```cypher
CREATE INDEX product_category_index FOR (p:Product) ON (p.category)
```

Verify it exists:

```cypher
SHOW INDEXES
```

Now `EXPLAIN` the same query from 1.1:

```cypher
EXPLAIN
MATCH (p:Product)
WHERE p.category = 'Electronics'
RETURN p
```

Compare this plan to the previous one. The `NodeByLabelScan` should now be a `NodeIndexSeek`, and the estimated row count at that step should be lower.

---

## Part 2: Batching

### 2.1 The Unbatched Write

Write a single-transaction update that flags every purchase as not-yet-reviewed:

```cypher
EXPLAIN
MATCH (u:User)-[r:PURCHASED]->(p:Product)
SET r.reviewed = false
```

Look at the plan and note the row count flowing into the `SetProperty` operator. Every one of those rows lives in the same transaction.

### 2.2 Add `CALL { } IN TRANSACTIONS`

Rewrite the same update to commit in batches:

```cypher
EXPLAIN
MATCH (u:User)-[r:PURCHASED]->(p:Product)
CALL (r) {
  SET r.reviewed = false
} IN TRANSACTIONS OF 500 ROWS
```

Look at the plan — there should now be a `TransactionForeach` (or similar) operator wrapping the `SET`. That's the batching boundary.

### 2.3 Batch Size Tuning

Run the batched write with a small batch size:

```cypher
MATCH (u:User)-[r:PURCHASED]->(p:Product)
CALL (r) {
  SET r.reviewed = true
} IN TRANSACTIONS OF 50 ROWS
```

Then again with a larger one:

```cypher
MATCH (u:User)-[r:PURCHASED]->(p:Product)
CALL (r) {
  SET r.reviewed = false
} IN TRANSACTIONS OF 2000 ROWS
```

Compare the `EXPLAIN` output for each. The plan structure is the same; what changes is how many rows each committed transaction carries.

### 2.4 Avoiding a Cartesian Product

Write a query that tries to find users and the products they've reviewed, but uses two disconnected `MATCH` patterns:

```cypher
EXPLAIN
MATCH (u:User), (p:Product)
WHERE u.id = 'U001'
RETURN u, p
```

Look at the plan — there should be a `CartesianProduct` operator. Every `User` matching the filter gets paired with every `Product` in the graph.

Now rewrite the query to traverse an actual relationship:

```cypher
EXPLAIN
MATCH (u:User {id: 'U001'})-[:PURCHASED]->(p:Product)
RETURN u, p
```

`EXPLAIN` this one. The `CartesianProduct` is gone, replaced by an `Expand(All)` (or similar) that walks the relationship.

---

## Part 3: Filtering

### 3.1 `WHERE` Placement and Predicate Pushdown

Write a query that filters on the indexed `Product.category` property:

```cypher
EXPLAIN
MATCH (p:Product)
WHERE p.category = 'Electronics'
RETURN p
```

Look at the plan — the filter is fused into the `NodeIndexSeek`. There's no separate `Filter` operator.

Now force the filter to happen after the scan by applying a function to the property:

```cypher
EXPLAIN
MATCH (p:Product)
WHERE toLower(p.category) = 'electronics'
RETURN p
```

The plan now shows a `NodeByLabelScan` followed by a separate `Filter` operator. The index can't be used because the planner doesn't know what `toLower()` will produce.

### 3.2 Using `WITH` to Prune Between Stages

Write a multi-stage query that finds products purchased by users who joined in 2024, with no pruning between stages:

```cypher
EXPLAIN
MATCH (u:User)
MATCH (u)-[:PURCHASED]->(p:Product)
WHERE u.signup_date >= date('2024-01-01')
RETURN u, p
```

Look at the row count flowing through each operator — the `Expand(All)` for `:PURCHASED` runs against every user before the date filter gets applied.

Now add a `WITH` that filters users before the traversal:

```cypher
EXPLAIN
MATCH (u:User)
WHERE u.signup_date >= date('2024-01-01')
WITH u
MATCH (u)-[:PURCHASED]->(p:Product)
RETURN u, p
```

Compare the two plans. The second one expands relationships only from users that passed the date filter.

### 3.3 `WITH ... LIMIT` to Cap Intermediate Results

Extend the query from 3.2 with a `LIMIT` after the filter:

```cypher
EXPLAIN
MATCH (u:User)
WHERE u.signup_date >= date('2024-01-01')
WITH u
LIMIT 10
MATCH (u)-[:PURCHASED]->(p:Product)
RETURN u, p
```

Look at the plan — the `Limit` operator caps the user rows before the `:PURCHASED` expansion runs. The downstream row estimates drop accordingly.