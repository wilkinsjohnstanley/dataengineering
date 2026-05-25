# Weaviate Schema and Data Objects

## Why Schema Matters

If you're coming from the relational database world, the concept of a schema is familiar — it defines the shape of your data before you store it. Weaviate takes a similar approach. While some vector databases are schema-less (you just throw in vectors and metadata), Weaviate requires you to define a **schema** that describes your data structure. This is a feature, not a limitation — it gives you validation, type safety, and the ability to configure vectorization and indexing per collection.

## Collections (formerly Classes)

The fundamental unit of organization in Weaviate is a **collection** (previously called a "class" in older versions of Weaviate — you'll see both terms in documentation and tutorials). A collection is analogous to a table in a relational database. Each collection contains **objects** that share the same structure.

For example, if you're building a semantic search system for movie descriptions, you might have a collection called `Movie` with properties like `title`, `description`, `genre`, and `year`.

## Properties and Data Types

Each collection has **properties** — the named fields that each object in the collection will have. Properties have defined data types:

- **`text`** — strings, the most common type for content you want to vectorize
- **`int`** — integers
- **`number`** — floating-point numbers
- **`boolean`** — true/false
- **`date`** — ISO 8601 date strings
- **`text[]`** — arrays of strings (useful for tags, categories)
- **`object`** — nested objects
- **`geoCoordinates`** — latitude/longitude pairs

Here's what a collection definition looks like using the Python client:

```python
import weaviate.classes.config as wc

client.collections.create(
    name="Movie",
    properties=[
        wc.Property(name="title", data_type=wc.DataType.TEXT),
        wc.Property(name="description", data_type=wc.DataType.TEXT),
        wc.Property(name="genre", data_type=wc.DataType.TEXT),
        wc.Property(name="year", data_type=wc.DataType.INT),
    ],
)
```

## Vectorizer Modules

This is one of Weaviate's most powerful features. When you create a collection, you can specify a **vectorizer module** that automatically generates embeddings for your data. You don't need to pre-compute embeddings in a separate step — Weaviate handles it at import time.

Common vectorizer modules:

- **`text2vec-transformers`** — runs a transformer model locally inside Weaviate's Docker setup (the two-container stack from the previous note). No API costs, full control over the model, but requires the inference container to be up and consumes local CPU/GPU. **This is what we'll use for the project.**
- **`text2vec-openai`** — uses OpenAI's embedding models. Requires an API key. Good quality, easy to set up, costs money per request.
- **`text2vec-cohere`** — uses Cohere's embedding models. Similar tradeoffs to OpenAI.
- **`text2vec-huggingface`** — uses Hugging Face's inference API.
- **`none`** — no automatic vectorization. You provide your own vectors at import time.

You configure the vectorizer at the collection level:

```python
client.collections.create(
    name="Movie",
    vectorizer_config=wc.Configure.Vectorizer.text2vec_transformers(),
    properties=[
        wc.Property(name="title", data_type=wc.DataType.TEXT),
        wc.Property(name="description", data_type=wc.DataType.TEXT),
        wc.Property(
            name="genre",
            data_type=wc.DataType.TEXT,
            skip_vectorization=True,  # don't include this in the vector
        ),
        wc.Property(name="year", data_type=wc.DataType.INT),
    ],
)
```

Notice the `skip_vectorization=True` on the `genre` property. By default, Weaviate concatenates all text properties and vectorizes the combined text. You can exclude properties that shouldn't influence the vector — like short categorical fields where the text value ("Action", "Comedy") doesn't add meaningful semantic information.

## Designing What to Vectorize

The default behavior — Weaviate concatenates every non-skipped text property and embeds the combined string — is convenient, but it's a design decision in disguise. The wrong design will quietly degrade your search quality. A few problems with naive concatenation:

- **Short categorical fields pollute the vector.** A `genre` property with values like "Action" or "Comedy" adds little semantic signal but takes up real estate in the input. Worse, if every action movie's vector contains the same "Action" string, you're nudging all those vectors closer together for the wrong reason.
- **IDs and URLs are noise.** A `tmdb_id` or `poster_url` shouldn't influence what the movie is *about*, but if it's a text property and you don't skip it, it goes into the embedding.
- **Order and separators matter.** The model sees one long string. Whether you put the title first or the cast first, whether you separate fields with newlines or spaces, changes the resulting vector.

The pattern that works well in practice is to **explicitly build one combined text property** upstream and skip vectorization on everything else. For a movie search system, that property might look like this:

```python
combined_text = (
    f"{title}\n"
    f"Tagline: {tagline}\n"
    f"Overview: {overview}\n"
    f"Genres: {', '.join(genres)}\n"
    f"Cast: {', '.join(cast[:10])}\n"
    f"Keywords: {', '.join(keywords)}"
)
```

The collection then declares `combined_text` as the only vectorized field:

```python
client.collections.create(
    name="Movie",
    vectorizer_config=wc.Configure.Vectorizer.text2vec_transformers(),
    properties=[
        wc.Property(name="combined_text", data_type=wc.DataType.TEXT),
        wc.Property(name="title", data_type=wc.DataType.TEXT, skip_vectorization=True),
        wc.Property(name="genre", data_type=wc.DataType.TEXT, skip_vectorization=True),
        wc.Property(name="year", data_type=wc.DataType.INT),
        wc.Property(name="tmdb_id", data_type=wc.DataType.INT),
    ],
)
```

Now `combined_text` is the only thing that drives the embedding. The other properties are still stored, queryable, and filterable — they just don't contribute noise to the vector. This pattern also moves the design decision **upstream** into your data pipeline: the Spark job that produces the gold table is responsible for assembling `combined_text` deliberately, with the fields and ordering you've chosen. By the time data hits Weaviate, what to embed is already settled.

The takeaway: garbage in, garbage embeddings, bad search results. Treat the vectorized input as something you design, not something that happens to you.

## Importing Data

Once your collection is defined, you import data as **objects**. Each object is like a row — it has values for the properties you defined, and Weaviate generates (or stores) the associated vector.

For bulk imports, Weaviate supports **batch importing**, which is significantly faster than inserting objects one at a time:

```python
movies = client.collections.get("Movie")

with movies.batch.dynamic() as batch:
    for movie in movie_data:
        batch.add_object(
            properties={
                "title": movie["title"],
                "description": movie["description"],
                "genre": movie["genre"],
                "year": movie["year"],
            },
        )
```

The batch import handles:
- Grouping objects into efficient network requests
- Automatic rate limiting for vectorizer API calls
- Error handling and retry logic

For large datasets (hundreds of thousands of objects or more), batch importing is essential. Single-object inserts would be painfully slow due to the overhead of individual API calls and vectorization requests.

### Loading from Parquet

In a real pipeline, the data you're loading usually doesn't start as a Python list — it starts as a Parquet file produced by an upstream Spark job. Reading it with pandas (or pyarrow) and feeding rows into the batch context manager is straightforward:

```python
import pandas as pd

df = pd.read_parquet("gold/movies.parquet")
movies = client.collections.get("Movie")

with movies.batch.dynamic() as batch:
    for row in df.itertuples():
        batch.add_object(properties={
            "combined_text": row.combined_text,
            "title": row.title,
            "genre": row.genre,
            "year": int(row.year),
            "tmdb_id": int(row.tmdb_id),
        })
```

A few practical notes:

- **Use `itertuples()`, not `iterrows()`.** It's significantly faster and gives you typed attribute access. For very large frames, you can iterate with pyarrow directly to avoid pandas materializing the full DataFrame.
- **Cast numeric types explicitly.** Parquet preserves dtypes well, but pandas may hand you a `numpy.int64` where Weaviate expects a Python `int`. An explicit `int(row.year)` avoids surprises.
- **The vectorizer runs server-side.** We're sending raw text properties — Weaviate calls the inference container to generate the vector for each object. We're *not* pre-computing embeddings in pandas. (See "Bringing Your Own Vectors" below for when you would.)

### Checking for Failures

Batch imports can fail silently. The context manager won't raise an exception if individual objects fail to insert — failures are collected and you have to inspect them after the batch closes:

```python
with movies.batch.dynamic() as batch:
    for row in df.itertuples():
        batch.add_object(properties={...})

if movies.batch.failed_objects:
    print(f"{len(movies.batch.failed_objects)} objects failed to import")
    for failed in movies.batch.failed_objects[:5]:
        print(failed.message)
```

Always check `failed_objects` after a bulk load. If you don't, you can end up with a "successful" import that's missing 5% of your data and not realize until search results look wrong.

### Watching the Inference Container

When you're using a local transformer-based vectorizer, every object in the batch triggers an HTTP call from Weaviate to the inference container, which runs the model. **The inference container is almost always the bottleneck during bulk loads** — Weaviate itself can ingest much faster than the model can generate vectors, especially without a GPU.

While a load is running, open another terminal and watch the inference container's resource usage:

```bash
docker stats
```

If you see the inference container's CPU pegged at 100% while Weaviate's CPU is mostly idle, that's expected — the model is the bottleneck. If you need it faster, your options are: a smaller/faster model image, more CPU cores allocated to the inference container, or moving to a GPU-enabled image.

## Bringing Your Own Vectors

If you've already generated embeddings externally — maybe you have a custom model or you pre-computed them in a Spark job — you can import them directly:

```python
movies = client.collections.get("Movie")

with movies.batch.dynamic() as batch:
    batch.add_object(
        properties={
            "title": "The Matrix",
            "description": "A computer hacker learns about the true nature of reality.",
        },
        vector=[0.12, -0.34, 0.56, ...]  # your pre-computed vector
    )
```

This gives you full control over the embedding process. In production data pipelines, this is common — you might generate embeddings in a batch processing step (using Spark, Airflow, etc.) and then load them into Weaviate as a downstream step.
