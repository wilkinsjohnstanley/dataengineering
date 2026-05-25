# Producer API

A **producer** is any application that writes messages to Kafka. The console producer we've been using is one; a Java, Python, or Scala service using a Kafka client library is another. This note is about what a producer *does* conceptually — the moving parts are the same regardless of language, and understanding them explains a lot of Kafka's behavior.

We won't write client code here. The point is the model.

---

## What a Producer Does

Every time a producer sends a message, four things happen:

1. **Serialize** — turn the key and value into bytes. Kafka stores bytes and nothing else; making your data into bytes (and the consumer turning them back) is the application's job. For plain text or JSON, this is trivial; for structured data, apps use a serializer.
2. **Pick a partition** — decide which partition of the topic the message goes to (see below).
3. **Batch** — instead of firing off one network request per message, the producer collects messages headed for the same broker into a small batch and sends them together. This is purely an efficiency move; it's why Kafka producers get such high throughput.
4. **Send and confirm** — ship the batch to the **leader broker** for that partition, get back an acknowledgement, and retry automatically if there was a transient hiccup (a brief network blip, a leader changing brokers).

And the thing a producer *doesn't* do: know anything about consumers. It publishes to a topic and that's the end of its responsibility.

---

## Key and Value

Every message a producer sends has a **value** — the payload, the actual data — and an optional **key**.

- The **value** is what you care about: an order, a click event, a sensor reading, as JSON or text or whatever format you've agreed on.
- The **key** is metadata Kafka uses to route the message. It's optional, and lots of messages don't have one.

A worked example of a value (the producer just sends this as bytes):

```
{"orderId": 1001, "customerId": "customer-42", "amount": 59.99}
```

The key for that message might be `"customer-42"` — and that choice has consequences, which brings us to partitioning.

---

## Partitioning by Key

When the producer needs to pick a partition:

- **If the message has a key:** the producer hashes the key and uses the hash to choose a partition — deterministically. The same key always lands in the same partition. So every message keyed `"customer-42"` goes to one partition, in the order it was sent, and is therefore read in order by one consumer.
- **If the key is null:** the producer just spreads messages across the partitions roughly evenly. There's no per-message ordering guarantee across the topic, but throughput is great and for many use cases ordering doesn't matter.

This is the lever you reach for when ordering matters for *related* messages. Want all events for one account, or one device, or one user session processed in order? Give them the same key. Don't need that? Skip the key and let Kafka balance the load.

Remember the catch from the fundamentals: which partition a key maps to depends on the partition count, so changing a topic's partition count later reshuffles keys. Pick the count up front.

---

## A Word on Acknowledgements

When a producer sends a batch, it can wait for confirmation that the message is safely stored before moving on, or it can be more relaxed about it — there's a spectrum from "don't wait at all" (fastest, but a message could be lost) to "wait until every in-sync replica has it" (safest, slightly slower). Production systems that can't afford to lose data choose the strong end. The detail isn't important right now; what's worth knowing is that *durability vs. speed is a knob the producer controls*, and that the default in modern Kafka leans toward safety.

---

## Real Apps Use Client Libraries

Everything above is handled for you by Kafka's client libraries — the Java/Scala `KafkaProducer`, `confluent-kafka` for Python, and so on. An application creates one producer object, configures it (which brokers, how to serialize, how strict about acknowledgements), and calls a `send` method with a topic, optional key, and value. The library does the serializing, partitioning, batching, sending, and retrying. We're not coding that here — but when you do see producer code later, you'll recognize every step.

---

## Key Takeaways

- A producer serializes the message, picks a partition, batches with other messages, sends to the partition leader, and retries on transient failures — without knowing anything about consumers.
- Every message has a value (the payload) and an optional key.
- A key is hashed to choose a partition: same key → same partition → preserved order, read by one consumer. No key → spread evenly, no cross-topic ordering.
- Use keys to keep related messages (per account, per device, per session) ordered; skip them when ordering doesn't matter.
- Producers control a durability-vs-throughput trade-off via how long they wait for acknowledgement; modern defaults favor safety.
- Real applications use Kafka client libraries that implement all of this; the console producer is the no-code stand-in.
