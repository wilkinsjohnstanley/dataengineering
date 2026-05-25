# Exercise: Build a Semantic Song Search

In this exercise, you'll stand up your own Weaviate instance and build a semantic search over a dataset of contemporary songs. By the end, you'll have done every operation you'll need for the capstone project, just at a smaller scale.

This is the same flow as the morning demo, but with a different dataset and you driving the keyboard.

---

## What You'll Build

A small Python project that:
1. Runs Weaviate locally in Docker with the transformers vectorizer
2. Defines a `Song` collection
3. Loads ~100 songs from a provided CSV
4. Runs semantic, filtered, and hybrid queries against the data

---

## Project Setup

Create a working directory:

```
song-search/
├── docker-compose.yml
├── songs.csv          # provided
├── load.py
└── query.py
```

You'll need:
- Docker Desktop running
- Python 3.10+
- `weaviate-client` v4 installed: `pip install weaviate-client`
- `pyspark` for reading the CSV: `pip install pyspark`
- Java 8/11/17 installed (required by Spark)

---

## Step 1: Stand Up the Stack

Use the same `docker-compose.yml` from the demo. Drop it in your project folder.

```yaml
services:
  weaviate:
    image: cr.weaviate.io/semitechnologies/weaviate:1.27.0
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
    volumes:
      - weaviate_data:/var/lib/weaviate

  t2v-transformers:
    image: cr.weaviate.io/semitechnologies/transformers-inference:sentence-transformers-all-MiniLM-L6-v2
    environment:
      ENABLE_CUDA: '0'

volumes:
  weaviate_data:
```

Start the stack:

```bash
docker compose up -d
```

Wait for both containers to be ready (this can take 20–60 seconds the first time as the transformers model loads):

```bash
docker compose logs -f
```

When you see "Application startup complete" from the transformers container, you're good. Ctrl+C to stop following logs.

Sanity check:

```bash
curl http://localhost:8080/v1/meta
```

If you get back a JSON blob, you're ready to move on.

---

## Step 2: Define the Schema

Create `load.py` and start with the imports and connection:

```python
import weaviate
import weaviate.classes.config as wc
from pyspark.sql import SparkSession

spark = SparkSession.builder.appName("song-loader").getOrCreate()

client = weaviate.connect_to_local()
print("Connected:", client.is_ready())
```

Now define the `Song` collection. Note which property has `skip_vectorization=True` and which doesn't — only `combined_text` should influence the vector.

```python
# Clean slate if collection already exists
if client.collections.exists("Song"):
    client.collections.delete("Song")

client.collections.create(
    name="Song",
    vectorizer_config=wc.Configure.Vectorizer.text2vec_transformers(),
    properties=[
        wc.Property(name="title", data_type=wc.DataType.TEXT, skip_vectorization=True),
        wc.Property(name="artist", data_type=wc.DataType.TEXT, skip_vectorization=True),
        wc.Property(name="combined_text", data_type=wc.DataType.TEXT),
        wc.Property(name="year", data_type=wc.DataType.INT),
        wc.Property(name="genre", data_type=wc.DataType.TEXT, skip_vectorization=True),
    ],
)

print("Song collection created.")
```

---

## Step 3: Load the Data

Read the CSV and batch-load it. As you load each row, build a `combined_text` field by concatenating the descriptive fields — this is what gets embedded. Add this to `load.py`:

```python
df = spark.read.csv("songs.csv", header=True, inferSchema=True)
print(f"Loaded {df.count()} rows from CSV")

songs = client.collections.get("Song")

# Open a batch context. The client buffers add_object calls and sends them
# in batched HTTP requests under the hood. `dynamic` lets the client decide
# batch size based on throughput.
with songs.batch.dynamic() as batch:
    # collect() pulls all rows into the driver as a list. Fine for small data;
    # use df.toLocalIterator() for very large datasets.
    for row in df.collect():
        # Build combined_text from the descriptive fields — this is the only
        # property that gets vectorized.
        combined_text = (
            f"{row.title} by {row.artist}. "
            f"{row.description} "
            f"Genre: {row.genre}."
        )
        # Add one object to the batch. We send raw properties only — Weaviate
        # calls the transformers container to generate the vector server-side.
        # Batches may flush mid-loop when the buffer fills.
        batch.add_object(properties={
            "title": row.title,
            "artist": row.artist,
            "combined_text": combined_text,
            "year": int(row.year),
            "genre": row.genre,
        })
# When the `with` block exits, any remaining buffered objects are flushed.

# Always check for failures — batch errors are silent by default
failed = songs.batch.failed_objects
if failed:
    print(f"WARNING: {len(failed)} objects failed to import")
    for f in failed[:3]:
        print(f)
else:
    print("All songs imported successfully.")

# Confirm the count
result = songs.aggregate.over_all(total_count=True)
print(f"Total songs in collection: {result.total_count}")

client.close()
spark.stop()
```

