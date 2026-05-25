# Intro to Graph Databases & Neo4j
*For students familiar with SQL and Python*

---

## 1. Why Graph Databases?

You already know how to model data with tables, foreign keys, and joins. Relational databases are excellent at what they were designed for: storing tabular data with well-defined schemas and answering aggregate questions over rows. So why bother with anything else?

The short answer is that some data is fundamentally about *connections*, and relational databases treat connections as second-class citizens. A foreign key is just a column with an implicit promise — to actually traverse it, the database has to perform a join, which means scanning, hashing, or looking up rows in another table. One join is cheap. Five joins across millions of rows starts to hurt. Ten joins, or recursive joins of unknown depth (think "find everyone within 4 hops of this person"), become genuinely painful to write and often painful to execute.

Graph databases flip the priority. Relationships are stored directly, as physical pointers between records. Traversing from one node to its neighbors is a constant-time operation regardless of how big the database is. This property — sometimes called *index-free adjacency* — is the key performance argument for graph databases on highly connected data.

The kinds of problems where graphs tend to win:

- **Social networks** — friends-of-friends, influence paths, community detection.
- **Recommendations** — "people who bought X also bought Y," collaborative filtering over a user-item graph.
- **Fraud detection** — finding rings of connected accounts, devices, or transactions.
- **Knowledge graphs** — entities and their relationships, often as a backbone for search or LLM retrieval.
- **Dependency and lineage tracking** — software dependencies, data lineage, supply chains, org charts.
- **Network and IT topology** — routers, services, permissions.

When should you *not* reach for a graph database? If your data is mostly tabular and your queries are mostly aggregations ("total sales by region by quarter"), stick with SQL or a columnar warehouse. Graph databases are not a replacement for relational databases — they are a complement, and many real systems use both.

---

## 2. Core Concepts

Graph databases use a model called the **property graph**. There are four ingredients.

**Nodes** are the entities — people, products, accounts, movies. Roughly analogous to rows in a table. Every node has an internal ID and can carry properties.

**Relationships** are the edges between nodes. Unlike foreign keys, relationships are first-class objects: they are directed, they have a type (like `FRIENDS_WITH` or `PURCHASED`), and they can carry their own properties (a `RATED` relationship might have a `score` and a `timestamp`). Every relationship has a start node and an end node, and traversing one is cheap.

**Labels** are tags applied to nodes that group them by type. A node can have multiple labels — a single node might be both `:Person` and `:Employee`. Labels are roughly analogous to table names, but more flexible because a node isn't locked into one.

**Properties** are key-value pairs attached to nodes or relationships. Values are typed (strings, numbers, booleans, lists, dates). There is no enforced schema by default, though Neo4j supports optional constraints.

If you're translating from a SQL mindset, a rough mapping looks like this: a table corresponds to a label, a row corresponds to a node, a foreign key corresponds to a relationship (but a richer one, since it can have its own properties), and a JOIN corresponds to a traversal. The mapping is rough because the graph model lets you express things that don't have clean SQL equivalents — multi-labeled nodes, relationships with properties, and variable-depth traversals being the obvious examples.

One terminology note: the property graph model used by Neo4j is different from RDF / triple stores (like Apache Jena or GraphDB), which model everything as `(subject, predicate, object)` triples and are more common in semantic web and ontology work. Both are "graph databases," but the developer experience and query languages differ significantly. We're focused on property graphs here.

---

## 3. Neo4j Specifics

Neo4j is the most widely used property graph database. A few things worth knowing about how it's put together.

Internally, Neo4j stores nodes and relationships as fixed-size records on disk, with relationships containing direct pointers to their start and end nodes. This is the implementation of index-free adjacency mentioned earlier. When you traverse from a node to its neighbors, the database doesn't consult an index — it follows pointers. The practical consequence is that traversal performance depends on the *local* density of the graph, not the *total* size of the database.

You can run Neo4j in several ways, and which you pick mostly depends on your use case:

