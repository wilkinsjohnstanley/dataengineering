# Create Producer and Consumer

The fastest way to *see* Kafka work is the pair of console tools that ship with it: `kafka-console-producer.sh` and `kafka-console-consumer.sh`. They're not how real applications talk to Kafka — production apps use client libraries — but they're perfect for testing a cluster, poking at a topic, and building intuition. We'll use them in the hands-on exercises.

> Same Windows note as before: on Windows these are `.bat` files in `bin\windows\` (`kafka-console-producer.bat`, `kafka-console-consumer.bat`). The arguments are the same.

---

## The Console Producer

Start it pointed at a topic; it reads lines from your keyboard and sends each line as a message:

```bash
kafka-console-producer.sh --bootstrap-server localhost:9092 --topic greetings
```

You'll get a `>` prompt. Type a line, press Enter, and it's published:

```
>hello
>hi there
>kafka is fun
```

Press `Ctrl+C` to quit.

---

## The Console Consumer

Start it on the same topic in a *separate terminal*. By default it shows only messages produced *after* it starts:

```bash
kafka-console-consumer.sh --bootstrap-server localhost:9092 --topic greetings
```

With the producer and consumer both running, anything you type in the producer terminal appears in the consumer terminal within a moment. That's the whole pub-sub loop, live.

To see messages already in the topic — everything from the beginning — add `--from-beginning`:

```bash
kafka-console-consumer.sh --bootstrap-server localhost:9092 --topic greetings --from-beginning
```

To see the message key alongside the value (useful once we start sending keyed messages):

```bash
kafka-console-consumer.sh --bootstrap-server localhost:9092 --topic greetings \
  --from-beginning --property print.key=true --property key.separator=" : "
```

---

## Adding a Second Consumer — and Consumer Groups

Here's where the consumer-group behavior from the earlier notes shows up in practice.

**Two consumers, no group specified.** If you start a second console consumer with no `--group` flag, the tool assigns each one its *own* throwaway group. Since different groups each get every message, **both consumers see every message** — that's the pub-sub side of Kafka.

**Two consumers, same group.** Add `--group` with the same name to both:

```bash
kafka-console-consumer.sh --bootstrap-server localhost:9092 --topic greetings --group team-a
```

Now they're one group sharing the work. The partitions of `greetings` get split between them, and **each message goes to only one of the two consumers** — that's the point-to-point side. If the topic has just **1 partition**, only one consumer in the group can be assigned it; the other sits idle. If the topic has **3 partitions**, the two consumers split them (one gets 2, one gets 1) and both stay busy.

That contrast — same topic, different behavior depending on whether consumers share a group — is the core idea to walk away with.

---

## Inspecting a Consumer Group

To see where a group stands — which partitions it's reading and how far behind it is:

```bash
kafka-consumer-groups.sh --bootstrap-server localhost:9092 --group team-a --describe
```

Output:

```
GROUP    TOPIC      PARTITION  CURRENT-OFFSET  LOG-END-OFFSET  LAG  CONSUMER-ID
team-a   greetings  0          17              17              0    consumer-1-...
```

`LAG` is the gap between the last message in the partition (`LOG-END-OFFSET`) and the last one the group has processed (`CURRENT-OFFSET`). A lag of 0 means the group is fully caught up.

---

## Key Takeaways

- `kafka-console-producer.sh` sends each line you type as a message; `kafka-console-consumer.sh` prints messages from a topic.
- A console consumer shows only new messages by default; `--from-beginning` replays everything in the topic.
- Without `--group`, each consumer gets its own group and therefore sees every message (pub-sub). With a shared `--group`, consumers split the topic's partitions and each message goes to just one of them (point-to-point).
- With 1 partition, only one consumer in a group can be active; with more partitions, the group's consumers share them — that's partition-driven parallelism.
- `kafka-consumer-groups.sh --describe` shows a group's partition assignments and lag.
- These console tools are for testing and exploration; real applications use Kafka client libraries.
