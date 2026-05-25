# Actions

**Actions** are RDD operations that trigger execution and produce a result — either returning data to the driver or writing it to an external storage system. Until an action is called, Spark's lazy transformations are just a plan. Actions are what make Spark actually do work.

## How Actions Trigger Execution

When you call an action:

1. Spark examines the full DAG of transformations leading to this RDD.
2. The Catalyst optimizer (for DataFrames) or the DAG scheduler (for RDDs) builds a physical execution plan.
3. The plan is broken into **stages** at shuffle boundaries.
4. Each stage is divided into **tasks** — one per partition.
5. Tasks are sent to executors and executed.

Every action triggers a **full re-execution** of the DAG from the source data (unless intermediate results are cached). This is why caching matters when you reuse the same RDD across multiple actions.

## Common Actions

### `collect()`

Returns all elements of the RDD to the driver as a Python list.

```python
rdd = sc.parallelize([1, 2, 3, 4, 5])
rdd.filter(lambda x: x > 2).collect()  # [3, 4, 5]
```

**Warning:** `collect()` pulls the entire dataset to the driver. On large RDDs, this will crash the driver with an OutOfMemoryError. Use it only on small results.

### `count()`

Returns the number of elements.

```python
rdd.count()  # 5
```

### `first()`

Returns the first element.

```python
rdd.first()  # 1
```

### `take(n)`

Returns the first `n` elements.

```python
rdd.take(3)  # [1, 2, 3]
```

`take` is safer than `collect` for large RDDs because it only retrieves a fixed number of elements.

### `takeSample(withReplacement, num, seed)`

Returns a random sample of `num` elements.

```python
rdd.takeSample(False, 3, seed=42)  # e.g., [4, 1, 5]
```

### `reduce(func)`

Aggregates all elements using a function. The function must be associative and commutative (the order of operations shouldn't matter).

```python
rdd.reduce(lambda a, b: a + b)  # 15
```

### `fold(zeroValue, func)`

Like `reduce`, but starts with an initial value. Applied per partition first, then across partitions.

```python
rdd.fold(0, lambda a, b: a + b)  # 15
```

### `aggregate(zeroValue, seqOp, combOp)`

The most flexible aggregation. Uses one function within partitions (`seqOp`) and another to combine partition results (`combOp`). Useful when the result type differs from the element type.

```python
# Compute sum and count simultaneously
sum_count = rdd.aggregate(
    (0, 0),                                    # Initial value: (sum, count)
    lambda acc, val: (acc[0] + val, acc[1] + 1),  # Within partition
    lambda a, b: (a[0] + b[0], a[1] + b[1])       # Combine partitions
)
# sum_count = (15, 5)
average = sum_count[0] / sum_count[1]  # 3.0
```

### `foreach(func)`

Applies a function to every element but doesn't return anything to the driver. Useful for side effects like writing to a database or logging.

```python
rdd.foreach(lambda x: print(x))  # Prints on executors, not the driver
```

Note: `print` inside `foreach` runs on executors, not your local machine. The output appears in executor logs, not your terminal.

### `saveAsTextFile(path)`

Writes the RDD to a text file (one file per partition).

```python
rdd.saveAsTextFile("output/results")
# Creates output/results/part-00000, part-00001, etc.
```

### `countByKey()` (Pair RDDs)

Returns a dictionary of counts per key.

```python
pair_rdd = sc.parallelize([("a", 1), ("b", 2), ("a", 3)])
pair_rdd.countByKey()  # {'a': 2, 'b': 1}
```

### `countByValue()`

Returns a dictionary of counts per distinct value.

```python
rdd = sc.parallelize(["apple", "banana", "apple", "cherry"])
rdd.countByValue()  # {'apple': 2, 'banana': 1, 'cherry': 1}
```

## Transformations vs. Actions — The Complete Picture

| Transformations (Lazy) | Actions (Trigger Execution) |
|---|---|
| `map`, `filter`, `flatMap` | `collect`, `count`, `first` |
| `reduceByKey`, `groupByKey` | `take`, `takeSample` |
| `join`, `union`, `distinct` | `reduce`, `fold`, `aggregate` |
| `repartition`, `coalesce` | `foreach`, `saveAsTextFile` |
| Return a new RDD | Return a value or write to storage |

The distinction is simple: **transformations return RDDs, actions return something else** (a number, a list, or nothing — in the case of writes and `foreach`).

## Multiple Actions = Multiple Executions

Each action triggers a separate execution of the DAG:

```python
rdd = sc.textFile("data/huge_file.txt").filter(lambda x: "ERROR" in x)

# These each trigger a full read and filter of the file
count = rdd.count()         # Execution 1
first_ten = rdd.take(10)    # Execution 2
rdd.saveAsTextFile("out/")  # Execution 3
```

If the intermediate RDD is expensive to compute, cache it before calling multiple actions:

```python
rdd = sc.textFile("data/huge_file.txt").filter(lambda x: "ERROR" in x)
rdd.cache()

count = rdd.count()         # Execution 1 — computes and caches
first_ten = rdd.take(10)    # Reuses cached data
rdd.saveAsTextFile("out/")  # Reuses cached data
```
