# What is a Vector Database?

## The Problem with Traditional Databases

You already know relational databases well. They're built around structured data — rows and columns, primary keys and foreign keys, exact matches and range queries. When you write `WHERE name = 'Alice'` or `WHERE price > 100`, the database knows exactly how to find your data. Indexes on columns make these lookups fast, and the whole system is optimized for precise, deterministic queries.

But here's the question traditional databases can't answer well: **"What's similar to this?"**

Think about it. If you have a table of product descriptions and a user types "comfortable shoes for hiking," a SQL `LIKE '%comfortable shoes for hiking%'` is going to miss almost everything relevant. It only finds exact substring matches. It won't return results about "durable trail footwear" or "lightweight boots for outdoor walks" — even though those are clearly what the user is looking for. Traditional databases compare data **literally**, not **semantically**.

## Where Vector Databases Come In

A **vector database** is a database purpose-built for storing, indexing, and querying **vectors** — arrays of numbers that represent the meaning of data. Instead of matching on exact values, vector databases find data based on **similarity**.

The core idea is straightforward:

- You take your data — text, images, audio, whatever — and convert it into numerical vectors using a machine learning model (we'll cover this in detail when we talk about embeddings)
- You store those vectors in the database
- When you query, you convert your query into a vector the same way, and the database finds the **nearest neighbors** — the stored vectors that are closest to your query vector

The result is that "comfortable shoes for hiking" will return results about trail footwear, outdoor boots, and hiking gear — because their vector representations are **close together** in the mathematical space, even though the words are completely different.

## Where Vector DBs Fit in the Data Engineering Landscape

Vector databases aren't replacing your relational database or your data warehouse. They solve a different problem. Here's how to think about where they sit:

- **Relational databases (PostgreSQL, SQL Server)** — structured data, transactional workloads, exact queries
- **Data warehouses (Snowflake, BigQuery)** — analytical queries over large structured datasets
- **Document stores (MongoDB, Elasticsearch)** — semi-structured data, full-text search
- **Vector databases (Weaviate, Pinecone, Milvus)** — similarity search over unstructured data represented as vectors

In a modern data architecture, a vector database often sits alongside other systems. You might store your canonical product data in PostgreSQL, your analytics in Snowflake, and your product embeddings in a vector database to power semantic search and recommendations.

## Why Now?

Vector databases aren't a brand-new concept — nearest neighbor search has been studied for decades. But several things have converged to make them a critical part of the modern stack:

- **The rise of large language models and embedding models** — generating high-quality vector representations of text, images, and other data is now accessible and cheap
- **The explosion of unstructured data** — estimates suggest 80-90% of enterprise data is unstructured (documents, emails, images, chat logs), and organizations want to make it searchable
- **AI-powered applications** — retrieval-augmented generation (RAG), recommendation engines, and semantic search all depend on fast, scalable similarity search

If you're building data pipelines today, you'll increasingly encounter scenarios where someone asks you to make unstructured data queryable. Vector databases are how you do that.
