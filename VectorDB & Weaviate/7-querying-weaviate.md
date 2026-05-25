# Querying Weaviate

## Query Types

Weaviate supports several query types, and understanding when to use each one is key to building effective search applications. The three you'll use most are **nearText**, **nearVector**, and **hybrid** queries.

## nearText Queries

A **nearText** query is the simplest way to perform semantic search. You provide a text string, Weaviate vectorizes it using the collection's configured vectorizer, and it returns the objects whose vectors are most similar.

```python
movies = client.collections.get("Movie")

response = movies.query.near_text(
    query="dystopian science fiction about artificial intelligence",
    limit=5,
)

for obj in response.objects:
    print(obj.properties["title"], obj.properties["description"])
```

This query doesn't look for the words "dystopian," "science fiction," or "artificial intelligence" literally. It finds movies whose descriptions are **semantically similar** to that concept. The Matrix, Blade Runner, Ex Machina — these would likely rank highly even if their descriptions use completely different words.

The `limit` parameter controls how many results to return. You can also access the **distance** score to see how similar each result is:

```python
response = movies.query.near_text(
    query="dystopian science fiction",
    limit=5,
    return_metadata=weaviate.classes.query.MetadataQuery(distance=True),
)

for obj in response.objects:
    print(obj.properties["title"], obj.metadata.distance)
```

Lower distance means higher similarity. The exact scale depends on the distance metric configured for the collection.

## nearVector Queries

A **nearVector** query does the same thing as nearText, but you provide the vector yourself instead of letting Weaviate generate it. This is useful when:

- You're generating embeddings externally
- You want to use a different model for queries than for indexing
- You're passing a vector from another system

```python
query_vector = [0.12, -0.34, 0.56, ...]  # pre-computed vector

response = movies.query.near_vector(
    near_vector=query_vector,
    limit=5,
)
```

## Hybrid Search

This is where things get interesting. **Hybrid search** combines vector search (semantic similarity) with keyword search (BM25) and merges the results. This addresses a real weakness of pure vector search: sometimes the user is looking for an exact term, and semantic similarity alone might not surface it.

For example, if a user searches for "Tarantino" and you only do vector search, you might get results about violent crime dramas (semantically similar to Tarantino's style) but miss a movie that simply mentions Tarantino by name. Hybrid search catches both.

```python
response = movies.query.hybrid(
    query="Tarantino crime drama",
    limit=5,
    alpha=0.5,  # balance between vector and keyword
)
```

The **`alpha`** parameter controls the balance:
- `alpha=1.0` — pure vector search (equivalent to nearText)
- `alpha=0.0` — pure keyword search (BM25 only)
- `alpha=0.5` — equal weight to both

In practice, values between 0.5 and 0.8 tend to work well. Start at 0.75 (favoring semantic) and adjust based on your use case. Applications where exact terminology matters (legal, medical) may benefit from lower alpha values.

## Filtering

Vector search finds semantically similar results, but you often need to **constrain** those results by metadata. Weaviate supports filters on any property, and these filters are applied **before** or **during** the vector search — not as a post-processing step. This is important because it means you get the right number of results even with strict filters.

```python
from weaviate.classes.query import Filter

response = movies.query.near_text(
    query="space exploration adventure",
    limit=5,
    filters=Filter.by_property("year").greater_or_equal(2000)
    & Filter.by_property("genre").equal("Sci-Fi"),
)
```

This finds movies semantically similar to "space exploration adventure" but only those released from 2000 onwards in the Sci-Fi genre. The vector search happens within the filtered subset.

Available filter operators:
- `equal`, `not_equal`
- `greater_than`, `greater_or_equal`, `less_than`, `less_or_equal`
- `like` (wildcard text matching)
- `contains_any`, `contains_all` (for array properties)

Filters can be combined with `&` (AND) and `|` (OR).

## Combining Queries with Filters

This pattern — semantic search plus structured filters — is extremely common in production applications. Think about how a real e-commerce search works:

1. The user types a natural language query ("comfortable running shoes for wide feet")
2. The system does a semantic search to find relevant products
3. The user applies filters (price range, brand, size, color)
4. The vector search is constrained by those filters

Weaviate handles all of this in a single query. You don't need separate systems for "smart search" and "filtering" — they work together.

## Aggregate Queries

Weaviate also supports aggregations on your data, which can be useful for building faceted search interfaces or understanding your dataset:

```python
response = movies.aggregate.over_all(
    total_count=True,
)
print(response.total_count)  # total number of objects in the collection
```

## Practical Advice

A few things to keep in mind as you start querying:

- **Always set a reasonable `limit`** — unbounded queries will try to return everything, which is rarely what you want
- **Use `return_metadata` to get distance scores** during development — it helps you understand how well your queries are matching and whether you need to adjust your approach
- **Combine semantic search with filters** whenever you have structured metadata available — it dramatically improves result relevance
- **Experiment with hybrid search** — in many real-world applications, hybrid outperforms pure vector or pure keyword search. It's often the right default choice.
- **Test with real user queries**, not just ones you make up — actual user queries are messier and more varied than you expect, and that's where semantic search really shines compared to keyword search
