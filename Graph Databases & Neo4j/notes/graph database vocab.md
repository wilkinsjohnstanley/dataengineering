# Graph Database & Neo4j Vocabulary

## Core Graph Concepts
- **Node** — An entity in the graph (person, product, city, etc.)
- **Edge / Relationship** — A connection between two nodes; always has a type and direction
- **Property** — Key-value pair attached to a node or relationship
- **Label** — A tag on a node used to categorize it (e.g., `:Person`, `:Movie`)
- **Relationship Type** — The name/category of an edge (e.g., `:KNOWS`, `:PURCHASED`)
- **Direction** — Relationships point from one node to another; can be queried in either or both directions
- **Path** — An ordered sequence of nodes and relationships connecting them
- **Degree** — Number of relationships a node has (in-degree = incoming, out-degree = outgoing)

## Graph Theory
- **Centrality** — Measures of how "important" a node is in the graph (degree, betweenness, closeness)
- **Connected Component** — A group of nodes where every node is reachable from every other
- **Directed Graph** — Edges have a direction (A → B ≠ B → A)
- **Undirected Graph** — Edges have no direction (A — B)
- **Weighted Graph** — Edges carry a numeric value (cost, distance, strength)
- **Cycle** — A path that starts and ends at the same node
- **Connected Graph** — Every node is reachable from every other node
- **DAG (Directed Acyclic Graph)** — A directed graph with no cycles; common in dependency trees
- **Subgraph** — A subset of nodes and edges within a larger graph

## Traversal & Querying
- **Traversal** — Walking through the graph by following relationships
- **BFS (Breadth-First Search)** — Explore all neighbors before going deeper
- **DFS (Depth-First Search)** — Explore as deep as possible before backtracking
- **Shortest Path** — The fewest hops (or lowest weight) between two nodes
- **Pattern Matching** — Describing a shape of nodes/relationships for the query engine to find
- **Hop** — One step along a relationship in a traversal
- **Index-Free Adjacency** — Each node stores direct references to its neighbors; traversal is O(1) per hop

## Neo4j / Cypher Specific
- **Cypher** — Neo4j's declarative query language
- **MATCH** — Clause to find patterns in the graph
- **CREATE** — Clause to add nodes/relationships
- **MERGE** — Upsert: create if not exists, match if it does
- **SET** — Update properties or add labels
- **REMOVE** — Delete properties or labels
- **DELETE** — Remove nodes or relationships
- **DETACH DELETE** — Delete a node and all its relationships
- **WHERE** — Filter clause
- **RETURN** — Specify what to output from the query
- **Bolt** — Binary protocol used to connect to Neo4j
- **AuraDB** — Neo4j's managed cloud database service
- **APOC** — A popular Neo4j plugin library with hundreds of utility procedures

## Graph Database Types
- **Property Graph** — Nodes and edges both have properties; used by Neo4j, TigerGraph
- **RDF (Resource Description Framework)** — Triple-based model (subject-predicate-object); used in semantic web
- **SPARQL** — Query language for RDF graphs
- **Gremlin** — Traversal-based query language from Apache TinkerPop; alternative to Cypher

## Database Operations
- **Constraint** — Enforce uniqueness or existence on properties (e.g., unique names)
- **Index** — Speed up property lookups for finding starting nodes; not needed for traversal
- **Transaction** — Atomic unit of work; Neo4j is fully ACID-compliant
- **ACID** — Atomicity, Consistency, Isolation, Durability
- **Cascade** — Automatically removing related data when a node is deleted
- **Cardinality** — The number of relationships of a given type on a node

## Data Modeling
- **Schema-optional** — Graph DBs typically don't enforce a rigid schema
- **Denormalization** — Duplicating data to optimize read performance
- **Supernode** — A node with a very high number of relationships; can cause performance issues
- **Fan-out** — When a traversal hits a supernode and explodes in scope