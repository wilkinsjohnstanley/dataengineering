# Producer API

The Kafka **Producer API** is the client library used to send records to Kafka topics. It handles serialization, partitioning, batching, compression, and delivery guarantees. We'll cover the API in Java/Scala, focusing on the configuration options that matter most in production.

---

## Producer Lifecycle

```
1. Configure  →  2. Create KafkaProducer  →  3. Send records  →  4. Close
```

A `KafkaProducer` is thread-safe and designed to be long-lived. Create one instance and reuse it across threads — do not create a producer per message.

---

## Basic Producer Setup (Java)

```java
import org.apache.kafka.clients.producer.KafkaProducer;
import org.apache.kafka.clients.producer.ProducerConfig;
import org.apache.kafka.clients.producer.ProducerRecord;
import org.apache.kafka.common.serialization.StringSerializer;

import java.util.Properties;

Properties props = new Properties();
props.put(ProducerConfig.BOOTSTRAP_SERVERS_CONFIG, "localhost:9092");
props.put(ProducerConfig.KEY_SERIALIZER_CLASS_CONFIG, StringSerializer.class.getName());
props.put(ProducerConfig.VALUE_SERIALIZER_CLASS_CONFIG, StringSerializer.class.getName());

KafkaProducer<String, String> producer = new KafkaProducer<>(props);
```

### Basic Producer Setup (Scala)

```scala
import org.apache.kafka.clients.producer.{KafkaProducer, ProducerConfig, ProducerRecord}
import org.apache.kafka.common.serialization.StringSerializer
import java.util.Properties

val props = new Properties()
props.put(ProducerConfig.BOOTSTRAP_SERVERS_CONFIG, "localhost:9092")
props.put(ProducerConfig.KEY_SERIALIZER_CLASS_CONFIG, classOf[StringSerializer].getName)
props.put(ProducerConfig.VALUE_SERIALIZER_CLASS_CONFIG, classOf[StringSerializer].getName)

val producer = new KafkaProducer[String, String](props)
```

---

## Serialization

Kafka messages are byte arrays on the wire. The producer **serializer** converts Java/Scala objects into bytes. The consumer **deserializer** converts them back.

### Built-In Serializers

| Serializer | Class | Use Case |
|---|---|---|
| String | `StringSerializer` | Plain text, JSON strings |
| Integer | `IntegerSerializer` | Integer keys/values |
| Long | `LongSerializer` | Long keys/values |
| ByteArray | `ByteArraySerializer` | Pre-serialized data |
| ByteBuffer | `ByteBufferSerializer` | NIO buffers |

### Custom Serializers

For structured data (POJOs, case classes), we implement the `Serializer` interface:

```java
import org.apache.kafka.common.serialization.Serializer;
import com.fasterxml.jackson.databind.ObjectMapper;

public class OrderSerializer implements Serializer<Order> {
    private final ObjectMapper mapper = new ObjectMapper();

    @Override
    public byte[] serialize(String topic, Order order) {
        try {
            return mapper.writeValueAsBytes(order);
        } catch (Exception e) {
            throw new RuntimeException("Failed to serialize Order", e);
        }
    }
}
```

### Schema Registry Serializers

In production, **Avro** or **Protobuf** with Confluent Schema Registry is the standard approach:

```java
props.put(ProducerConfig.KEY_SERIALIZER_CLASS_CONFIG,
    "io.confluent.kafka.serializers.KafkaAvroSerializer");
props.put(ProducerConfig.VALUE_SERIALIZER_CLASS_CONFIG,
    "io.confluent.kafka.serializers.KafkaAvroSerializer");
props.put("schema.registry.url", "http://localhost:8081");
```

Avro + Schema Registry provides schema evolution, compatibility checking, and compact binary encoding.

---

## Partitioning Strategies

When the producer sends a record, it must determine which partition to write to.

### Default Behavior

| Scenario | Strategy |
|---|---|
| Key is not null | `hash(key) % numPartitions` — consistent partition assignment per key |
| Key is null | Sticky partitioner — batches to one partition, then rotates |

