# Efficient Cypher Queries: Indexing & Batching in Neo4j

Running Cypher queries against large datasets on a local Neo4j instance can push the database past its memory limits. This document covers how to write queries, build indexes, and configure the database to keep memory usage under control.

---

## 1. Understanding the Problem

Neo4j executes queries in-memory. When we run a Cypher query, the database holds intermediate results — matched nodes, relationships, and row sets between operators — on the JVM heap until the query completes. If a query produces more intermediate data than the heap can hold, we get an out-of-memory error and the query dies.

This is worth internalizing: **a query doesn't need to return a huge result to crash the instance.** A query that returns ten rows can still fail if, somewhere in the middle, it builds up millions of intermediate rows before filtering them down.

It helps to separate two costs:

- **Planning cost** — Neo4j figures out *how* to run the query (which indexes to use, what order to join, etc.). This is cheap and happens once per query.
- **Execution cost** — Actually running the plan. This is where memory gets consumed. The plan the database chose determines how much heap the query will need.

Our job is to write queries and build indexes such that the planner picks efficient plans, and to batch our work so we don't ask the database to hold everything in memory at once.

---

## 2. Memory Configuration

Before touching any queries, we need to know what our instance actually has to work with. The relevant settings live in `neo4j.conf`:

```
server.memory.heap.initial_size=2g
server.memory.heap.max_size=4g
server.memory.pagecache.size=2g
```

**Heap** is where query execution happens. Intermediate results, plan operators, and transaction state all live here. If heap is too small, queries crash with OOM.

**Page cache** is where Neo4j caches graph data read from disk. A larger page cache means fewer disk reads, which speeds things up but does *not* help with query-level memory pressure.

We can also set a per-transaction ceiling so that a runaway query gets killed before it takes down the whole database:

```
db.memory.transaction.max=1g
```

With this set, a single transaction that tries to use more than 1 GB of heap will be terminated with a clear error. This is much better than the JVM crashing and taking all other queries with it.

Rule of thumb for a local dev instance: give the heap at least 2 GB, and set a transaction max somewhere below half the heap size. The exact values depend on the machine.

---

## 3. Reading Query Plans

`EXPLAIN` and `PROFILE` are how we see what the planner decided to do. They're the same command with one critical difference:

- **`EXPLAIN`** shows the plan *without* running the query. Safe to use on anything — it won't touch memory or crash the instance.
- **`PROFILE`** runs the query and shows the plan with actual row counts and memory usage at each step. More useful, but don't `PROFILE` a query we already suspect will OOM.

We prepend the keyword to any query:

```cypher
EXPLAIN MATCH (c:Client)-[:PERFORMED]->(t:Transaction)
WHERE c.name = 'Alice'
RETURN t
```

### Operators to watch for

When reading a plan, these are the operators that drive memory pressure:

- **NodeByLabelScan** — Neo4j is scanning every node of a given label. On a label with millions of nodes like `:Transaction` in PaySim, this is where memory blows up. We want to see this replaced with NodeIndexSeek.
- **NodeIndexSeek** — Neo4j used an index to jump directly to the matching nodes. This is the good outcome.
- **Eager** — Neo4j has to fully materialize all rows at this point before continuing. Eager operators are unavoidable in some queries (e.g., when a write depends on a prior read), but an unexpected Eager is often a sign the query can be restructured.
- **Sort** — `ORDER BY` forces the entire result set into memory so it can be sorted. Sorting millions of rows without a `LIMIT` before the sort is a common OOM cause.
- **CollectAggregation** — `collect()` builds a list in memory. Collecting across a huge match will build a huge list.

The workflow is iterative: read the plan, identify the expensive operator, change the query or add an index, read the plan again. Don't guess at fixes — let the plan tell us what changed.

---

## 4. Indexing

Without indexes, any query that looks up a node by property value has to scan every node of that label. On PaySim's `:Transaction` label, that's a lot of nodes.

### 4.1 Creating and Verifying Indexes

We create an index on a label + property like this:

```cypher
CREATE INDEX client_id_index FOR (c:Client) ON (c.id)
```

For relationships:

```cypher
CREATE INDEX transfer_step_index FOR ()-[r:TRANSFER]-() ON (r.step)
```

For a composite index across multiple properties:

```cypher
CREATE INDEX client_name_age_index FOR (c:Client) ON (c.name, c.age)
```

To see what's currently indexed:

```cypher
SHOW INDEXES
```

Creating an index is not enough — we need to confirm the planner is actually using it. That's what `EXPLAIN` is for. If we've created an index on `Client.id` and the plan still shows `NodeByLabelScan` on `:Client`, the index isn't being used. Common reasons: the property we filtered on doesn't match the indexed property, or we're using a function on the property (`WHERE toLower(c.name) = ...`) that the index can't serve.

### 4.2 Common Indexing Mistakes

The single most common mistake is running traversal queries *before* creating the indexes that serve them. The first big `MATCH` on a million-node label without an index is usually the query that triggers the first OOM.

Before writing queries against a new dataset, we should:

1. Look at the schema and identify the properties we'll filter on.
2. Create indexes on those properties.
3. Write the queries.
4. `EXPLAIN` each query to confirm the index is being used.

