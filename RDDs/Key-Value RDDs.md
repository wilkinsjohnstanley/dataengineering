# Key-Value RDDs

A **key-value RDD** (also called a **Pair RDD**) is an RDD where each element is a tuple of `(key, value)`. This structure unlocks a set of operations that are fundamental to distributed computing: grouping, reducing, joining, and sorting by key.

## Creating Pair RDDs

Any RDD can be transformed into a Pair RDD by mapping each element to a `(key, value)` tuple:

```python
# From a list of tuples
pair_rdd = sc.parallelize([
    ("NYC", 100),
    ("Chicago", 200),
    ("NYC", 150),
    ("Chicago", 50),
    ("Austin", 300)
])

# From a text file — key by the first word on each line
lines = sc.textFile("data/logs.txt")
pair_rdd = lines.map(lambda line: (line.split()[0], line))
```

## Key Operations

### `reduceByKey` — Aggregate Values by Key

Combines values for each key using a function. This is efficient because it performs a **local reduce** on each partition before shuffling data across the network.

```python
# Sum values by city
totals = pair_rdd.reduceByKey(lambda a, b: a + b)
totals.collect()
# [('NYC', 250), ('Chicago', 250), ('Austin', 300)]
```

### `groupByKey` — Group All Values for Each Key

Collects all values for each key into a list. **Use with caution** — this shuffles all data across the network without any local reduction.

```python
grouped = pair_rdd.groupByKey()
# Each value is an iterable: ('NYC', [100, 150]), ('Chicago', [200, 50]), ...

# To see the actual values:
grouped.mapValues(list).collect()
```

### `reduceByKey` vs. `groupByKey`

This distinction matters for performance:

- **`reduceByKey`** — Combines values locally on each partition before the shuffle. If you have 1 million NYC records across 100 partitions, each partition reduces its NYC records to a single value, and only 100 values are shuffled.
- **`groupByKey`** — Shuffles every value to the node responsible for that key, then groups. All 1 million NYC values move across the network.

**Always prefer `reduceByKey` (or `aggregateByKey`, `combineByKey`) over `groupByKey` when doing aggregations.** The difference can be orders of magnitude on large datasets.

### `sortByKey` — Sort by Key

```python
sorted_rdd = pair_rdd.sortByKey()              # Ascending
sorted_rdd = pair_rdd.sortByKey(ascending=False)  # Descending
```

### `mapValues` — Transform Values Without Changing Keys

```python
# Double every value, keys unchanged
doubled = pair_rdd.mapValues(lambda v: v * 2)
```

This is more efficient than `map` because Spark knows the keys haven't changed and can avoid repartitioning.

### `keys()` and `values()`

```python
pair_rdd.keys().collect()   # ['NYC', 'Chicago', 'NYC', 'Chicago', 'Austin']
pair_rdd.values().collect()  # [100, 200, 150, 50, 300]
```

## Joins

Pair RDDs support joins by key — the distributed equivalent of a SQL JOIN:

```python
cities = sc.parallelize([("NYC", "New York"), ("Chicago", "Illinois"), ("Austin", "Texas")])
revenue = sc.parallelize([("NYC", 250), ("Chicago", 250), ("Austin", 300)])

# Inner join
joined = revenue.join(cities)
joined.collect()
# [('NYC', (250, 'New York')), ('Chicago', (250, 'Illinois')), ('Austin', (300, 'Texas'))]

# Left outer join
left = revenue.leftOuterJoin(cities)

# Right outer join
right = revenue.rightOuterJoin(cities)

# Full outer join
full = revenue.fullOuterJoin(cities)
```

## Other Useful Operations

```python
# Count occurrences per key
pair_rdd.countByKey()  # {'NYC': 2, 'Chicago': 2, 'Austin': 1}

# Get a sample of values for each key
pair_rdd.lookup("NYC")  # [100, 150]

# Combine values per key with custom logic
pair_rdd.aggregateByKey(
    0,                          # Initial value
    lambda acc, val: acc + val,  # Within-partition combiner
    lambda acc1, acc2: acc1 + acc2  # Cross-partition combiner
)

# Apply different functions to each partition
pair_rdd.foldByKey(0, lambda a, b: a + b)
```

## Partitioning and Pair RDDs

Pair RDDs are the only RDDs that can be explicitly **partitioned by key**. This matters for performance — if two RDDs are partitioned the same way, joins between them avoid a shuffle.

```python
# Partition by key into 10 partitions using hash partitioning
partitioned = pair_rdd.partitionBy(10)

# Check the partitioner
partitioned.partitioner  # HashPartitioner(10)
```

After partitioning, operations like `reduceByKey` and `join` that operate on the same key are more efficient because co-located keys don't need to be shuffled.

## Key Takeaway

Key-value RDDs are the mechanism for distributed aggregation and joining in the RDD API. The critical rule is: **prefer `reduceByKey` over `groupByKey`** for aggregations. The DataFrame API handles this optimization automatically, which is one of the reasons DataFrames are preferred for most work.
