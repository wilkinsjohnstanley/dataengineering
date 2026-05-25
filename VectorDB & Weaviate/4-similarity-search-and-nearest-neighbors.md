# Similarity Search & Nearest Neighbors

## The Core Operation

Everything we've discussed so far — vector databases, embeddings, unstructured data — leads to this: **similarity search**. Given a query vector, find the stored vectors that are closest to it. This is the fundamental operation of a vector database, and understanding how it works (and why it's hard at scale) is essential.

## Distance Metrics

"Closest" needs a mathematical definition. There are several ways to measure distance between vectors, and the choice matters:

**Cosine Similarity** — Measures the angle between two vectors, ignoring magnitude. Two vectors pointing in the same direction have a cosine similarity of 1, regardless of their length. This is the most common metric for text embeddings because it focuses on the **direction** of meaning, not the magnitude.

```
cosine_similarity(A, B) = (A · B) / (||A|| × ||B||)
```

**Euclidean Distance (L2)** — The straight-line distance between two points in space. This is the "obvious" distance metric — the one you learned in geometry. It's sensitive to both direction and magnitude.

```
euclidean_distance(A, B) = √(Σ(Aᵢ - Bᵢ)²)
```

**Dot Product** — The raw dot product of two vectors. When vectors are normalized (unit length), this is equivalent to cosine similarity. It's sometimes preferred for performance reasons.

```
dot_product(A, B) = Σ(Aᵢ × Bᵢ)
```

In practice, **cosine similarity is the default choice for most text-based applications.** If you're unsure, start there. Euclidean distance is more common in image embedding spaces. The embedding model's documentation will usually recommend a metric.

## Exact Nearest Neighbor Search (Brute Force)

The simplest approach to finding the nearest neighbors is to compare your query vector against **every single stored vector**, calculate the distance for each, and return the top results. This is exact — it guarantees you find the true closest vectors.

The problem is obvious: it's O(n). If you have a million vectors with 1536 dimensions each, every query requires a million distance calculations, each involving 1536 multiplications and additions. It works fine for small datasets (thousands of vectors), but it falls apart at scale.

## Approximate Nearest Neighbors (ANN)

This is where vector databases earn their keep. **Approximate nearest neighbor** algorithms trade a small amount of accuracy for a massive speedup. Instead of checking every vector, they use clever data structures and algorithms to quickly narrow down candidates.

The key insight is that in most real-world applications, you don't need the **exact** nearest neighbors — you need results that are **close enough**. If the true top-5 results have similarity scores of [0.95, 0.93, 0.91, 0.90, 0.89] and ANN returns results with scores of [0.95, 0.93, 0.90, 0.89, 0.88], that's more than acceptable for a search application.

### Common ANN Algorithms

**HNSW (Hierarchical Navigable Small World)** — The most widely used algorithm in modern vector databases. It builds a multi-layered graph where each node connects to its nearest neighbors. Searching starts at the top layer (sparse, long-range connections) and drills down to lower layers (dense, local connections). Think of it like navigating a city — you first take the highway to the right neighborhood, then use local streets to find the exact house.

- Pros: Excellent query performance, good recall (accuracy)
- Cons: High memory usage (the graph must fit in memory), slow index build time
- Used by: Weaviate (default), Pinecone, Qdrant

**IVF (Inverted File Index)** — Divides the vector space into clusters (using k-means or similar). At query time, it only searches the nearest clusters instead of the whole dataset. You control the speed/accuracy tradeoff by adjusting how many clusters to search.

- Pros: Lower memory footprint, faster index builds
- Cons: Query performance can degrade if clusters are uneven
- Used by: Faiss, Milvus

**Product Quantization (PQ)** — Compresses vectors by breaking them into sub-vectors and quantizing each one. This drastically reduces memory usage at the cost of some accuracy. Often combined with IVF.

You don't need to implement these algorithms — your vector database handles this. But understanding what's happening under the hood helps you make informed decisions about configuration and performance tuning.

## The Speed/Accuracy Tradeoff

Every ANN algorithm has tunable parameters that control the tradeoff between **recall** (how often the true nearest neighbors are in the results) and **speed** (queries per second). For example:

- In HNSW, increasing `efConstruction` builds a denser graph (slower build, better recall). Increasing `ef` at query time searches more candidates (slower queries, better recall).
- In IVF, increasing `nprobe` (number of clusters to search) improves recall but slows queries.

In practice, most applications can achieve 95-99% recall with query times under 10 milliseconds, even at millions of vectors. That's the sweet spot.

## Putting It All Together

The flow of a similarity search looks like this:

1. A query comes in (e.g., a user types "lightweight running shoes")
2. The query is converted to a vector using the same embedding model used for the stored data
3. The vector database uses its ANN index to find the nearest vectors
4. Results are returned, typically with a distance/similarity score
5. The application maps the results back to the original data (product names, descriptions, etc.)

This entire process — from query to results — typically takes single-digit milliseconds for datasets of millions of vectors. That's what makes vector databases practical for production applications.
