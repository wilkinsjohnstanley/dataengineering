# Create Producer and Consumer

This document brings everything together by building a complete producer-consumer pair. We'll walk through the end-to-end message flow, cover the essential configurations for both sides, and discuss basic tuning.

---

## End-to-End Architecture

```
┌──────────────┐         ┌──────────────┐         ┌──────────────┐
│   Producer   │  ────→  │  Kafka Topic │  ────→  │   Consumer   │
│              │         │  "orders"    │         │              │
│  serialize   │         │  partition 0 │         │  poll()      │
│  partition   │         │  partition 1 │         │  deserialize │
│  send()      │         │  partition 2 │         │  process     │
│              │         │              │         │  commit      │
└──────────────┘         └──────────────┘         └──────────────┘
```

The producer serializes and sends records. Kafka stores them durably in partitions. The consumer polls for records, processes them, and commits offsets.

---

## The Producer

### Full Producer Implementation (Java)

```java
import org.apache.kafka.clients.producer.*;
import org.apache.kafka.common.serialization.StringSerializer;

import java.util.Properties;

public class OrderProducer {

    private final KafkaProducer<String, String> producer;
    private final String topic;

    public OrderProducer(String bootstrapServers, String topic) {
        this.topic = topic;

        Properties props = new Properties();
        props.put(ProducerConfig.BOOTSTRAP_SERVERS_CONFIG, bootstrapServers);
        props.put(ProducerConfig.KEY_SERIALIZER_CLASS_CONFIG, StringSerializer.class.getName());
        props.put(ProducerConfig.VALUE_SERIALIZER_CLASS_CONFIG, StringSerializer.class.getName());

        // Durability
        props.put(ProducerConfig.ACKS_CONFIG, "all");
        props.put(ProducerConfig.ENABLE_IDEMPOTENCE_CONFIG, true);

        // Throughput
        props.put(ProducerConfig.LINGER_MS_CONFIG, 20);
        props.put(ProducerConfig.BATCH_SIZE_CONFIG, 32768);  // 32 KB
        props.put(ProducerConfig.COMPRESSION_TYPE_CONFIG, "lz4");

        this.producer = new KafkaProducer<>(props);
    }

    public void send(String key, String value) {
        ProducerRecord<String, String> record = new ProducerRecord<>(topic, key, value);

        producer.send(record, (metadata, exception) -> {
            if (exception != null) {
                System.err.printf("Failed to send record with key=%s: %s%n",
                    key, exception.getMessage());
            } else {
                System.out.printf("Sent: key=%s partition=%d offset=%d%n",
                    key, metadata.partition(), metadata.offset());
            }
        });
    }

    public void close() {
        producer.close();
    }

    public static void main(String[] args) {
        OrderProducer orderProducer = new OrderProducer("localhost:9092", "orders");

        try {
            for (int i = 0; i < 50; i++) {
                String key = "customer-" + (i % 10);
                String value = String.format(
                    "{\"orderId\": %d, \"customerId\": \"%s\", \"amount\": %.2f}",
                    i, key, i * 12.50
                );
                orderProducer.send(key, value);
            }
        } finally {
            orderProducer.close();
        }
    }
}
```

---

## The Consumer

### Full Consumer Implementation (Java)

