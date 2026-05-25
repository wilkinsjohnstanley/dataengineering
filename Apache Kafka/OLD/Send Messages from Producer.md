# Send Messages from Producer

With the Producer API configured, we now focus on actually sending records to Kafka. We'll cover how to construct records, the difference between synchronous and asynchronous sends, and how to handle errors.

---

## The ProducerRecord

Every message sent to Kafka is wrapped in a **`ProducerRecord`**. It contains:

| Field | Required | Description |
|---|---|---|
| `topic` | Yes | The target topic name. |
| `value` | Yes | The message payload. |
| `key` | No | Determines partition assignment. Null keys use sticky partitioning. |
| `partition` | No | Explicit partition override. Bypasses the partitioner. |
| `timestamp` | No | Custom timestamp. Defaults to current time. |
| `headers` | No | Key-value metadata pairs. |

### Constructing Records

```java
// Minimal — topic and value only
ProducerRecord<String, String> record1 =
    new ProducerRecord<>("orders", "{\"orderId\": 1001, \"amount\": 59.99}");

// With key — ensures all records for this customer go to the same partition
ProducerRecord<String, String> record2 =
    new ProducerRecord<>("orders", "customer-42", "{\"orderId\": 1001, \"amount\": 59.99}");

// With explicit partition
ProducerRecord<String, String> record3 =
    new ProducerRecord<>("orders", 0, "customer-42", "{\"orderId\": 1001, \"amount\": 59.99}");

// With timestamp
ProducerRecord<String, String> record4 =
    new ProducerRecord<>("orders", 0, System.currentTimeMillis(),
        "customer-42", "{\"orderId\": 1001, \"amount\": 59.99}");
```

### Adding Headers

```java
record2.headers()
    .add("source", "checkout-service".getBytes())
    .add("correlationId", "abc-123".getBytes());
```

---

## Sending Messages: Three Approaches

### 1. Fire and Forget

Send the message and don't check whether it arrived. The fastest approach, but messages can be silently lost.

```java
producer.send(record);
```

The `send()` method returns a `Future<RecordMetadata>`, but we're ignoring it here. With `acks=0`, the producer won't even wait for broker acknowledgement.

**Use case:** Metrics, logs, or other data where occasional loss is acceptable.

### 2. Synchronous Send

Block until the broker acknowledges the message. We call `.get()` on the returned `Future`:

```java
import org.apache.kafka.clients.producer.RecordMetadata;

try {
    RecordMetadata metadata = producer.send(record).get();

    System.out.printf("Sent to topic=%s partition=%d offset=%d timestamp=%d%n",
        metadata.topic(),
        metadata.partition(),
        metadata.offset(),
        metadata.timestamp());
} catch (Exception e) {
    System.err.println("Send failed: " + e.getMessage());
    // Handle or rethrow
}
```

**Characteristics:**
- Blocks the calling thread until the broker responds (or the send times out).
- Throughput is low — only one in-flight request at a time.
- Good for testing and scenarios where ordering and confirmation are critical.

### 3. Asynchronous Send with Callback

Send the message and register a callback that fires when the broker responds. This is the **recommended approach** for production.

```java
import org.apache.kafka.clients.producer.Callback;

producer.send(record, new Callback() {
    @Override
    public void onCompletion(RecordMetadata metadata, Exception exception) {
        if (exception != null) {
            System.err.println("Send failed: " + exception.getMessage());
            // Log, retry, send to dead-letter queue, etc.
        } else {
            System.out.printf("Sent to partition=%d offset=%d%n",
                metadata.partition(), metadata.offset());
        }
    }
});
```

Or with a lambda:

```java
producer.send(record, (metadata, exception) -> {
    if (exception != null) {
        log.error("Failed to send record", exception);
    }
});
```

**Characteristics:**
- Non-blocking — the calling thread continues immediately.
- Callbacks are invoked in the producer's I/O thread, so keep them fast (don't do heavy processing).
- Multiple sends can be in flight simultaneously, maximizing throughput.

---

## Asynchronous Send in Scala

```scala
import org.apache.kafka.clients.producer.{Callback, RecordMetadata}

val record = new ProducerRecord[String, String]("orders", "customer-42", """{"orderId": 1001}""")

producer.send(record, new Callback {
  override def onCompletion(metadata: RecordMetadata, exception: Exception): Unit = {
    if (exception != null) {
      println(s"Send failed: ${exception.getMessage}")
    } else {
      println(s"Sent to partition=${metadata.partition()} offset=${metadata.offset()}")
    }
  }
})
```

---

## Sending Multiple Messages

### Simple Loop

