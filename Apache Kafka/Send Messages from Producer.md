# Send Messages from Producer

This note is the hands-on counterpart to the conceptual producer note: actually putting messages into a topic using the console producer, with and without keys, and confirming they arrived.

> Windows: use `kafka-console-producer.bat` / `kafka-console-consumer.bat` from `bin\windows\`; arguments are identical.

---

## What's in a Message

Every message sent to Kafka carries, at minimum:

- a **topic** — which stream it belongs to;
- a **value** — the payload (text, JSON, whatever you've agreed on);
- optionally a **key** — used to decide the partition (same key → same partition → ordered).

The console producer handles topic and value out of the box; with one extra option it'll also let you supply a key.

---

## Sending Plain Messages

Start the producer on a topic and type lines — each line becomes one message with that line as the value and no key:

```bash
kafka-console-producer.sh --bootstrap-server localhost:9092 --topic greetings
```

```
>hello world
>{"event": "login", "user": "alice"}
>any text you like
```

Each Enter publishes a message. `Ctrl+C` to exit.

Confirm they landed by reading the topic from the start in another terminal:

```bash
kafka-console-consumer.sh --bootstrap-server localhost:9092 --topic greetings --from-beginning
```

You should see every line you typed.

---

## Sending Keyed Messages

To attach a key, tell the producer to parse one from each line and what character separates key from value:

```bash
kafka-console-producer.sh --bootstrap-server localhost:9092 --topic orders \
  --property parse.key=true --property key.separator=:
```

Now type `key:value` on each line:

```
>customer-1:{"orderId": 1001, "amount": 59.99}
>customer-2:{"orderId": 1002, "amount": 12.00}
>customer-1:{"orderId": 1003, "amount": 8.50}
```

Both `customer-1` messages hash to the same partition and stay in the order you sent them. To *see* the keys and which partition each message went to, read it back with the key printed:

```bash
kafka-console-consumer.sh --bootstrap-server localhost:9092 --topic orders \
  --from-beginning --property print.key=true --property print.partition=true \
  --property key.separator=" | "
```

On a multi-partition topic you'll notice messages with the same key always report the same partition, while different keys are spread around — exactly the behavior described in the producer note.

---

## Real Apps Don't Type Messages

The console producer is for testing and demos. A real application uses a Kafka client library: it creates a producer object, then calls a `send` method with a topic, optional key, and value — in a loop, from an event handler, wherever messages originate. The library does the serializing, partitioning, batching, and retrying. The *concept* is exactly what you just did by hand; only the interface changes.

---

## Key Takeaways

- A message is a topic, a value, and an optional key; the console producer sends one message per line you type.
- `--property parse.key=true --property key.separator=:` lets the console producer attach a key (`key:value` per line).
- Read messages back with `kafka-console-consumer.sh --from-beginning`, optionally adding `print.key=true` and `print.partition=true` to see keys and partition placement.
- Same key → same partition → preserved order; this is visible directly in the consumer's partition column.
- The console producer is a stand-in for application code that calls a client library's `send` method — the underlying behavior is the same.