---

## 5. Batching

Batching is how we handle operations that would otherwise build up too much intermediate state in a single transaction.

### 5.1 Why Batching Matters

A single Cypher query runs inside a single transaction. Everything that transaction touches — nodes read, relationships traversed, updates staged — must be held in memory until the transaction commits. If the operation is large enough, the transaction's memory footprint exceeds the heap and we OOM.

Batching splits one massive transaction into many small ones. Each small transaction commits and releases its memory before the next one starts.

### 5.2 Batching with `CALL { } IN TRANSACTIONS`

This is the mechanism Neo4j provides for breaking a write operation into chunks. The syntax:

```cypher
MATCH (t:Transaction)
CALL {
  WITH t
  SET t.flagged = false
} IN TRANSACTIONS OF 10000 ROWS
```

The outer `MATCH` streams rows into the subquery, and Neo4j commits a new transaction every 10,000 rows. The heap only ever holds one batch at a time.

Choosing a batch size is a tradeoff. Too small and we pay transaction overhead on every batch; too large and each batch risks its own OOM. For PaySim-scale work on a local instance, 1,000 to 10,000 rows is usually a safe starting range. Watch the memory usage and adjust.

Error handling: by default, if a batch fails, the batches already committed stay committed. This is usually what we want (partial progress is preserved), but it means we need to write operations that are safe to retry from the middle. Using `MERGE` instead of `CREATE` is often the right call here.

### 5.3 Avoiding Accidental Cartesian Products

A cartesian product happens when we match two patterns that aren't connected by a relationship. Neo4j produces every possible pairing — if each pattern matches a million nodes, we get a trillion rows, and the query dies.

This is usually accidental:

```cypher
MATCH (c:Client), (t:Transaction)
WHERE c.id = t.clientId
RETURN c, t
```

The comma between the two patterns means "match these independently, then pair them up." If we've built the graph properly, a `Client` and its `Transaction` should be connected by a relationship, and we should traverse it:

```cypher
MATCH (c:Client)-[:PERFORMED]->(t:Transaction)
RETURN c, t
```

`EXPLAIN` will show a `CartesianProduct` operator when this happens. If we see one and didn't mean it, rewrite the query to traverse the relationship.

---

## 6. Filtering

Filtering reduces the number of rows carried through the query, which directly reduces the memory each operator has to hold. Two mechanisms do the work: `WHERE` and `WITH`.

### `WHERE` filters at the match

`WHERE` attaches to a `MATCH` (or `OPTIONAL MATCH`, or `WITH`) and the planner pushes the filter down as close to the scan or index lookup as possible:

```cypher
MATCH (c:Client)
WHERE c.country = 'US'
RETURN c
```

If there's an index on `Client.country`, the filter happens at the index seek — we never load non-US clients into memory at all.

### `WITH` filters between stages

`WITH` is the pipe between clauses in a query. It passes a specific set of variables forward and drops everything else. We can attach a `WHERE`, `ORDER BY`, `SKIP`, or `LIMIT` to it to prune the row set before the next clause runs.

Two rules worth knowing:

- **`WITH` requires explicit aliasing for anything we want to carry forward.** Any variable not named in the `WITH` is dropped. This is deliberate — it forces us to think about what we actually need downstream.
- **`WITH` can appear almost anywhere between clauses** — after `MATCH`, `OPTIONAL MATCH`, `UNWIND`, `CALL`, or another `WITH`; before any clause that reads or writes the graph. The main place it can't appear is as the first clause of a query (unless we're passing in parameters) or after `RETURN`.

### A multi-stage example

Here's a query with several `WITH` clauses between matches, each one narrowing the row set before the next traversal:

```cypher
MATCH (c:Client)
WHERE c.country = 'US'

WITH c
LIMIT 500

MATCH (c)-[:PERFORMED]->(t:Transaction)
WHERE t.amount > 10000

WITH c, count(t) AS bigTxCount
WHERE bigTxCount > 5

MATCH (c)-[:PERFORMED]->(t2:Transaction)-[:TO]->(m:Merchant)

WITH c, m, count(t2) AS txCount
ORDER BY txCount DESC
LIMIT 100

RETURN c.id, m.name, txCount
```

Walking through this:

1. We start with all US clients, then cap at 500 via `WITH c LIMIT 500`. The next `MATCH` only fans out from those 500 nodes, not the entire US client base.
2. We count each client's large transactions. The `WITH c, count(t) AS bigTxCount WHERE bigTxCount > 5` drops any client with five or fewer large transactions before the next traversal runs — so the third `MATCH` starts from a much smaller set.
3. After the final match, we sort and take the top 100 before returning. Because the sort is bounded by `LIMIT 100`, the planner can use a top-N sort that only holds 100 rows in memory, not the full result set.

Notice that `t` (from the second `MATCH`) is not listed in `WITH c, count(t) AS bigTxCount` — it's dropped. Trying to reference `t` after that `WITH` would error out. This is the cost of the aliasing rule, and also the benefit: we're guaranteed to release memory for anything we don't explicitly carry.

Filter early, filter between stages, and the rest of the techniques in this document do the heavy lifting.