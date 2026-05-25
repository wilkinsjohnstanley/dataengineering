# Transformations, Aggregations, and Joins

Data is flowing — Note 2 got it into Spark from Kafka, deserialized and typed. Now: what can we *do* with it? This note is the transformation layer. The big idea to come away with is the line between **stateless** and **stateful** operations, and a solid, practical grip on **output modes** — which is where most people get tripped up. We're deliberately staying in the "no time semantics yet" world here; windows and watermarks are Note 4.

> **Pairs with:** Lab 3, Exercises 2–4.
>
> **Code in this note:** PySpark — it mirrors the lab exercises. Same APIs in Scala.

---

## Stateless Transformations — A Quick Pass

`filter`, `select`, `withColumn`, `selectExpr`, `map`, UDFs — these work on a streaming DataFrame **exactly** as they do on a batch one. No new mental model, nothing to relearn. Each micro-batch is a small DataFrame, and these operations transform it row by row with no memory of previous batches.

```python
clicks = (events
    .filter(col("event_type") == "click")
    .withColumn("amount_usd", col("amount") * col("fx_rate"))
    .selectExpr("user_id", "page", "amount_usd", "event_time"))
```

That's it — what you'd expect. Because no state is carried between batches, **stateless queries work in all three output modes** (Append, Complete, Update), and Append is the natural choice: each batch produces some new rows, you emit those new rows, done.

---

## Stateful Aggregations

Aggregations are where streaming stops looking like batch. `groupBy().agg(...)` on a stream is **stateful**: the engine keeps a running aggregate for each group in a **state store** and updates it on every micro-batch as new data arrives.

```python
per_user = (clicks
    .groupBy("user_id")
    .agg(count("*").alias("click_count"),
         sum("amount_usd").alias("total_spend")))
```

Here's the contrast to drive home: in batch, `groupBy("user_id").count()` gives *the* answer — the data is finite, the count is final. In streaming, the data keeps coming, so the count for any user is **the count so far** and will likely change in the next batch. The result table is a live thing, not a final report. That single fact is why output modes exist.

(How the engine keeps that state from growing forever — and how to bound it — is a Note 4 topic. For now: the state store holds one entry per group, and the number of distinct groups is what matters.)

---

## Output Modes — Deeply

Every streaming query declares an output mode: `.outputMode("append" | "complete" | "update")`. It answers "what do we write to the sink each trigger?" Get this wrong and the query fails at `start()` — Spark validates the mode against the query and throws a runtime error before the first batch runs. Better to understand it up front.

### Append

Emit **only rows added to the result table since the last trigger**, and never revisit them.

- For a **stateless** query: trivially correct. Each batch's new rows are final the moment they're produced. This is the default and the usual choice.
- For an **aggregation**: a problem. A running count *changes* — the row for `user_id = 42` isn't final, so "rows added, never revised" doesn't fit. Spark **rejects append on a plain aggregation** at `start()`. It *can* work for a *windowed* aggregation **with a watermark**, because then the engine knows when a window is closed and its row will never change again — but that's Note 4. Plain aggregation, no window: append is not allowed.

### Complete

Emit **the entire result table, every trigger.**

- Works for **any aggregation** — the whole table is finite (one row per group) even though the stream isn't.
- Does **not** work for stateless queries (the "whole table" there is the unbounded input — meaningless to re-emit).
- It's **expensive**: every batch writes every group, whether or not it changed. Fine for small result sets; painful for large ones.
- Good when a downstream consumer needs a **full snapshot** each time — a dashboard that wants the complete current leaderboard, a small lookup table that gets overwritten wholesale.

### Update

Emit **only rows that changed since the last trigger.**

