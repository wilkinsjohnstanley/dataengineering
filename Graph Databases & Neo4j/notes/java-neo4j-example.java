// ============================================================
// Maven Dependency (add to pom.xml)
// ============================================================
//
// <dependency>
//     <groupId>org.neo4j.driver</groupId>
//     <artifactId>neo4j-java-driver</artifactId>
//     <version>5.27.0</version>
// </dependency>
//
// ============================================================

import org.neo4j.driver.*;

public class Neo4jExample {
    public static void main(String[] args) {
        // 1. Connect (like DriverManager.getConnection in JDBC)
        Driver driver = GraphDatabase.driver(
            "bolt://localhost:7687",
            AuthTokens.basic("neo4j", "password")
        );

        try (Session session = driver.session()) {

            // 2. Create nodes with parameterized queries
            session.run(
                "CREATE (p:Person {name: $name, age: $age})",
                Values.parameters("name", "Alice", "age", 30)
            );
            session.run(
                "CREATE (p:Person {name: $name, age: $age})",
                Values.parameters("name", "Bob", "age", 25)
            );

            // 3. Create a relationship
            session.run(
                "MATCH (a:Person {name: $from}), (b:Person {name: $to}) " +
                "CREATE (a)-[:KNOWS {since: $since}]->(b)",
                Values.parameters("from", "Alice", "to", "Bob", "since", 2020)
            );

            // 4. Query and process results
            Result result = session.run(
                "MATCH (p:Person)-[r:KNOWS]->(friend) " +
                "RETURN p.name AS person, friend.name AS friend, r.since AS since"
            );

            while (result.hasNext()) {
                Record record = result.next();
                System.out.println(
                    record.get("person").asString() + " knows " +
                    record.get("friend").asString() + " since " +
                    record.get("since").asInt()
                );
            }

        } // session auto-closes

        driver.close();
    }
}