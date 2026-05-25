package com.example;


import org.springframework.data.neo4j.repository.Neo4jRepository;
import org.springframework.data.neo4j.repository.query.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;


public interface PersonRepository extends Neo4jRepository<Person, Long> {

    // Derived query method (like Spring Data JPA)
    List<Person> findByCity(String city);

    List<Person> findByAgeBetween(int min, int max);

    // Custom Cypher query
    @Query("MATCH (p:Person {name: $name})-[:KNOWS]->(friend) RETURN friend")
    List<Person> findFriendsOf(@Param("name") String name);

    // Friends of friends
    @Query("MATCH (p:Person {name: $name})-[:KNOWS*2]->(foaf) RETURN DISTINCT foaf")
    List<Person> findFriendsOfFriendsOf(@Param("name") String name);
}