```java
for (int i = 0; i < 1000; i++) {
    ProducerRecord<String, String> record = new ProducerRecord<>(
        "orders",
        "key-" + (i % 10),
        "{\"orderId\": " + i + "}"
    );
    producer.send(record, (metadata, ex) -> {
        if (ex != null) log.error("Send failed", ex);
    });
}

// Flush to ensure all buffered messages are sent
producer.flush();
```

`flush()` blocks until all in-flight sends complete. Useful at the end of a batch or before shutdown.

### Closing the Producer

```java
producer.close();  // Blocks until all sends complete, then releases resources
```

Or with a timeout:

```java
producer.close(Duration.ofSeconds(10));  // Force close after 10 seconds
```

Always close the producer when the application shuts down. `close()` calls `flush()` internally.

---

## Error Handling

Errors from the producer fall into two categories:

### Retriable Errors

These are transient failures that the producer can recover from by retrying:

- `NotLeaderOrFollowerException` — The broker is no longer the partition leader. The producer refreshes metadata and retries.
- `NetworkException` — Temporary connectivity issue.
- `TimeoutException` — The broker didn't respond in time.

With default retry configuration (`retries=2147483647`, `delivery.timeout.ms=120000`), the producer retries automatically for up to 2 minutes.

### Non-Retriable Errors

These require intervention — retrying won't help:

- `SerializationException` — The serializer failed to convert the record to bytes. Fix the data.
- `RecordTooLargeException` — The message exceeds `max.request.size` or the broker's `message.max.bytes`.
- `AuthorizationException` — The producer lacks permission to write to the topic.

### Error Handling Pattern

```java
producer.send(record, (metadata, exception) -> {
    if (exception == null) {
        // Success
        return;
    }

    if (exception instanceof RetriableException) {
        // Already retried up to delivery.timeout.ms — log and alert
        log.error("Retriable send failed after retries", exception);
        metrics.increment("kafka.send.retriable.failure");
    } else {
        // Non-retriable — send to dead-letter topic or error queue
        log.error("Non-retriable send failure", exception);
        sendToDeadLetterQueue(record, exception);
    }
});
```

---

## Ordering Guarantees

### Within a Partition

Kafka guarantees that messages sent to the same partition by a single producer are stored in send order — **if** idempotence is enabled (default since Kafka 3.0).

Without idempotence, retries can reorder messages. The legacy workaround was:

```properties
max.in.flight.requests.per.connection=1  # prevents reordering, but kills throughput
```

With `enable.idempotence=true`, Kafka handles ordering correctly even with `max.in.flight.requests.per.connection=5` (the default).

### Across Partitions

There is **no ordering guarantee** across partitions. If ordering matters for a set of records, ensure they share the same key so they land in the same partition.

---

## Complete Send Example

```java
import org.apache.kafka.clients.producer.*;
import org.apache.kafka.common.serialization.StringSerializer;
import java.util.Properties;

public class OrderProducer {
    public static void main(String[] args) {
        Properties props = new Properties();
        props.put(ProducerConfig.BOOTSTRAP_SERVERS_CONFIG, "localhost:9092");
        props.put(ProducerConfig.KEY_SERIALIZER_CLASS_CONFIG, StringSerializer.class.getName());
        props.put(ProducerConfig.VALUE_SERIALIZER_CLASS_CONFIG, StringSerializer.class.getName());
        props.put(ProducerConfig.ACKS_CONFIG, "all");
        props.put(ProducerConfig.LINGER_MS_CONFIG, 10);
        props.put(ProducerConfig.COMPRESSION_TYPE_CONFIG, "lz4");

        try (KafkaProducer<String, String> producer = new KafkaProducer<>(props)) {

            for (int i = 0; i < 100; i++) {
                String key = "customer-" + (i % 5);
                String value = String.format("{\"orderId\": %d, \"amount\": %.2f}", i, i * 9.99);

                ProducerRecord<String, String> record = new ProducerRecord<>("orders", key, value);

                producer.send(record, (metadata, exception) -> {
                    if (exception != null) {
                        System.err.println("Send failed: " + exception.getMessage());
                    } else {
                        System.out.printf("Sent: partition=%d offset=%d%n",
                            metadata.partition(), metadata.offset());
                    }
                });
            }

        }  // close() is called automatically by try-with-resources
    }
}
```

---

## Key Takeaways

- `ProducerRecord` wraps the topic, key, value, and optional metadata for each message.
- Three send modes: fire-and-forget, synchronous (`.get()`), and asynchronous (callback). Async with callbacks is the production standard.
- Retriable errors are handled automatically by the producer's retry mechanism. Non-retriable errors need application-level handling.
- With idempotence enabled (default in Kafka 3.0+), ordering within a partition is preserved even with retries and multiple in-flight requests.
- Always close the producer on shutdown to flush buffered messages.
