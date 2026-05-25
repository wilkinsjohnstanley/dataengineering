# Introduction to Weaviate

## What is Weaviate?

**Weaviate** is an open-source vector database designed to store data objects alongside their vector representations and enable fast similarity search at scale. It's written in Go, which gives it strong performance characteristics, and it provides a rich set of features beyond basic vector storage and retrieval.

There are several vector databases on the market — Pinecone, Milvus, Qdrant, Chroma, and others. We're focusing on Weaviate because it strikes a good balance between power and accessibility, and it has some features that make it particularly well-suited for learning and for production use.

## Architecture Overview

Weaviate's architecture has a few components worth understanding:

- **Core database engine** — handles storage, indexing (HNSW by default), and query execution. Data is stored as **objects** — each object has properties (like columns) and an associated vector.
- **Module system** — Weaviate uses a modular architecture. Modules extend functionality — the most important ones are **vectorizer modules** that can automatically generate embeddings for your data at import time.
- **API layer** — Weaviate exposes both a **RESTful API** (for CRUD operations) and a **GraphQL API** (for queries). There are also client libraries for Python, JavaScript, Go, and Java.
- **Schema** — unlike some vector databases that are schema-less, Weaviate uses a defined schema. You define classes (like tables) and properties (like columns) with data types.

## Key Differentiators

What sets Weaviate apart from other vector databases:

**Built-in vectorization** — Most vector databases require you to generate embeddings externally and import them. Weaviate can do this for you. You configure a vectorizer module (e.g., `text2vec-openai`), and when you import a text object, Weaviate automatically calls the embedding model and stores the resulting vector. This simplifies your pipeline significantly.

**Hybrid search** — Weaviate supports combining vector search (semantic similarity) with keyword search (BM25) in a single query. This is powerful because pure vector search sometimes misses exact keyword matches that matter, and pure keyword search misses semantic relationships. Hybrid search gives you both.

**Multi-tenancy** — Weaviate natively supports multi-tenant architectures, which is important if you're building a SaaS product where each customer's data needs isolation.

**GraphQL query interface** — While REST APIs work fine for CRUD, Weaviate's GraphQL interface for queries is expressive and lets you combine vector search, filters, aggregations, and result shaping in a single request.

## Running Weaviate

There are two common ways to get Weaviate running for development and learning:

**Docker (local)** — The fastest way to get started. Weaviate provides Docker Compose files that spin up a Weaviate instance with the modules you need. This is what we'll use for our demos and exercises.

The setup we'll run is a **two-container stack**: the Weaviate container plus a separate **transformers inference container** that hosts the embedding model. Weaviate doesn't run the model itself — when an object comes in or a query is issued, Weaviate makes an HTTP call to the inference container over the internal Docker network. This separation is intentional: it keeps the database engine decoupled from the model runtime, and it lets you swap models by swapping the inference image.

```yaml
# docker-compose.yml — two-container text2vec-transformers stack
services:
  weaviate:
    image: cr.weaviate.io/semitechnologies/weaviate:latest
    ports:
      - "8080:8080"
      - "50051:50051"
    environment:
      QUERY_DEFAULTS_LIMIT: 25
      AUTHENTICATION_ANONYMOUS_ACCESS_ENABLED: 'true'
      PERSISTENCE_DATA_PATH: '/var/lib/weaviate'
      DEFAULT_VECTORIZER_MODULE: 'text2vec-transformers'
      ENABLE_MODULES: 'text2vec-transformers'
      TRANSFORMERS_INFERENCE_API: 'http://t2v-transformers:8080'
      CLUSTER_HOSTNAME: 'node1'
    depends_on:
      - t2v-transformers
  t2v-transformers:
    image: cr.weaviate.io/semitechnologies/transformers-inference:sentence-transformers-all-MiniLM-L6-v2
    environment:
      ENABLE_CUDA: '0'
```

A few things to notice about this configuration:

- **`TRANSFORMERS_INFERENCE_API`** tells Weaviate where to find the inference service. The URL `http://t2v-transformers:8080` uses the Compose service name as the hostname — this works because both containers share a network.
- **The model is baked into the image.** The image tag (`sentence-transformers-all-MiniLM-L6-v2`) determines which model runs. To use a different embedding model, you change the image. Weaviate publishes pre-built images for many common Sentence Transformers models.
- **`ENABLE_CUDA: '0'`** runs the model on CPU. For local dev on a laptop, that's fine. In production with GPUs, you'd flip this on.

For comparison, an API-based vectorizer like `text2vec-openai` only needs a single Weaviate container — there's no local model to host, just an `OPENAI_APIKEY` env var so Weaviate can call OpenAI's API. The tradeoff: API-based vectorizers are simpler to set up but cost money per request and require network access to the provider. We're using `text2vec-transformers` because it's free, runs entirely on your laptop, and gives you a feel for the inference workload that's hidden behind a paid API.

**Common gotchas with the transformers stack:**

- **First-time pull is large.** The inference image is several GB because the model weights ship inside it. The first `docker compose up` will take a few minutes. Subsequent starts are instant.
- **Startup order isn't enough.** `depends_on` waits for the inference container to start, not for the model to finish loading. The inference container can take 30+ seconds to become ready *after* Weaviate is already up. If your client connects too early you'll see "module not ready" errors. Wait for `client.is_ready()` to return `True` before importing data.
- **The inference container is the bottleneck.** When you bulk-load thousands of objects, Weaviate is fast but the inference container does real work for every object. Watch its CPU during large imports — we'll come back to this in the schema and import notes.

**Weaviate Cloud (WCD)** — Weaviate offers a managed cloud service with a free sandbox tier. This is useful if you don't want to deal with Docker or if you want a persistent instance without managing infrastructure. You create a cluster through the web console and get a URL and API key.

For production deployments, Weaviate can run on Kubernetes with horizontal scaling, replication, and backups. But for learning, Docker or a cloud sandbox is all you need.

## The Python Client

Most of our interaction with Weaviate will be through the **Python client**, which provides a clean interface over the REST and GraphQL APIs:

```python
import weaviate

client = weaviate.connect_to_local()  # connects to localhost:8080

# or for Weaviate Cloud:
# client = weaviate.connect_to_weaviate_cloud(
#     cluster_url="your-cluster-url",
#     auth_credentials=weaviate.auth.AuthApiKey("your-api-key"),
# )

print(client.is_ready())  # True if connected
```

The client handles authentication, serialization, batching for bulk imports, and query construction. It's the primary tool you'll use in the exercises.
