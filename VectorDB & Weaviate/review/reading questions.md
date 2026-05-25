# Reading Questions: Vector Databases & Weaviate

Use these questions to guide your reading. The answers are in the notes — find them and put them in your own words.

---

## Vector Databases & Unstructured Data

1. What kind of question can a vector database answer well that a traditional relational database struggles with, and why does SQL `LIKE` fall short?
2. Where does a vector database fit alongside relational databases, warehouses, and document stores in a modern data architecture?
3. What is unstructured data, roughly how much of enterprise data is unstructured, and why has it historically been hard to query at scale?

## Embeddings

4. What is an embedding, and what property makes similarity search possible?
5. How are embeddings typically generated in practice? (Do you train your own model?)
6. What are the key limitations of embeddings to be aware of?
7. Why is the choice of embedding model one of the most consequential decisions in a vector pipeline?

## Similarity Search & ANN

8. What does "distance" mean in a vector space, and when would you use cosine similarity vs Euclidean distance?
9. Why doesn't exact (brute-force) nearest neighbor search scale, and what tradeoff does ANN make to solve this?
10. At a high level, how does HNSW work, and why is it the default in many vector databases?
11. What is recall, and how does it relate to query speed?

## Weaviate Fundamentals

12. What are Weaviate's key differentiators compared to other vector databases?
13. What is built-in vectorization, and how does it simplify a data pipeline?
14. What is hybrid search, and why is it useful?

## Schema and Data Objects

15. Why does Weaviate require a schema, and what is a collection?
16. What is a vectorizer module, and which one runs locally without external API calls?
17. By default, what text does Weaviate include when generating a vector? What does `skip_vectorization` do, and why is "what to vectorize" an important design decision?
18. Why are batch imports important for anything beyond toy datasets?

## Querying

19. What is the difference between `nearText` and `nearVector`, and when would you use each?
20. What is hybrid search in Weaviate, what does the `alpha` parameter control, and give an example where hybrid catches results that pure vector search would miss.
21. How do filters interact with vector search in Weaviate (before, during, or after similarity search), and why does this matter?