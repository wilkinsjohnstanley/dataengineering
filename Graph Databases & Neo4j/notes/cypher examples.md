# Neo4j Cypher Cheat Sheet — CRUD Basics

## CREATE

```cypher
-- Create a node
CREATE (a:Person {name: 'Alice', age: 30});

-- Create multiple nodes
CREATE (b:Person {name: 'Bob', age: 25}),
       (c:Person {name: 'Carol', age: 35});

-- Create a relationship between existing nodes
MATCH (a:Person {name: 'Alice'}), (b:Person {name: 'Bob'})
CREATE (a)-[:KNOWS {since: 2020}]->(b);

-- Create nodes and relationship in one go
CREATE (a:Person {name: 'Dave'})-[:WORKS_AT {role: 'engineer'}]->(:Company {name: 'Acme'});
```

## READ

```cypher
-- Get all nodes
MATCH (n) RETURN n;

-- Get all Person nodes
MATCH (p:Person) RETURN p;

-- Filter by property
MATCH (p:Person) WHERE p.age > 28 RETURN p.name, p.age;

-- Find relationships
MATCH (a:Person)-[r:KNOWS]->(b:Person)
RETURN a.name, type(r), b.name;

-- Traverse: who does Alice know?
MATCH (a:Person {name: 'Alice'})-[:KNOWS]->(friend)
RETURN friend.name;

-- Count nodes by label
MATCH (p:Person) RETURN count(p);

-- List all labels in the database
CALL db.labels();

-- List all relationship types
CALL db.relationshipTypes();
```

## UPDATE

```cypher
-- Update a property
MATCH (a:Person {name: 'Alice'})
SET a.age = 31;

-- Add a new property
MATCH (a:Person {name: 'Alice'})
SET a.email = 'alice@example.com';

-- Add a label
MATCH (a:Person {name: 'Alice'})
SET a:Employee;

-- Update a relationship property
MATCH (a:Person {name: 'Alice'})-[r:KNOWS]->(b:Person {name: 'Bob'})
SET r.since = 2019;
```

## DELETE

```cypher
-- Delete a node (must have no relationships)
MATCH (p:Person {name: 'Dave'})
DELETE p;

-- Delete a node AND its relationships
MATCH (p:Person {name: 'Dave'})
DETACH DELETE p;

-- Delete a specific relationship
MATCH (a:Person {name: 'Alice'})-[r:KNOWS]->(b:Person {name: 'Bob'})
DELETE r;

-- Delete a property
MATCH (a:Person {name: 'Alice'})
REMOVE a.email;

-- Remove a label
MATCH (a:Person {name: 'Alice'})
REMOVE a:Employee;

-- Nuke everything (careful!)
MATCH (n) DETACH DELETE n;
```

## MERGE (Upsert)

```cypher
-- Create if not exists, match if it does
MERGE (a:Person {name: 'Alice'})
ON CREATE SET a.age = 30
ON MATCH SET a.lastSeen = date();
```

## DATA INGESTION

```cypher
-- Import from CSV
LOAD CSV WITH HEADERS FROM 'file:///people.csv' AS row
CREATE (p:Person {name: row.name, age: toInteger(row.age)});

-- Create index first for faster MERGE during imports
CREATE INDEX FOR (p:Person) ON (p.name);

-- Upsert from CSV (avoids duplicates)
LOAD CSV WITH HEADERS FROM 'file:///people.csv' AS row
MERGE (p:Person {name: row.name})
ON CREATE SET p.age = toInteger(row.age);

-- Batch large imports using periodic commit
:auto LOAD CSV WITH HEADERS FROM 'file:///big_data.csv' AS row
CALL { WITH row
  MERGE (p:Person {name: row.name})
} IN TRANSACTIONS OF 1000 ROWS;
```

## QUERY PROFILING

```cypher
-- Show execution plan without running
EXPLAIN MATCH (p:Person)-[:KNOWS*1..3]->(f)
RETURN p.name, collect(f.name);

-- Run and show actual execution stats
PROFILE MATCH (p:Person)-[:KNOWS*1..3]->(f)
RETURN p.name, collect(f.name);
```