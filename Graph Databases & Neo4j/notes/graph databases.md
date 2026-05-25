# Graph DB Use Cases

- **Social Networks** — Users, friendships, follows, likes. "Friends of friends" queries are trivial.
- **Fraud Detection** — Follow chains of transactions, accounts, and devices to spot suspicious patterns.
- **Recommendation Engines** — "People who bought X also bought Y" is just a traversal.
- **Knowledge Graphs** — Connecting entities and facts into a queryable web (Google Knowledge Graph, Wikidata).
- **Network & IT Infrastructure** — Mapping servers and dependencies. "If this goes down, what's affected?"
- **Identity & Access Management** — Traversing permission chains across users, roles, and groups.
- **Supply Chain** — Tracking parts, suppliers, and logistics through connected paths.

**Common thread:** Any domain where relationships are as important as the data itself.

---

# Popular Graph Databases

| Database | Query Language | Model | Notes |
|---|---|---|---|
| **Neo4j** | Cypher | Property Graph | Most popular, large community, ACID-compliant |
| **Amazon Neptune** | Gremlin / SPARQL | Property Graph + RDF | AWS managed service, good for cloud-native apps |
| **ArangoDB** | AQL | Multi-model (graph, document, key-value) | Versatile; not graph-only |
| **TigerGraph** | GSQL | Property Graph | Built for large-scale analytics, fast parallel processing |
| **JanusGraph** | Gremlin | Property Graph | Open-source, scales on top of Cassandra/HBase |
| **Dgraph** | DQL / GraphQL | Graph-native | GraphQL-native, designed for distributed use |
| **OrientDB** | SQL-like | Multi-model | Combines graph + document; less active community now |