Run it:

```bash
python load.py
```

You should see "All songs imported successfully" and a total count matching your CSV row count.

**What to notice:** you sent raw text properties only. Weaviate called the transformers container internally to generate a vector for each song's `combined_text`. You never touched embeddings.

---

## Step 4: Run Semantic Queries

Create `query.py`:

```python
import weaviate
from weaviate.classes.query import MetadataQuery, Filter

client = weaviate.connect_to_local()
songs = client.collections.get("Song")
```

### 4a. Basic semantic search

```python
response = songs.query.near_text(
    query="songs about heartbreak and moving on",
    limit=5,
    return_metadata=MetadataQuery(distance=True),
)

print("=== Heartbreak query ===")
for obj in response.objects:
    print(f"  {obj.properties['title']} — {obj.properties['artist']} (distance: {obj.metadata.distance:.3f})")
```

Try a few different queries — none of these need to literally appear in the data:

```python
queries = [
    "songs about heartbreak and moving on",
    "upbeat summer party anthems",
    "introspective songs about loneliness",
    "songs about ambition and chasing dreams",
]

for q in queries:
    print(f"\n=== Query: '{q}' ===")
    response = songs.query.near_text(query=q, limit=3)
    for obj in response.objects:
        print(f"  {obj.properties['title']} — {obj.properties['artist']}")
```

**What to notice:** the queries don't share words with the song data, but you should still get meaningful results. That's semantic search.

### 4b. Filtered queries

Combine semantic search with structured filters:

```python
# Songs from 2020 onwards
response = songs.query.near_text(
    query="songs about heartbreak and moving on",
    limit=5,
    filters=Filter.by_property("year").greater_or_equal(2020),
)

print("\n=== Heartbreak, 2020+ ===")
for obj in response.objects:
    print(f"  {obj.properties['title']} — {obj.properties['artist']} ({obj.properties['year']})")

# Combine multiple filters with &
response = songs.query.near_text(
    query="songs about heartbreak and moving on",
    limit=5,
    filters=(
        Filter.by_property("year").greater_or_equal(2020)
        & Filter.by_property("genre").equal("Pop")
    ),
)

print("\n=== Heartbreak, 2020+, Pop only ===")
for obj in response.objects:
    print(f"  {obj.properties['title']} — {obj.properties['artist']} ({obj.properties['year']}, {obj.properties['genre']})")
```

**What to notice:** the filter is applied during the vector search, not after — so you still get the requested number of results from within the filtered subset.

### 4c. Hybrid search

Run the same query at three different `alpha` values and watch the results shift:

```python
query = "Taylor Swift breakup songs"

for alpha in [1.0, 0.5, 0.0]:
    print(f"\n=== Hybrid search, alpha={alpha} ===")
    response = songs.query.hybrid(query=query, limit=5, alpha=alpha)
    for obj in response.objects:
        print(f"  {obj.properties['title']} — {obj.properties['artist']}")

client.close()
```

**What to notice:**
- At `alpha=1.0` you get pure semantic results (similar to `near_text`)
- At `alpha=0.0` you get pure keyword results — only songs whose `combined_text` literally contains "Taylor Swift" or "breakup"
- At `alpha=0.5` you get a blend of both

Run it:

```bash
python query.py
```

---

## Step 5: Experiment

Try your own queries. Some things to play with:

- Pick a query string that should clearly match a specific song and see if it shows up at the top
- Try a deliberately weird query to see how the model handles it
- Combine filters in different ways (AND with `&`, OR with `|`)
- Use `Filter.by_property("artist").equal("Drake")` to filter to a specific artist

---

## Cleanup

When you're done:

```bash
docker compose down       # stops containers, keeps the data
docker compose down -v    # stops containers AND wipes the data volume (start fresh)
```

---

## What You Just Did

You ran every operation the capstone project requires:
- Stood up the two-container Weaviate stack
- Defined a schema with controlled vectorization
- Batch-loaded data from a tabular file
- Ran semantic, filtered, and hybrid queries

The project will use the same patterns at larger scale and with messier data. The Weaviate side is the same code — the work is upstream in your Spark pipeline.