- **Neo4j Desktop** is a local development environment with a GUI for managing database instances. Good for learning and prototyping.
- **Neo4j Aura** is the managed cloud offering. Good for production if you don't want to operate it yourself.
- **Docker** is the most common path for self-hosted deployments and CI environments.
- **Neo4j Sandbox** gives you a free, temporary cloud instance preloaded with a dataset — useful for workshops and tutorials.

Once you have an instance running, you'll typically interact with it through one of three interfaces. **Neo4j Browser** is a web UI that lets you run Cypher queries and visualize results as an interactive graph — this is what you'll see in most demos. **Neo4j Bloom** is a more polished visualization tool aimed at non-developers. **`cypher-shell`** is the command-line client, useful for scripting and CI.

One small wrinkle: a Neo4j instance can host multiple databases, and there is always a special `system` database that holds metadata (users, roles, database definitions). Most of your work happens against a "user" database — the default is called `neo4j`. You switch between them with `:use <dbname>` in the Browser.

---

## 4. Cypher: The Query Language

Cypher is to Neo4j what SQL is to Postgres. The defining feature of Cypher is that you write graph patterns using ASCII art that visually resembles the graph itself. A node is written in parentheses, `(a)`, and a relationship in square brackets between dashes and an arrow, `-[:KNOWS]->`. So the pattern "a person who knows another person" looks like `(a:Person)-[:KNOWS]->(b:Person)`. Once you internalize this notation, queries become surprisingly readable.

The fundamental query verb is `MATCH`, which finds patterns in the graph. A typical query has three parts: `MATCH` to specify the pattern, `WHERE` to filter, and `RETURN` to project the results. For example:

```cypher
MATCH (p:Person)-[:ACTED_IN]->(m:Movie)
WHERE m.released > 2000
RETURN p.name, m.title
```

This finds every person who acted in a movie released after 2000 and returns their names and the titles. Compare to the SQL equivalent, which would require a join between `person`, `acted_in`, and `movie` tables. The Cypher version reads more like a description of the shape you're looking for.

To create data, you have two main verbs. `CREATE` unconditionally creates nodes and relationships. `MERGE` is "find or create" — it tries to match the pattern, and if no match exists, it creates one. `MERGE` is enormously useful but has a famous gotcha: if you `MERGE` a node with multiple properties, it will only match a node where *all* those properties match, otherwise it creates a new one. The idiomatic pattern is to `MERGE` on a unique key first, then `SET` other properties:

```cypher
MERGE (p:Person {email: $email})
SET p.name = $name, p.updated_at = timestamp()
```

For modification, `SET` adds or updates properties, `REMOVE` drops them, and `DELETE` removes nodes or relationships. There's an important safety detail: you cannot `DELETE` a node that still has relationships attached. Use `DETACH DELETE` to remove the node and all its relationships in one go.

One of Cypher's signature features is **variable-length path matching**. Writing `-[:KNOWS*1..3]-` matches paths of one to three `KNOWS` relationships. This is the kind of query that's awkward in SQL (typically requiring recursive CTEs) and natural in Cypher. It's also where you can accidentally write very expensive queries — always bound the path length.

For more complex queries, the `WITH` clause acts like a pipe between query stages, similar to chaining in pandas or piping in shell. It lets you compute intermediate values, filter, and pass results to the next stage. Combined with aggregations (`count`, `collect`, `avg`, etc.), `WITH` is how you build up multi-step analyses.

A note on parameters, because this matters for both safety and performance: always pass values as parameters (`$name`, `$email`) rather than string-interpolating them into your query. Parameterized queries are immune to injection and benefit from query plan caching. The Python driver makes this easy.

A side-by-side comparison may help. To find friends-of-friends in SQL:

```sql
SELECT DISTINCT f2.name
FROM person p
JOIN friendship f1 ON f1.person_id = p.id
JOIN person p2 ON f1.friend_id = p2.id
JOIN friendship f2 ON f2.person_id = p2.id
JOIN person f2_person ON f2.friend_id = f2_person.id
WHERE p.name = 'Alice' AND f2_person.id != p.id;
```

