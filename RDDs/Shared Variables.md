# Shared Variables

In a distributed system, functions sent to executors normally get their own copy of every variable they reference. If a function uses a lookup dictionary, that dictionary is serialized and shipped with every task — potentially thousands of copies across the cluster.

Spark provides two types of **shared variables** to handle this more efficiently: **broadcast variables** (for sharing read-only data) and **accumulators** (for aggregating values back to the driver).

## Broadcast Variables

A **broadcast variable** distributes a read-only copy of a value to each executor (not each task). Every task on that executor shares the same copy. This is critical when multiple tasks on the same executor need access to the same large dataset — like a lookup table or a machine learning model.

### How It Works

Without broadcast:
```
Driver sends data with each task:
  Task 1 → copy of lookup table
  Task 2 → copy of lookup table
  Task 3 → copy of lookup table
  ... (hundreds of copies over the network)
```

With broadcast:
```
Driver sends data once per executor:
  Executor 1 → one copy (shared by all tasks on this executor)
  Executor 2 → one copy
  Executor 3 → one copy
```

### Usage

```python
# A lookup table we want to share
state_codes = {"NY": "New York", "IL": "Illinois", "TX": "Texas", "CA": "California"}

# Broadcast it
bc_states = sc.broadcast(state_codes)

# Use it in transformations — access via .value
rdd = sc.parallelize([("NY", 100), ("IL", 200), ("TX", 300)])
result = rdd.map(lambda x: (bc_states.value[x[0]], x[1]))
result.collect()
# [('New York', 100), ('Illinois', 200), ('Texas', 300)]
```

### When to Broadcast

- **Lookup tables** — Map codes to names, IDs to attributes, etc.
- **Configuration data** — Thresholds, feature flags, model parameters.
- **Small dimension tables for joins** — Instead of shuffling a join, broadcast the small table. (The DataFrame API's `broadcast()` hint does this automatically.)

### Size Considerations

Broadcast variables must fit in memory on every executor. As a rule of thumb, broadcast data up to a few hundred megabytes. Beyond that, consider a join instead.

```python
# Clean up when done
bc_states.unpersist()
```

## Accumulators

An **accumulator** is a variable that tasks can only **add to** — they can't read it. Only the driver can read the accumulated value. This makes accumulators useful for counters and sums that aggregate information from across the cluster.

### Basic Usage

```python
# Create an accumulator with initial value 0
error_count = sc.accumulator(0)

def count_errors(line):
    global error_count
    if "ERROR" in line:
        error_count.add(1)
    return line

lines = sc.textFile("data/logs.txt")
processed = lines.map(count_errors)
processed.count()  # Trigger execution

print(f"Errors found: {error_count.value}")
```

### Built-in Accumulators

Spark provides numeric accumulators out of the box:

```python
# Integer accumulator
counter = sc.accumulator(0)

# Float accumulator
total = sc.accumulator(0.0)
```

### Important Gotcha: Double Counting

Accumulators are updated **every time a task runs**, including retried tasks. If a task fails and is re-executed, the accumulator gets the value added again. This means:

- Accumulator values in **actions** (like `count`, `foreach`) are reliable — each task runs exactly once.
- Accumulator values in **transformations** (like `map`, `filter`) may be inaccurate — if Spark re-executes a transformation (due to caching eviction, task failure, or speculative execution), the accumulator counts those executions too.

```python
# Reliable — inside an action
rdd.foreach(lambda x: counter.add(1))

# Potentially unreliable — inside a transformation
mapped = rdd.map(lambda x: (counter.add(1), x)[1])
mapped.count()  # counter.value might be > rdd.count() if tasks were retried
```

**Best practice:** Use accumulators for monitoring and debugging, not for critical business logic. If you need exact counts, use DataFrame aggregations instead.

## Broadcast vs. Accumulator — Summary

| | Broadcast Variable | Accumulator |
|---|---|---|
| **Direction** | Driver → Executors | Executors → Driver |
| **Access** | Read-only on executors | Write-only on executors, read on driver |
| **Use case** | Share lookup data | Aggregate counters/sums |
| **Scope** | One copy per executor | One global value on driver |
