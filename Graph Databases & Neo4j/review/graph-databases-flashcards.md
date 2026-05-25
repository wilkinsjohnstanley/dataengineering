# Graph Databases & Neo4j — Review Flashcards

---

## Core Concepts

**Q: What are the four building blocks of a property graph?**
A: **Nodes** (entities), **Relationships** (edges between nodes), **Properties** (key-value pairs on nodes or relationships), and **Labels** (tags that categorize nodes).

---

**Q: What is a label in Neo4j?**
A: A tag applied to a node that groups it by type (e.g., `:Person`, `:Movie`). A node can have multiple labels.

---

**Q: What is a relationship type?**
A: The named category of an edge (e.g., `:KNOWS`, `:PURCHASED`). Relationship types are fixed at creation and are heavily optimized by the engine.

---

**Q: Can relationships have properties?**
A: Yes. Relationships are first-class objects and can carry their own key-value properties (e.g., a `:RATED` relationship with a `score` and `timestamp`).

---

**Q: Are relationships directed in a property graph?**
A: Yes — every relationship has a start node and an end node. However, you can traverse a relationship in *either* direction in Cypher regardless of how it was stored.

---

**Q: What is index-free adjacency?**
A: Each node stores direct pointers to its neighbor nodes, so traversing one hop is O(1) — it doesn't matter how large the database is. This is the key performance advantage of graph databases for connected-data queries.

---

**Q: What is a path in a graph?**
A: An ordered sequence of nodes and relationships connecting them.

---

**Q: What is node degree?**
A: The number of relationships a node has. **In-degree** counts incoming relationships; **out-degree** counts outgoing ones.

---

## Graph Theory

**Q: What is the difference between a directed and undirected graph?**
A: In a **directed graph**, edges have a direction (A → B ≠ B → A). In an **undirected graph**, edges have no direction (A — B).

---

**Q: What is a DAG?**
A: A **Directed Acyclic Graph** — a directed graph with no cycles. Common in dependency trees, data lineage, and workflow modeling.

---

**Q: What is a connected component?**
A: A group of nodes where every node is reachable from every other node within the group.

---

**Q: What does "centrality" measure in a graph?**
A: How "important" a node is. Common measures include degree centrality (number of connections), betweenness centrality (how often a node lies on shortest paths), and closeness centrality (average distance to all other nodes).

---

## Why Graph Databases?

**Q: What is the core performance argument for graph databases over relational databases?**
A: Relational databases handle joins by scanning, hashing, or looking up rows — cost grows with data size. Graph databases use index-free adjacency, so traversal is constant-time per hop regardless of database size. On highly connected data with deep or variable-depth traversals, graphs win significantly.

---

**Q: Name four common use cases where graph databases excel.**
A:
- **Social networks** — friends-of-friends, influence paths
- **Fraud detection** — connected rings of accounts/devices/transactions
- **Recommendation engines** — "people who bought X also bought Y" as a traversal
- **Knowledge graphs** — entities and facts as a queryable web
- Others: network/IT topology, identity & access management, supply chain

---

**Q: When should you NOT use a graph database?**
A: When your data is mostly tabular and your queries are mostly aggregations (e.g., "total sales by region by quarter"). Graph databases complement relational databases — they don't replace them.

---

## Graph Database Types

**Q: What is a property graph? How does it differ from an RDF graph?**
A: A **property graph** has nodes and relationships that both carry properties; used by Neo4j, TigerGraph. An **RDF (Resource Description Framework)** graph models everything as `(subject, predicate, object)` triples; used in semantic web and ontology work. The query languages and developer experience differ significantly (Cypher/Gremlin vs. SPARQL).

---

**Q: What query language does Neo4j use? What are some alternatives used by other graph databases?**
A: Neo4j uses **Cypher**. Alternatives include **Gremlin** (Apache TinkerPop — used by JanusGraph, Amazon Neptune) and **SPARQL** (for RDF stores).

---

## Neo4j Specifics

**Q: What is AuraDB?**
A: Neo4j's managed cloud database service.

---

**Q: What is the Bolt protocol?**
A: The binary network protocol used to connect to Neo4j (used by drivers for Java, Python, JavaScript, etc.).

---

**Q: What is APOC?**
A: A popular Neo4j plugin library ("Awesome Procedures on Cypher") with hundreds of utility procedures for data import, transformation, graph algorithms, and more.

---

**Q: Neo4j is ACID-compliant. What does ACID stand for?**
A: **Atomicity**, **Consistency**, **Isolation**, **Durability**.

---

## Cypher — Query Basics

**Q: What does a node look like in Cypher syntax? A relationship?**
A: Node: `(a:Person)` — parentheses with optional variable and label. Relationship: `-[:KNOWS]->` — square brackets between dashes/arrow, with optional variable and type.

---

**Q: What are the three core clauses in a typical read query?**
A: `MATCH` (find the pattern), `WHERE` (filter), `RETURN` (project output).

---

**Q: Write a Cypher query to find all people who acted in a movie released after 2000.**
```cypher
MATCH (p:Person)-[:ACTED_IN]->(m:Movie)
WHERE m.released > 2000
RETURN p.name, m.title
```

---

