# Spark Structured Streaming — Reading & Review Questions

Use these questions two ways: as a guide while you read the notes (hunt for the answers), and as review questions afterward. Aim for answers in your own words, with a concrete example where you can.

---

## Spark Structured Streaming

1. Spark Structured Streaming uses a "micro-batch" execution model instead of processing events one at a time. What does that design choice buy Spark, and what does it cost?

2. What is the "unbounded table" abstraction, and why does it mean you can write a streaming query almost exactly like a batch query? Concretely, what changes between the batch and streaming versions of the same job?

3. A streaming aggregation's result is described as "never final." Why? And what consequence does that have for streaming queries that has no analog in batch?

4. What does a *trigger* control? Contrast the default trigger with `Trigger.ProcessingTime("10 seconds")` and with `Trigger.Once` / `Trigger.AvailableNow`.

5. You come across DStreams in an older client codebase. What are they, and how should you treat them?

6. When is Spark Structured Streaming the right choice for a streaming workload, and when should you reach for something else — and what?

---

## Reading From and Writing To Kafka

7. Kafka support isn't built into Spark. How do you add the connector, and why does the `_2.12` in `spark-sql-kafka-0-10_2.12` matter — what happens if it's wrong?

8. Every read from Kafka produces a DataFrame with the same fixed schema, regardless of topic. What are its columns, and which one always needs work before you can use it — and why?

9. What's the difference between `subscribe` and `subscribePattern`, and when would you use each?

10. `startingOffsets` accepts `earliest`, `latest`, or a JSON map — but there's a critical caveat about *when* it actually applies. What is it, and why does it trip people up?

11. Walk through how you'd deserialize a JSON payload from Kafka into a typed, flat DataFrame. What goes wrong if your schema doesn't match the data, and how does that failure show up?

12. What must be true of a DataFrame you write to the Kafka sink, and what's the standard pattern for getting it into that shape?

13. The Python Kafka consumer tracked progress via consumer groups and `commit()`. How does Spark decide where to resume instead, and what's the practical consequence — does setting `kafka.group.id` do what you'd expect?

14. When a Kafka-to-Spark connection won't work in a real cluster, what are the five usual suspects worth checking, in order?

---

## Transformations, Aggregations, and Joins

15. What distinguishes a *stateless* streaming operation from a *stateful* one? Give examples of each, and explain why stateless queries work in all three output modes.

16. Why does Spark reject Append output mode on a plain (non-windowed) aggregation? Which output modes *can* such a query use?

17. Compare Complete and Update output modes for an aggregation: what does each write to the sink every trigger, what does each cost, and when would you pick one over the other? (Tie this to the rule "choose the output mode from the sink backward.")

18. What is a stream-static join typically used for, and what's the gotcha about the static side that bites people in production?

19. The notes flag three operations for "harder cases" — stream-stream joins, deduplication (`dropDuplicates`), and `flatMapGroupsWithState`. Roughly what is each for, and what do the first two need in order to keep their state bounded?

---

## Time, Windows, Watermarks, and Production

20. Event time vs processing time: what's the difference, which one do you usually want for business questions, and what does Spark need in the data in order to use event time at all?

21. Describe the three window shapes — tumbling, sliding, session — and give a realistic use case for each.

22. What problem do watermarks solve? Mechanically, how does the engine compute the watermark, and what happens to (a) a late-arriving record and (b) a window's state once the watermark has passed?

23. With a watermark in place, how does a windowed query behave differently in Append mode versus Update mode? And what does the watermark do in Complete mode?

24. How should you choose a watermark value? Why not just set it very large to catch all the late data?

25. What does a checkpoint directory contain, and what are the rules for `checkpointLocation` in a production query?

26. What three conditions must *all* hold for Spark to deliver exactly-once output end to end? How do file/Delta sinks, the Kafka sink, and `foreachBatch` each measure up?

27. What does `maxOffsetsPerTrigger` do, and why is it essential when a query starts from `earliest` on a large topic? How do `Trigger.Once` and `Trigger.AvailableNow` differ when draining a big backlog?

28. How do you monitor a long-running streaming query, and what are the key things to alert on?

29. In the realistic end-to-end pipeline, the sink uses `outputMode("append")`. Why is that legal there when it wouldn't be for a plain aggregation? Use that to trace how the pieces of the pipeline fit together.