```java
import org.apache.kafka.clients.consumer.*;
import org.apache.kafka.common.serialization.StringDeserializer;

import java.time.Duration;
import java.util.Collections;
import java.util.Properties;

public class OrderConsumer {

    private final KafkaConsumer<String, String> consumer;
    private volatile boolean running = true;

    public OrderConsumer(String bootstrapServers, String topic, String groupId) {
        Properties props = new Properties();
        props.put(ConsumerConfig.BOOTSTRAP_SERVERS_CONFIG, bootstrapServers);
        props.put(ConsumerConfig.GROUP_ID_CONFIG, groupId);
        props.put(ConsumerConfig.KEY_DESERIALIZER_CLASS_CONFIG, StringDeserializer.class.getName());
        props.put(ConsumerConfig.VALUE_DESERIALIZER_CLASS_CONFIG, StringDeserializer.class.getName());

        // Offset behavior
        props.put(ConsumerConfig.AUTO_OFFSET_RESET_CONFIG, "earliest");
        props.put(ConsumerConfig.ENABLE_AUTO_COMMIT_CONFIG, false);

        // Performance
        props.put(ConsumerConfig.FETCH_MIN_BYTES_CONFIG, 1024);          // 1 KB min fetch
        props.put(ConsumerConfig.FETCH_MAX_WAIT_MS_CONFIG, 500);         // Wait up to 500ms
        props.put(ConsumerConfig.MAX_POLL_RECORDS_CONFIG, 500);          // Max records per poll

        this.consumer = new KafkaConsumer<>(props);
        consumer.subscribe(Collections.singletonList(topic));
    }

    public void run() {
        try {
            while (running) {
                ConsumerRecords<String, String> records = consumer.poll(Duration.ofMillis(1000));

                for (ConsumerRecord<String, String> record : records) {
                    process(record);
                }

                if (!records.isEmpty()) {
                    consumer.commitSync();
                }
            }
        } finally {
            consumer.close();
        }
    }

    private void process(ConsumerRecord<String, String> record) {
        System.out.printf("Received: topic=%s partition=%d offset=%d key=%s value=%s%n",
            record.topic(),
            record.partition(),
            record.offset(),
            record.key(),
            record.value());
    }

    public void shutdown() {
        running = false;
        consumer.wakeup();  // Causes poll() to throw WakeupException, breaking the loop
    }

    public static void main(String[] args) {
        OrderConsumer orderConsumer = new OrderConsumer(
            "localhost:9092", "orders", "order-processing-group"
        );

        // Register shutdown hook for graceful close
        Runtime.getRuntime().addShutdownHook(new Thread(orderConsumer::shutdown));

        orderConsumer.run();
    }
}
```

---

## Complete Producer-Consumer in Scala