The default partitioner uses **murmur2** hashing. Messages with the same key always go to the same partition (as long as the partition count doesn't change).

### Custom Partitioner

Implement the `Partitioner` interface to control assignment:

```java
import org.apache.kafka.clients.producer.Partitioner;
import org.apache.kafka.common.Cluster;

public class RegionPartitioner implements Partitioner {

    @Override
    public int partition(String topic, Object key, byte[] keyBytes,
                         Object value, byte[] valueBytes, Cluster cluster) {
        String region = (String) key;
        int numPartitions = cluster.partitionCountForTopic(topic);

        // Route "us-east" to partition 0, everything else by hash
        if ("us-east".equals(region)) {
            return 0;
        }
        return Math.abs(region.hashCode()) % numPartitions;
    }

    @Override public void close() {}
    @Override public void configure(java.util.Map<String, ?> configs) {}
}
```

Register it:

```properties
partitioner.class=com.example.RegionPartitioner
```

---

## Acknowledgements (acks)

The **`acks`** configuration controls how many brokers must confirm a write before the producer considers it successful.

| Value | Behavior | Durability | Throughput |
|---|---|---|---|
| `acks=0` | Producer doesn't wait for any acknowledgement. Fire and forget. | Lowest — messages can be lost. | Highest |
| `acks=1` | Leader writes to its local log and acknowledges. | Medium — lost if leader dies before replication. | High |
| `acks=all` (or `-1`) | Leader waits for all ISR replicas to acknowledge. | Highest — no data loss as long as ISR >= `min.insync.replicas`. | Lowest |

**Production recommendation:** `acks=all` with `min.insync.replicas=2` and `replication.factor=3`.

```properties
acks=all
```

---

## Retries and Idempotence

### Retries

```properties
retries=2147483647          # effectively unlimited (default since Kafka 2.1)
delivery.timeout.ms=120000  # total time to retry before giving up (default: 2 min)
retry.backoff.ms=100        # wait between retries
```

With retries enabled and `acks=all`, transient broker failures are handled transparently.

### Idempotent Producer

Retries can cause duplicate messages if the broker received the message but the acknowledgement was lost. **Idempotent producers** solve this:

```properties
enable.idempotence=true
```

When enabled, the producer assigns each message a sequence number. The broker deduplicates based on (producer ID, partition, sequence number). This guarantees **exactly-once delivery** to a single partition, even with retries.

Idempotence is enabled by default since Kafka 3.0 when `acks=all`.

---

## Batching and Compression

Kafka producers don't send messages one at a time. They accumulate messages into **batches** for efficiency.

### Batching Configuration

```properties
batch.size=16384            # Max batch size in bytes (default: 16 KB)
linger.ms=5                 # Wait up to 5ms to fill a batch before sending
```

- `batch.size`: Maximum bytes per batch per partition. Larger batches = better throughput, more latency.
- `linger.ms`: How long to wait for more messages before sending an incomplete batch. Set to 0 for minimum latency.

### Compression

Compression is applied at the batch level:

```properties
compression.type=lz4    # Options: none, gzip, snappy, lz4, zstd
```

| Algorithm | Compression Ratio | Speed | CPU Cost |
|---|---|---|---|
| `none` | 1:1 | N/A | None |
| `snappy` | Good | Fast | Low |
| `lz4` | Good | Fastest | Low |
| `gzip` | Best | Slow | High |
| `zstd` | Best | Fast | Medium |

**Production recommendation:** `lz4` or `zstd` — good compression with low CPU overhead.

---

## Buffer Memory and Backpressure

```properties
buffer.memory=33554432      # Total buffer memory in bytes (default: 32 MB)
max.block.ms=60000          # How long send() blocks if buffer is full (default: 60s)
```

The producer buffers unsent messages in memory. If the buffer fills up (because the broker is slow or unreachable), `send()` blocks for up to `max.block.ms` and then throws a `TimeoutException`.

---

## Essential Producer Configuration Summary

| Config | Default | Recommended | Purpose |
|---|---|---|---|
| `bootstrap.servers` | — | Cluster addresses | Initial broker connections |
| `key.serializer` | — | Match your key type | Key serialization |
| `value.serializer` | — | Match your value type | Value serialization |
| `acks` | `all` (3.0+) | `all` | Durability guarantee |
| `enable.idempotence` | `true` (3.0+) | `true` | Deduplicate retries |
| `retries` | `2147483647` | Default | Retry on transient failures |
| `delivery.timeout.ms` | `120000` | Tune to SLA | Total time for send + retries |
| `linger.ms` | `0` | `5–100` | Batch fill wait time |
| `batch.size` | `16384` | `32768–65536` | Batch size per partition |
| `compression.type` | `none` | `lz4` or `zstd` | Batch compression |
| `buffer.memory` | `33554432` | Tune to throughput | Total producer buffer |

---

## Key Takeaways

- The `KafkaProducer` is thread-safe and should be reused — create once, close on shutdown.
- Serializers convert objects to bytes; use Avro + Schema Registry for production workloads.
- The default partitioner hashes the key; null keys use sticky partitioning.
- `acks=all` with idempotence enabled is the standard for durable, deduplicated writes.
- Batching (`linger.ms`, `batch.size`) and compression (`lz4`/`zstd`) are the primary throughput levers.
