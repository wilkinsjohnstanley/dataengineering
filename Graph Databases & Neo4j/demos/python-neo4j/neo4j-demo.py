from neo4j import GraphDatabase

# 1. Connect (like GraphDatabase.driver in Java)
driver = GraphDatabase.driver(
    "bolt://localhost:7687",
    auth=("neo4j", "password")
)

with driver.session() as session:

    # 2. Create nodes with parameterized queries
    session.run(
        "CREATE (p:Person {name: $name, age: $age})",
        name="Alice", age=30
    )
    session.run(
        "CREATE (p:Person {name: $name, age: $age})",
        name="Bob", age=25
    )

    # 3. Create a relationship
    session.run(
        "MATCH (a:Person {name: $from}), (b:Person {name: $to}) "
        "CREATE (a)-[:KNOWS {since: $since}]->(b)",
        **{"from": "Alice", "to": "Bob", "since": 2020}
    )

    # 4. Query and process results
    result = session.run(
        "MATCH (p:Person)-[r:KNOWS]->(friend) "
        "RETURN p.name AS person, friend.name AS friend, r.since AS since"
    )

    for record in result:
        print(f"{record['person']} knows {record['friend']} since {record['since']}")

# session auto-closes via `with`, driver needs explicit close
driver.close()