- Works for **aggregations** — if `user_id = 42`'s count went up this batch, emit that one row; leave untouched groups alone.
- More efficient than Complete (you don't re-send unchanged rows), more flexible than Append (changes are allowed).
- The right default for most aggregation pipelines whose sink can handle upserts (a key-value store, an upsert into a warehouse table).

### Which mode works? — a decision table

| Query | Append | Complete | Update |
|---|---|---|---|
| Stateless (`filter`, `select`, `withColumn`, …) | ✅ | ❌ | ✅ |
| Aggregation, **no** windowing | ❌ | ✅ | ✅ |
| Windowed aggregation **with a watermark** | ✅ | ✅ | ✅ |
| Windowed aggregation **without** a watermark | ❌ | ✅ | ✅ |

(The windowed rows are flagged here on purpose — Note 4 explains *why* the watermark is what unlocks append, and what append actually does for a windowed query.)

**The practical rule:** pick the output mode based on **what the sink needs**, then confirm it's compatible with your query. A file sink wants append-only rows → use Append → so your query had better be stateless or windowed-with-watermark. A dashboard wants a full snapshot → use Complete → so you'd better have an aggregation. Decide from the sink backward, and let `start()` catch any mismatch early.

---

## Stream-Static Joins

Joining a **streaming** DataFrame against a **static (batch)** DataFrame is one of the most common things you'll do — it's how you *enrich* a stream with reference data: turn a `user_id` into a name and tier, a `product_id` into a category and price, a postal code into a region.

```python
# Static side — loaded once, broadcast to executors.
users = spark.read.format("delta").load("/dim/users")    # user_id, name, tier, country

# Streaming side — the live event stream from Note 2.
clicks = spark.readStream.format("kafka")....load()      # ... user_id, page, amount, event_time

enriched = (clicks.join(users, on="user_id", how="left"))   # left join: keep clicks even if no user match

query = (enriched.writeStream
    .format("parquet")
    .option("checkpointLocation", "/checkpoints/enriched-clicks")
    .outputMode("append")
    .start("/data/enriched-clicks"))
```

Mechanically: the static side is read once and broadcast; each micro-batch of the stream is joined against that in-memory copy. It's cheap and it's stateless (no state store needed for the join itself), so it plays nicely with Append.

**The gotcha:** the static side is loaded **once, when the query starts**, and it does **not refresh** while the query runs. If `/dim/users` gets new rows tomorrow, your running stream won't see them — it's still joining against yesterday's snapshot. To pick up changes you have to **restart the query** (or design around it — e.g., periodically restart, or use a sink/format that supports a refreshing lookup). When "the reference data changed but my stream is still using the old values," this is almost always why. Prefer a `left` join for enrichment so an unmatched key produces nulls rather than silently dropping the event.

---

## Things That Exist for Harder Cases

You won't need these in the labs, but you'll see them in the wild. One paragraph each so the names aren't a surprise.

- **Stream-stream joins.** Joining two *streaming* DataFrames — say, matching `impressions` to `clicks`. This is genuinely stateful: the engine has to buffer rows from each side waiting for a match on the other. To keep that buffer bounded you must declare **watermarks on both sides** and a **time-range condition** in the join (e.g., "the click is within 30 minutes after the impression"). Possible and well-supported — see the programming guide when you hit it.
- **Deduplication.** `dropDuplicates(["event_id"])` on a stream removes repeats — handy because producers retry and you get the same record twice. On a stream you should pair it with a **watermark** so the engine doesn't have to remember every ID it's ever seen (`dropDuplicatesWithinWatermark` makes that explicit in newer Spark). Common in any pipeline that needs "process each event once."
- **`flatMapGroupsWithState` / `mapGroupsWithState`.** The escape hatch for **arbitrary custom stateful logic** — sessionization, bespoke windowing, state machines, anything not expressible with the built-in operators. You get a per-group state object and full control over reading, updating, and timing it out. Powerful and fiddly; this is usually written in Scala. Reach for the docs (and Note 4's discussion of state timeouts) when a problem genuinely needs it — and confirm it does first, because the built-ins cover most cases.

---

## For Further Study

- **Structured Streaming Programming Guide**, "Operations on streaming DataFrames/Datasets" and "Output Modes" — every operator and the exact compatibility rules: <https://spark.apache.org/docs/latest/structured-streaming-programming-guide.html#output-modes>
- **Programming Guide**, "Join Operations" — stream-static and stream-stream joins with worked examples.
- *Spark: The Definitive Guide* (Chambers & Zaharia), Chapter 22, "Event-Time and Stateful Processing" — aggregations, joins, and the state store.
- Databricks engineering blog, "Arbitrary Stateful Processing in Apache Spark's Structured Streaming" — when and how to use `flatMapGroupsWithState`.

---

## Key Takeaways

- **Stateless transformations** (`filter`, `select`, `withColumn`, `selectExpr`, UDFs) behave identically to batch and work in all three output modes — Append is the natural pick.
- **Aggregations are stateful**: the engine keeps a running result per group in a state store and updates it every micro-batch, so a streaming aggregate is "the answer *so far*," never final.
- **Append** emits only new, never-revised rows (stateless queries, or windowed-with-watermark); **Complete** re-emits the whole result table every batch (any aggregation, expensive); **Update** emits only changed rows (aggregations, the efficient middle ground).
- A plain aggregation with no windowing **cannot** use Append — Spark rejects it at `start()`. Choose the output mode from what the **sink** needs, then confirm it's legal for your query; mismatches fail at `start()`.
- **Stream-static joins** enrich a stream with reference data — the static side is broadcast and the join is stateless, so Append works; but the static side is loaded **once at query start and never refreshes** without a restart.
- Know that **stream-stream joins** (need watermarks on both sides + a time bound), **deduplication** (`dropDuplicates` + watermark), and **`flatMapGroupsWithState`** (custom stateful logic) exist — and where to read more — without needing them yet.
