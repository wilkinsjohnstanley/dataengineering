"""
Seed script for Neo4j intro lesson.

Loads 10 movies, their directors, and top-billed cast into a Neo4j database.
Designed to produce interesting traversals: shared actors, shared directors,
and multi-hop connections between otherwise unrelated films.

Usage:
    pip install neo4j
    python seed_movies.py

Edit URI / AUTH below to match your instance.
"""

from neo4j import GraphDatabase

URI = "bolt://localhost:7687"
AUTH = ("neo4j", "12345678")  # change me


MOVIES = [
    {
        "title": "The Matrix",
        "released": 1999,
        "directors": ["Lana Wachowski", "Lilly Wachowski"],
        "cast": [
            ("Keanu Reeves", "Neo"),
            ("Laurence Fishburne", "Morpheus"),
            ("Carrie-Anne Moss", "Trinity"),
            ("Hugo Weaving", "Agent Smith"),
            ("Joe Pantoliano", "Cypher"),
        ],
    },
    {
        "title": "The Matrix Reloaded",
        "released": 2003,
        "directors": ["Lana Wachowski", "Lilly Wachowski"],
        "cast": [
            ("Keanu Reeves", "Neo"),
            ("Laurence Fishburne", "Morpheus"),
            ("Carrie-Anne Moss", "Trinity"),
            ("Hugo Weaving", "Agent Smith"),
            ("Jada Pinkett Smith", "Niobe"),
        ],
    },
    {
        "title": "John Wick",
        "released": 2014,
        "directors": ["Chad Stahelski"],
        "cast": [
            ("Keanu Reeves", "John Wick"),
            ("Michael Nyqvist", "Viggo Tarasov"),
            ("Alfie Allen", "Iosef Tarasov"),
            ("Willem Dafoe", "Marcus"),
            ("Ian McShane", "Winston"),
        ],
    },
    {
        "title": "Pulp Fiction",
        "released": 1994,
        "directors": ["Quentin Tarantino"],
        "cast": [
            ("John Travolta", "Vincent Vega"),
            ("Samuel L. Jackson", "Jules Winnfield"),
            ("Uma Thurman", "Mia Wallace"),
            ("Bruce Willis", "Butch Coolidge"),
            ("Ving Rhames", "Marsellus Wallace"),
        ],
    },
    {
        "title": "Kill Bill: Vol. 1",
        "released": 2003,
        "directors": ["Quentin Tarantino"],
        "cast": [
            ("Uma Thurman", "The Bride"),
            ("Lucy Liu", "O-Ren Ishii"),
            ("Vivica A. Fox", "Vernita Green"),
            ("Daryl Hannah", "Elle Driver"),
            ("David Carradine", "Bill"),
        ],
    },
    {
        "title": "Inception",
        "released": 2010,
        "directors": ["Christopher Nolan"],
        "cast": [
            ("Leonardo DiCaprio", "Cobb"),
            ("Joseph Gordon-Levitt", "Arthur"),
            ("Ellen Page", "Ariadne"),
            ("Tom Hardy", "Eames"),
            ("Michael Caine", "Professor Miles"),
        ],
    },
    {
        "title": "The Dark Knight",
        "released": 2008,
        "directors": ["Christopher Nolan"],
        "cast": [
            ("Christian Bale", "Bruce Wayne"),
            ("Heath Ledger", "The Joker"),
            ("Aaron Eckhart", "Harvey Dent"),
            ("Michael Caine", "Alfred"),
            ("Gary Oldman", "Jim Gordon"),
        ],
    },
    {
        "title": "Interstellar",
        "released": 2014,
        "directors": ["Christopher Nolan"],
        "cast": [
            ("Matthew McConaughey", "Cooper"),
            ("Anne Hathaway", "Brand"),
            ("Jessica Chastain", "Murph"),
            ("Michael Caine", "Professor Brand"),
            ("Matt Damon", "Mann"),
        ],
    },
    {
        "title": "Heat",
        "released": 1995,
        "directors": ["Michael Mann"],
        "cast": [
            ("Al Pacino", "Vincent Hanna"),
            ("Robert De Niro", "Neil McCauley"),
            ("Val Kilmer", "Chris Shiherlis"),
            ("Jon Voight", "Nate"),
            ("Tom Sizemore", "Michael Cheritto"),
        ],
    },
    {
        "title": "The Irishman",
        "released": 2019,
        "directors": ["Martin Scorsese"],
        "cast": [
            ("Robert De Niro", "Frank Sheeran"),
            ("Al Pacino", "Jimmy Hoffa"),
            ("Joe Pesci", "Russell Bufalino"),
            ("Ray Romano", "Bill Bufalino"),
            ("Bobby Cannavale", "Felix DiTullio"),
        ],
    },
]


def setup_constraints(tx):
    tx.run("CREATE CONSTRAINT movie_title IF NOT EXISTS "
           "FOR (m:Movie) REQUIRE m.title IS UNIQUE")
    tx.run("CREATE CONSTRAINT person_name IF NOT EXISTS "
           "FOR (p:Person) REQUIRE p.name IS UNIQUE")


def load_movie(tx, movie):
    tx.run(
        "MERGE (m:Movie {title: $title}) "
        "SET m.released = $released",
        title=movie["title"], released=movie["released"],
    )
    for director in movie["directors"]:
        tx.run(
            "MATCH (m:Movie {title: $title}) "
            "MERGE (p:Person {name: $name}) "
            "MERGE (p)-[:DIRECTED]->(m)",
            title=movie["title"], name=director,
        )
    for actor, role in movie["cast"]:
        tx.run(
            "MATCH (m:Movie {title: $title}) "
            "MERGE (p:Person {name: $name}) "
            "MERGE (p)-[r:ACTED_IN]->(m) "
            "SET r.role = $role",
            title=movie["title"], name=actor, role=role,
        )


def wipe(tx):
    tx.run("MATCH (n) DETACH DELETE n")


def main():
    driver = GraphDatabase.driver(URI, auth=AUTH)
    driver.verify_connectivity()

    with driver.session() as session:
        print("Wiping existing data...")
        session.execute_write(wipe)

        print("Creating constraints...")
        session.execute_write(setup_constraints)

        print(f"Loading {len(MOVIES)} movies...")
        for movie in MOVIES:
            session.execute_write(load_movie, movie)
            print(f"  loaded: {movie['title']}")

        result = session.run(
            "MATCH (m:Movie) RETURN count(m) AS movies"
        ).single()
        print(f"\nDone. {result['movies']} movies in database.")

    driver.close()


if __name__ == "__main__":
    main()