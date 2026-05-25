# Accumulators

**Accumulators** are write-only variables that executors can add to during task execution. Only the driver can read the final value. They're Spark's mechanism for aggregating simple metrics — counts, sums, flags — across distributed tasks without requiring a shuffle.

## Creating and Using Accumulators

```python
# Numeric accumulators
row_counter = sc.accumulator(0)
null_counter = sc.accumulator(0)
total_revenue = sc.accumulator(0.0)

def process_record(record):
    row_counter.add(1)
    if record["revenue"] is None:
        null_counter.add(1)
    else:
        total_revenue.add(record["revenue"])

rdd.foreach(process_record)

print(f"Total rows: {row_counter.value}")
print(f"Null revenue: {null_counter.value}")
print(f"Total revenue: {total_revenue.value}")
```

## Common Use Cases

**Row counting and validation:**

```python
bad_records = sc.accumulator(0)

def parse_line(line):
    try:
        fields = line.split(",")
        return (fields[0], float(fields[1]))
    except (IndexError, ValueError):
        bad_records.add(1)
        return None

parsed = rdd.map(parse_line).filter(lambda x: x is not None)
parsed.count()  # Trigger execution

print(f"Bad records skipped: {bad_records.value}")
```

**Tracking data quality metrics:**

```python
missing_email = sc.accumulator(0)
missing_phone = sc.accumulator(0)
duplicate_flag = sc.accumulator(0)

def audit_record(row):
    if not row.email:
        missing_email.add(1)
    if not row.phone:
        missing_phone.add(1)
    return row

rdd.map(audit_record).count()
```

**Monitoring processing progress:**

```python
processed = sc.accumulator(0)

def transform(record):
    # ... complex transformation ...
    processed.add(1)
    return result

rdd.map(transform).saveAsTextFile("output/")
print(f"Records processed: {processed.value}")
```

## Custom Accumulators

For more complex aggregation (collecting sets, building histograms), you can define custom accumulators by extending `AccumulatorParam`:

```python
from pyspark import AccumulatorParam

class SetAccumulatorParam(AccumulatorParam):
    def zero(self, initial_value):
        return set()

    def addInPlace(self, s1, s2):
        return s1 | s2

# Track unique error types
error_types = sc.accumulator(set(), SetAccumulatorParam())

def check_errors(line):
    if "ERROR" in line:
        error_type = line.split(":")[0]
        error_types.add({error_type})
    return line

rdd.map(check_errors).count()
print(f"Error types seen: {error_types.value}")
```

## The Double-Counting Problem

This is the most important thing to understand about accumulators. Spark guarantees accumulator updates are applied **exactly once** only inside **actions** (`foreach`, `count`, etc.). Inside **transformations** (`map`, `filter`), updates may be applied more than once if:

- A task fails and is retried
- A cached partition is evicted and recomputed
- Speculative execution runs a duplicate task

```python
counter = sc.accumulator(0)

# RELIABLE — inside foreach (an action)
rdd.foreach(lambda x: counter.add(1))
# counter.value == rdd.count()  ✓

# UNRELIABLE — inside map (a transformation)
counter2 = sc.accumulator(0)
mapped = rdd.map(lambda x: (counter2.add(1), x * 2)[1])
mapped.cache()
mapped.count()     # counter2 reflects first execution
mapped.count()     # counter2 is NOT double-counted (cached)
mapped.unpersist()
mapped.count()     # counter2 IS incremented again (recomputed)
```

**The rule:** Use accumulators in actions for reliable counts. Use accumulators in transformations for approximate monitoring only.

## Accumulators vs. DataFrame Aggregations

For critical business metrics, prefer DataFrame aggregations:

```python
# Accumulator approach — approximate, has caveats
null_count = sc.accumulator(0)
rdd.foreach(lambda x: null_count.add(1) if x is None else None)

# DataFrame approach — exact, optimized
df.filter(col("value").isNull()).count()
# or
df.agg(count(when(col("value").isNull(), 1)).alias("null_count")).collect()
```

DataFrame aggregations go through Spark's optimizer, are guaranteed to be accurate, and are almost always faster. Use accumulators for lightweight side-channel metrics — things you want to observe without adding steps to your main pipeline.

## Key Takeaways

- Accumulators are **write-only on executors, read-only on the driver**.
- They're best for **monitoring and debugging**: bad record counts, data quality flags, processing statistics.
- **Only trust accumulator values from actions**, not transformations.
- For critical business metrics, use DataFrame aggregations instead.
