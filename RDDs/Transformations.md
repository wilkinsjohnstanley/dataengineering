# Transformations

**Transformations** are operations that create a new RDD from an existing one. They are **lazy** — calling a transformation doesn't execute anything immediately. Instead, Spark records the operation in the DAG (Directed Acyclic Graph) and waits for an action to trigger execution.

This laziness is central to how Spark works. It allows the optimizer to see the full chain of operations before executing and make intelligent decisions about how to run them.

## Narrow vs. Wide Transformations

Transformations fall into two categories based on how data moves between partitions:

### Narrow Transformations

Each output partition depends on **at most one** input partition. No data needs to move between nodes. These are fast because they can be pipelined — executed in sequence within a single task without any network I/O.

Examples: `map`, `filter`, `flatMap`, `mapPartitions`, `union`

```
Partition 1 ──► Partition 1'
Partition 2 ──► Partition 2'
Partition 3 ──► Partition 3'
```

### Wide Transformations

Each output partition depends on **multiple** input partitions. This requires a **shuffle** — data must be redistributed across the network. Shuffles are expensive and create a **stage boundary** in the DAG.

Examples: `groupByKey`, `reduceByKey`, `sortByKey`, `join`, `repartition`

```
Partition 1 ──┬──► Partition 1'
Partition 2 ──┼──► Partition 2'
Partition 3 ──┘──► Partition 3'
```

Understanding this distinction helps you reason about performance. Every wide transformation introduces a shuffle, and shuffles are typically the bottleneck in Spark jobs.

## Common Transformations

### `map(func)`

Apply a function to every element. One input element → one output element.

```python
numbers = sc.parallelize([1, 2, 3, 4, 5])
squared = numbers.map(lambda x: x ** 2)
squared.collect()  # [1, 4, 9, 16, 25]
```

### `filter(func)`

Keep only elements where the function returns `True`.

```python
evens = numbers.filter(lambda x: x % 2 == 0)
evens.collect()  # [2, 4]
```

### `flatMap(func)`

Like `map`, but each input element can produce zero or more output elements. The results are flattened into a single RDD.

```python
lines = sc.parallelize(["hello world", "foo bar baz"])
words = lines.flatMap(lambda line: line.split(" "))
words.collect()  # ['hello', 'world', 'foo', 'bar', 'baz']
```

This is the classic word-splitting operation: one line → multiple words.

### `distinct()`

Remove duplicate elements. This requires a shuffle (wide transformation) because Spark needs to compare elements across all partitions.

```python
rdd = sc.parallelize([1, 2, 2, 3, 3, 3])
rdd.distinct().collect()  # [1, 2, 3]
```

### `union(other)`

Combine two RDDs. Does not remove duplicates (use `distinct()` after if needed). This is a narrow transformation — it simply concatenates the partition lists.

```python
a = sc.parallelize([1, 2, 3])
b = sc.parallelize([3, 4, 5])
a.union(b).collect()  # [1, 2, 3, 3, 4, 5]
```

### `intersection(other)`

Return elements present in both RDDs. Requires a shuffle.

```python
a.intersection(b).collect()  # [3]
```

### `subtract(other)`

Return elements in the first RDD that aren't in the second. Requires a shuffle.

```python
a.subtract(b).collect()  # [1, 2]
```

### `mapPartitions(func)`

Apply a function to each **partition** (as an iterator) rather than to each element. More efficient than `map` when you need to do per-partition setup (e.g., opening a database connection once per partition instead of once per row).

```python
def process_partition(iterator):
    # Setup that happens once per partition
    result = []
    for item in iterator:
        result.append(item * 2)
    return iter(result)

numbers.mapPartitions(process_partition).collect()
```

### `repartition(n)` and `coalesce(n)`

Change the number of partitions.

```python
# Increase or decrease partitions (triggers a full shuffle)
rdd = rdd.repartition(100)

# Decrease partitions only (avoids a full shuffle — more efficient)
rdd = rdd.coalesce(10)
```

Use `coalesce` when reducing partitions (e.g., before writing output files). Use `repartition` when you need to increase partitions or want even distribution.

## Chaining Transformations

Transformations are designed to be chained:

```python
result = (
    sc.textFile("data/logs.txt")
    .filter(lambda line: "ERROR" in line)
    .map(lambda line: line.split("\t"))
    .map(lambda fields: (fields[0], 1))
    .reduceByKey(lambda a, b: a + b)
)
```

Nothing executes until you call an action on `result`. Spark sees the entire chain and optimizes it as a unit.

## The Key Point

Transformations define **what** to compute. Actions define **when** to compute it. Every time you call a transformation, you're building a plan. The plan doesn't run until an action triggers it. This is the fundamental execution model of Spark.