In Cypher:

```cypher
MATCH (p:Person {name: 'Alice'})-[:FRIEND]->()-[:FRIEND]->(fof)
WHERE fof <> p
RETURN DISTINCT fof.name
```

The Cypher version more or less *is* a picture of the question being asked.

---

## 5. Data Modeling

Graph data modeling is one of the topics where SQL experience can actually get in the way. The temptation is to start by listing your entities, making each one a node label, and connecting them with relationships that mirror your foreign keys. You'll get a working model this way, but probably not a good one.

### 5.1 Model for Your Queries

The better starting point is to think about **the questions you need to answer**. Graph models are built around traversals, and a model that makes your common queries into short, natural traversals will outperform — and out-read — one that doesn't. Sketch the queries first, then design the graph that makes them easy.

This is a real departure from relational modeling, where you normalize first and worry about query shape later. In a graph, the shape of your model *is* the shape of your queries, so the two have to be designed together.

### 5.2 Node, Relationship, or Property?

A recurring decision is whether something should be a node, a relationship, or a property. The rough heuristic: if you might ever want to query for it, count it, or relate it to something else, it should probably be a node or a relationship rather than a property.

For example, a person's `city` could be a string property — but if you ever want to ask "which cities have the most engineers?", you're better off with a `(:Person)-[:LIVES_IN]->(:City)` structure. The same logic applies to tags, categories, and statuses. Properties are for data that describes a single entity and that you're unlikely to group, count, or connect things through.

### 5.3 Designing Relationships

Relationships themselves are worth thinking about carefully. Relationship *type* is fixed at creation and is heavily optimized by the engine, so prefer specific types (`:PURCHASED`, `:VIEWED`, `:RATED`) over generic ones (`:CONNECTED_TO`) with a `kind` property. The engine can filter by type far faster than it can filter by property.

Direction matters for storage but not for traversal — you can always traverse a relationship in either direction in Cypher, regardless of how it was created. Pick a direction that reads naturally (`(:User)-[:PURCHASED]->(:Product)` rather than the reverse) and move on.

Relationship properties are great for things like timestamps, weights, and qualifiers that describe the connection itself rather than either endpoint. A `:RATED` relationship with a `score` and `timestamp` is much more natural than a separate `:Rating` node in the middle.

### 5.4 The Supernode Trap

A trap to watch for is the **supernode**: a single node with an enormous number of relationships. If you model "every event in the system" as connected to a single `(:System)` node, that node becomes a bottleneck for any traversal that touches it — the engine has to consider all of its relationships when planning a query.

Mitigations include sharding the relationships through intermediate nodes (a `(:System)-[:HAS_DAY]->(:Day)-[:HAS_EVENT]->(:Event)` time-tree, for example), or just rethinking whether the connection is actually meaningful. Often a supernode is a sign that you're modeling a global concept that doesn't need to be a node at all.

### 5.5 Common Patterns

A few patterns come up often enough to be worth naming.

A **time tree** structures temporal data as `(:Year)-[:HAS_MONTH]->(:Month)-[:HAS_DAY]->(:Day)`, with events linked to the appropriate `:Day`. This makes range queries traversable rather than requiring filtering, and avoids the supernode problem with timestamps.

**Hierarchies** — org charts, category trees, file systems — are a natural fit for graphs. Variable-length path queries make ancestor/descendant queries trivial compared to the recursive CTEs you'd write in SQL.

**Tagging** is straightforwardly a many-to-many relationship between an entity and `:Tag` nodes. In a graph you also get cheap "find similar items by shared tags" queries for free, since similarity becomes a two-hop traversal.

### 5.6 General Advice

Start small, model around your queries, and don't be afraid to refactor as you learn what questions you're really asking. Graph schemas are easier to evolve than relational ones — the lack of an enforced schema is sometimes a footgun, but it's also a real productivity win during early development.