**Q: What is the difference between `CREATE` and `MERGE`?**
A: `CREATE` unconditionally creates a new node or relationship. `MERGE` is an upsert — it matches the pattern if it exists, or creates it if it doesn't.

---

**Q: What is the MERGE gotcha to watch out for?**
A: If you `MERGE` on a node with multiple properties, it only matches when *all* properties match — otherwise it creates a new node. The safe pattern is to `MERGE` on a unique key only, then `SET` other properties:
```cypher
MERGE (p:Person {email: $email})
SET p.name = $name
```

---

**Q: What is the difference between `DELETE` and `DETACH DELETE`?**
A: `DELETE` removes a node but fails if it still has relationships. `DETACH DELETE` removes the node *and* all its relationships in one operation.

---

**Q: How do you remove a property from a node? How do you remove a label?**
A: Use `REMOVE`:
```cypher
REMOVE a.email        -- removes a property
REMOVE a:Employee     -- removes a label
```

---

**Q: What does the `WITH` clause do in Cypher?**
A: Acts as a pipe between query stages — lets you compute intermediate values, filter, and pass results forward, similar to chaining in pandas or CTEs in SQL.

---

**Q: How do you write a variable-length path query in Cypher?**
A: Use `*min..max` inside the relationship brackets:
```cypher
MATCH (a:Person)-[:KNOWS*1..3]->(b)
RETURN b.name
```
This matches paths of 1 to 3 `:KNOWS` hops. Always bound the range to avoid runaway queries.

---

**Q: Why should you always use parameters (`$name`) instead of string interpolation in Cypher?**
A: Two reasons: (1) **security** — prevents Cypher injection attacks, and (2) **performance** — parameterized queries benefit from query plan caching.

---

## Cypher — CRUD Quick Reference

**Q: How do you create a relationship between two existing nodes?**
```cypher
MATCH (a:Person {name: 'Alice'}), (b:Person {name: 'Bob'})
CREATE (a)-[:KNOWS {since: 2020}]->(b)
```

---

**Q: How do you add a label to an existing node?**
```cypher
MATCH (a:Person {name: 'Alice'})
SET a:Employee
```

---

**Q: How do you delete everything in the database?**
```cypher
MATCH (n) DETACH DELETE n
```

---

**Q: How do you import data from a CSV file in Cypher?**
```cypher
LOAD CSV WITH HEADERS FROM 'file:///people.csv' AS row
MERGE (p:Person {name: row.name})
ON CREATE SET p.age = toInteger(row.age)
```

---

**Q: How do you batch large CSV imports to avoid memory issues?**
```cypher
:auto LOAD CSV WITH HEADERS FROM 'file:///big_data.csv' AS row
CALL { WITH row
  MERGE (p:Person {name: row.name})
} IN TRANSACTIONS OF 1000 ROWS
```

---

## Data Modeling

**Q: What is the most important principle of graph data modeling?**
A: **Model for your queries.** Start with the questions you need to answer, then design the graph that makes those traversals short and natural. This is the opposite of relational modeling where you normalize first.

---

**Q: When should something be a node vs. a relationship vs. a property?**
A: If you might want to query for it, count it, filter by it, or relate it to other things — make it a node or relationship. Properties are for data that describes a single entity and won't be grouped, counted, or used as a connection point. Example: `city` as a string property is fine until you want "which cities have the most engineers?" — then it should be a `(:City)` node.

---

**Q: Why should you prefer specific relationship types over generic ones?**
A: The query engine can filter by relationship type very efficiently (`:PURCHASED` vs `:VIEWED`). Generic types like `:CONNECTED_TO` with a `kind` property force the engine to evaluate a property filter on every relationship — much slower.

---

**Q: What is a supernode and why is it a problem?**
A: A **supernode** is a node with an extremely high number of relationships (e.g., a central hub node). Any traversal touching it forces the engine to consider all its relationships, creating a bottleneck. Mitigations: shard through intermediate nodes, or reconsider whether the node needs to exist at all.

---

**Q: What is the "time tree" pattern?**
A: Structuring temporal data as `(:Year)-[:HAS_MONTH]->(:Month)-[:HAS_DAY]->(:Day)` with events linked to a `:Day` node. Makes date-range queries traversable rather than requiring property filtering, and avoids a supernode on a single timestamp-bucket.

---

**Q: What is schema-optional in the context of graph databases?**
A: Graph databases like Neo4j don't enforce a rigid schema by default — you can add or omit properties freely on any node. Optional constraints (e.g., uniqueness) can be added when needed.

---

## Performance & Operations

**Q: What is an index used for in Neo4j? When is it NOT needed?**
A: Indexes speed up **property lookups** to find starting nodes (e.g., finding the `:Person` with `name = 'Alice'`). They are NOT needed for traversal — once you have a starting node, following relationships uses index-free adjacency and doesn't consult an index.

---

**Q: What does `EXPLAIN` do in Cypher? What does `PROFILE` do?**
A: `EXPLAIN` shows the execution plan without running the query. `PROFILE` runs the query and shows actual execution statistics (rows processed, db hits, etc.).

---

**Q: What is a constraint in Neo4j?**
A: A rule that enforces uniqueness or existence on a property — for example, ensuring every `:Person` has a unique `email`. Constraints also automatically create an index on the constrained property.