```scala
import org.apache.kafka.clients.producer.{KafkaProducer, ProducerConfig, ProducerRecord, Callback, RecordMetadata}
import org.apache.kafka.clients.consumer.{KafkaConsumer, ConsumerConfig, ConsumerRecords}
import org.apache.kafka.common.serialization.{StringSerializer, StringDeserializer}

import java.util.{Collections, Properties}
import java.time.Duration
import scala.jdk.CollectionConverters._

object KafkaExample {

  val Topic = "orders"
  val BootstrapServers = "localhost:9092"

  def createProducer(): KafkaProducer[String, String] = {
    val props = new Properties()
    props.put(ProducerConfig.BOOTSTRAP_SERVERS_CONFIG, BootstrapServers)
    props.put(ProducerConfig.KEY_SERIALIZER_CLASS_CONFIG, classOf[StringSerializer].getName)
    props.put(ProducerConfig.VALUE_SERIALIZER_CLASS_CONFIG, classOf[StringSerializer].getName)
    props.put(ProducerConfig.ACKS_CONFIG, "all")
    props.put(ProducerConfig.ENABLE_IDEMPOTENCE_CONFIG, "true")
    props.put(ProducerConfig.LINGER_MS_CONFIG, "20")
    props.put(ProducerConfig.COMPRESSION_TYPE_CONFIG, "lz4")

    new KafkaProducer[String, String](props)
  }

  def createConsumer(groupId: String): KafkaConsumer[String, String] = {
    val props = new Properties()
    props.put(ConsumerConfig.BOOTSTRAP_SERVERS_CONFIG, BootstrapServers)
    props.put(ConsumerConfig.GROUP_ID_CONFIG, groupId)
    props.put(ConsumerConfig.KEY_DESERIALIZER_CLASS_CONFIG, classOf[StringDeserializer].getName)
    props.put(ConsumerConfig.VALUE_DESERIALIZER_CLASS_CONFIG, classOf[StringDeserializer].getName)
    props.put(ConsumerConfig.AUTO_OFFSET_RESET_CONFIG, "earliest")
    props.put(ConsumerConfig.ENABLE_AUTO_COMMIT_CONFIG, "false")
    props.put(ConsumerConfig.MAX_POLL_RECORDS_CONFIG, "500")

    val consumer = new KafkaConsumer[String, String](props)
    consumer.subscribe(Collections.singletonList(Topic))
    consumer
  }

  def produce(): Unit = {
    val producer = createProducer()
    try {
      for (i <- 0 until 50) {
        val key = s"customer-${i % 10}"
        val value = s"""{"orderId": $i, "customerId": "$key", "amount": ${i * 12.50}}"""
        val record = new ProducerRecord[String, String](Topic, key, value)

        producer.send(record, new Callback {
          override def onCompletion(metadata: RecordMetadata, exception: Exception): Unit = {
            if (exception != null) println(s"Send failed: ${exception.getMessage}")
            else println(s"Sent: partition=${metadata.partition()} offset=${metadata.offset()}")
          }
        })
      }
    } finally {
      producer.close()
    }
  }

  def consume(): Unit = {
    val consumer = createConsumer("order-processing-group")
    try {
      while (true) {
        val records: ConsumerRecords[String, String] = consumer.poll(Duration.ofMillis(1000))
        for (record <- records.asScala) {
          println(s"Received: partition=${record.partition()} offset=${record.offset()} " +
            s"key=${record.key()} value=${record.value()}")
        }
        if (!records.isEmpty) {
          consumer.commitSync()
        }
      }
    } finally {
      consumer.close()
    }
  }
}
```

---

## Consumer Poll Loop — Key Details

The `poll()` method is the heart of the consumer. It does more than just fetch records:

1. **Discovers the coordinator** — On the first poll, the consumer finds the group coordinator broker.
2. **Joins the consumer group** — Triggers partition assignment via the group protocol.
3. **Fetches records** — Retrieves a batch of records from assigned partitions.
4. **Sends heartbeats** — Keeps the consumer's group membership alive.

### Poll Timeout

```java
consumer.poll(Duration.ofMillis(1000));
```

The timeout controls how long `poll()` blocks if no records are available. It does **not** control how often you must call `poll()`.

### Max Poll Interval

```properties
max.poll.interval.ms=300000   # default: 5 minutes
```

If more than `max.poll.interval.ms` passes between calls to `poll()`, Kafka considers the consumer dead and triggers a rebalance. If your processing is slow, either increase this timeout or reduce `max.poll.records` so each batch processes faster.

---

## Essential Consumer Configuration

| Config | Default | Description |
|---|---|---|
| `bootstrap.servers` | — | Broker addresses for initial connection. |
| `group.id` | — | Consumer group identifier. |
| `key.deserializer` | — | Deserializer for record keys. |
| `value.deserializer` | — | Deserializer for record values. |
| `auto.offset.reset` | `latest` | Where to start if no committed offset exists: `earliest`, `latest`, or `none` (throw error). |
| `enable.auto.commit` | `true` | Auto-commit offsets periodically. Set to `false` for manual control. |
| `auto.commit.interval.ms` | `5000` | Interval for auto-commit (if enabled). |
| `max.poll.records` | `500` | Max records returned per `poll()` call. |
| `max.poll.interval.ms` | `300000` | Max time between polls before the consumer is kicked from the group. |
| `fetch.min.bytes` | `1` | Min data the broker should return per fetch. Higher values improve throughput. |
| `fetch.max.wait.ms` | `500` | Max time the broker waits to fill `fetch.min.bytes`. |
| `session.timeout.ms` | `45000` | Heartbeat-based timeout for detecting consumer failure. |
| `heartbeat.interval.ms` | `3000` | How often the consumer sends heartbeats. Must be < `session.timeout.ms`. |

