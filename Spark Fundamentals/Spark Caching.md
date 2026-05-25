# Spark Caching

Spark evaluates transformations **lazily** — every time you trigger an action, Spark recomputes the entire DAG from the source data. If you use the same intermediate DataFrame in multiple downstream operations, Spark recomputes it each time. **Caching** (also called **persisting**) tells Spark to hold an intermediate result in memory so it can be reused without recomputation.

## When to Cache

Cache when:

- The same DataFrame is used by **multiple downstream operations** (branches in the DAG)
- Computing the DataFrame is **expensive** (complex joins, aggregations, or reading from slow sources)
- The DataFrame is **small enough** to fit in executor memory

Don't cache when:

- The DataFrame is used only once — caching adds overhead with no benefit
- The DataFrame is too large to fit in memory — you'll just cause eviction and spilling
- The source data is fast to read (e.g., a small Parquet file) — recomputation may be cheaper than caching

## `.cache()` and `.persist()`

```python
# cache() stores in memory only (equivalent to persist(StorageLevel.MEMORY_AND_DISK))
df_cached = df.cache()

# persist() lets you choose the storage level
from pyspark import StorageLevel
df_persisted = df.persist(StorageLevel.MEMORY_AND_DISK)
```

Both return the same DataFrame — they just mark it for persistence. The actual caching happens when the next **action** triggers computation.

```python
# This marks the DataFrame for caching but doesn't actually cache anything yet
filtered = df.filter(df.status == "active").cache()

# This action triggers computation AND caching
filtered.count()  # Data is now cached in memory

# These subsequent actions reuse the cached data — no recomputation
filtered.groupBy("region").count().show()
filtered.groupBy("product").sum("revenue").show()
```

## Storage Levels

| Storage Level | What It Does |
|---|---|
| `MEMORY_ONLY` | Store in memory as deserialized objects. If it doesn't fit, partitions are recomputed on the fly. |
| `MEMORY_AND_DISK` | Store in memory; spill to disk if memory is full. **This is what `.cache()` uses.** |
| `MEMORY_ONLY_SER` | Store in memory as serialized bytes. More memory-efficient but requires deserialization on read. |
| `MEMORY_AND_DISK_SER` | Serialized in memory, spill serialized to disk. Best balance for large datasets. |
| `DISK_ONLY` | Store only on disk. Useful when the dataset is too large for memory but recomputation is very expensive. |

For most use cases, the default `MEMORY_AND_DISK` (what `.cache()` uses) is the right choice.

## Unpersisting

Cached data occupies executor memory until the SparkSession ends or you explicitly release it:

```python
df_cached.unpersist()
```

This is important for long-running applications (like streaming jobs or notebook sessions) where cached data can accumulate and crowd out execution memory.

## Seeing What's Cached

The Spark UI → **Storage** tab shows all cached DataFrames/RDDs:

- How much memory they occupy
- How many partitions are cached vs. not cached (if some didn't fit in memory)
- Which storage level was used

## A Practical Example

```python
# Expensive computation: read, join, and filter
base = (
    spark.read.parquet("transactions/")
    .join(spark.read.parquet("customers/"), "customer_id")
    .filter(col("year") == 2024)
)

# We need this data for two different aggregations
base.cache()
base.count()  # Trigger caching

# Both of these reuse the cached result
revenue_by_region = base.groupBy("region").agg(sum("amount"))
revenue_by_product = base.groupBy("product").agg(sum("amount"))

revenue_by_region.show()
revenue_by_product.show()

# Done with it — free the memory
base.unpersist()
```

Without `.cache()`, Spark would read, join, and filter the data **twice** — once for each aggregation.

## Common Pitfalls

**Caching too aggressively.** Caching everything wastes memory that Spark needs for shuffles and execution. Only cache DataFrames that are actually reused.

**Forgetting to trigger an action.** `.cache()` is lazy — if you don't trigger an action, nothing is cached. A common mistake:

```python
df.cache()
# ... later ...
df.show()  # This triggers caching, but if you expected it to be cached earlier, timing may surprise you
```

**Caching before filtering.** Cache the smallest useful version of the data, not the largest:

```python
# Bad — caches the entire dataset
df.cache()
filtered = df.filter(df.year == 2024)

# Good — caches only the filtered data
filtered = df.filter(df.year == 2024).cache()
```

**Not unpersisting in notebooks.** In interactive sessions, cached DataFrames persist across cells. If you cache several large DataFrames, you can run out of memory without realizing why.

## Caching vs. Checkpointing

**Caching** stores data in memory/disk but maintains lineage. If cached data is evicted, Spark can recompute it.

**Checkpointing** writes data to a reliable storage system (HDFS, S3) and **truncates the lineage**. This is useful for iterative algorithms where the DAG grows very long (e.g., ML training loops), because recomputing from a long lineage is expensive.

```python
spark.sparkContext.setCheckpointDir("hdfs:///checkpoints/")
df.checkpoint()
```

For most data engineering work, caching is sufficient. Checkpointing is primarily for iterative workloads.