---

## Graceful Shutdown

A consumer should shut down cleanly to avoid unnecessary rebalances:

```java
Runtime.getRuntime().addShutdownHook(new Thread(() -> {
    consumer.wakeup();  // Interrupts the poll loop
}));

try {
    while (true) {
        ConsumerRecords<String, String> records = consumer.poll(Duration.ofMillis(1000));
        // ... process ...
        consumer.commitSync();
    }
} catch (org.apache.kafka.common.errors.WakeupException e) {
    // Expected on shutdown — ignore
} finally {
    consumer.commitSync();  // Final commit
    consumer.close();       // Leaves the group cleanly
}
```

`consumer.wakeup()` is the only consumer method that is thread-safe. It causes the next `poll()` to throw a `WakeupException`, which we catch to exit the loop.

---

## Basic Configuration Tuning

### For Higher Throughput

| Side | Config | Change |
|---|---|---|
| Producer | `linger.ms` | Increase to 20–100 ms |
| Producer | `batch.size` | Increase to 32–64 KB |
| Producer | `compression.type` | Set to `lz4` or `zstd` |
| Consumer | `fetch.min.bytes` | Increase to 1 KB–1 MB |
| Consumer | `max.poll.records` | Increase (more records per poll) |

### For Lower Latency

| Side | Config | Change |
|---|---|---|
| Producer | `linger.ms` | Set to 0 (send immediately) |
| Producer | `batch.size` | Keep default or reduce |
| Consumer | `fetch.min.bytes` | Set to 1 (return immediately) |
| Consumer | `fetch.max.wait.ms` | Reduce to 100 ms |

### For Stronger Durability

| Side | Config | Value |
|---|---|---|
| Producer | `acks` | `all` |
| Producer | `enable.idempotence` | `true` |
| Topic | `min.insync.replicas` | `2` |
| Topic | `replication.factor` | `3` |
| Consumer | `enable.auto.commit` | `false` (manual commit after processing) |

---

## Verifying the Setup with CLI Tools

After running the producer, we can verify messages arrived using the console consumer:

```bash
kafka-console-consumer.sh --bootstrap-server localhost:9092 \
  --topic orders \
  --from-beginning \
  --property print.key=true \
  --property key.separator=" | "
```

Output:

```
customer-0 | {"orderId": 0, "customerId": "customer-0", "amount": 0.00}
customer-1 | {"orderId": 1, "customerId": "customer-1", "amount": 12.50}
customer-2 | {"orderId": 2, "customerId": "customer-2", "amount": 25.00}
...
```

Check consumer group lag:

```bash
kafka-consumer-groups.sh --bootstrap-server localhost:9092 \
  --group order-processing-group \
  --describe
```

Output:

```
GROUP                    TOPIC   PARTITION  CURRENT-OFFSET  LOG-END-OFFSET  LAG
order-processing-group   orders  0          17              17              0
order-processing-group   orders  1          16              16              0
order-processing-group   orders  2          17              17              0
```

A `LAG` of 0 means the consumer has caught up to the latest message in every partition.

---

## Key Takeaways

- A producer-consumer pair forms the basic Kafka application pattern: produce records, consume them in a poll loop, commit offsets.
- The `KafkaProducer` is thread-safe and long-lived. The `KafkaConsumer` is **not** thread-safe — use one per thread.
- Manual offset commits (`enable.auto.commit=false` with `commitSync()`) give the most control over delivery semantics.
- Tune `linger.ms` and `fetch.min.bytes` to trade latency for throughput.
- Use `consumer.wakeup()` and a shutdown hook for clean consumer shutdown.
- The CLI tools (`kafka-console-consumer.sh`, `kafka-consumer-groups.sh`) are essential for verifying end-to-end message flow.
