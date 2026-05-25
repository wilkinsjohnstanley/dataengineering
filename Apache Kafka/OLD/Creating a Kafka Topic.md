# Creating a Kafka Topic

Topics can be created through the CLI, programmatically via the AdminClient API, or automatically when a producer first writes to a non-existent topic (if auto-creation is enabled). We'll cover all three approaches and the configuration decisions involved.

---

## Topic Creation via CLI

The `kafka-topics.sh` script handles topic creation with the `--create` flag.

### Basic Creation

```bash
kafka-topics.sh --bootstrap-server localhost:9092 \
  --create \
  --topic orders \
  --partitions 6 \
  --replication-factor 3
```

This creates a topic named `orders` with 6 partitions and replication factor 3.

### Creation with Configuration Overrides

We can set topic-level configurations at creation time using `--config`:

```bash
kafka-topics.sh --bootstrap-server localhost:9092 \
  --create \
  --topic sensor-readings \
  --partitions 12 \
  --replication-factor 3 \
  --config retention.ms=86400000 \
  --config cleanup.policy=delete \
  --config max.message.bytes=5242880
```

This creates a topic with 1-day retention, delete cleanup policy, and a 5 MB max message size.

### If the Topic Already Exists

By default, the command fails if the topic already exists. To make it idempotent:

```bash
kafka-topics.sh --bootstrap-server localhost:9092 \
  --create \
  --topic orders \
  --partitions 6 \
  --replication-factor 3 \
  --if-not-exists
```

---

## Topic Creation via AdminClient API (Java)

For automated provisioning, CI/CD pipelines, or application startup, we create topics programmatically.

### Creating a Single Topic

```java
import org.apache.kafka.clients.admin.AdminClient;
import org.apache.kafka.clients.admin.AdminClientConfig;
import org.apache.kafka.clients.admin.NewTopic;
import org.apache.kafka.clients.admin.CreateTopicsResult;

import java.util.Collections;
import java.util.Properties;

public class CreateTopicExample {
    public static void main(String[] args) throws Exception {
        Properties props = new Properties();
        props.put(AdminClientConfig.BOOTSTRAP_SERVERS_CONFIG, "localhost:9092");

        try (AdminClient admin = AdminClient.create(props)) {
            NewTopic topic = new NewTopic("orders", 6, (short) 3);

            CreateTopicsResult result = admin.createTopics(Collections.singletonList(topic));
            result.all().get();  // Block until complete

            System.out.println("Topic 'orders' created successfully.");
        }
    }
}
```

### Creating a Topic with Configuration

```java
import java.util.HashMap;
import java.util.Map;

Map<String, String> topicConfig = new HashMap<>();
topicConfig.put("retention.ms", "86400000");       // 1 day
topicConfig.put("cleanup.policy", "compact");
topicConfig.put("min.insync.replicas", "2");

NewTopic topic = new NewTopic("user-profiles", 6, (short) 3);
topic.configs(topicConfig);

admin.createTopics(Collections.singletonList(topic)).all().get();
```

### Creating Multiple Topics at Once

```java
import java.util.Arrays;
import java.util.List;

List<NewTopic> topics = Arrays.asList(
    new NewTopic("orders", 6, (short) 3),
    new NewTopic("order-events", 6, (short) 3),
    new NewTopic("dead-letters", 1, (short) 3)
);

admin.createTopics(topics).all().get();
```

### Handling "Topic Already Exists"

```java
import org.apache.kafka.common.errors.TopicExistsException;
import java.util.concurrent.ExecutionException;

try {
    admin.createTopics(Collections.singletonList(topic)).all().get();
} catch (ExecutionException e) {
    if (e.getCause() instanceof TopicExistsException) {
        System.out.println("Topic already exists — skipping.");
    } else {
        throw e;
    }
}
```

---

## Topic Creation via AdminClient API (Scala)

```scala
import org.apache.kafka.clients.admin.{AdminClient, AdminClientConfig, NewTopic}
import java.util.Properties
import scala.jdk.CollectionConverters._

val props = new Properties()
props.put(AdminClientConfig.BOOTSTRAP_SERVERS_CONFIG, "localhost:9092")

val admin = AdminClient.create(props)
try {
  val topic = new NewTopic("orders", 6, 3.toShort)

  val configs = Map(
    "retention.ms" -> "86400000",
    "min.insync.replicas" -> "2"
  ).asJava
  topic.configs(configs)

  admin.createTopics(List(topic).asJava).all().get()
  println("Topic created.")
} finally {
  admin.close()
}
```

---

## Auto Topic Creation

Kafka can automatically create topics when a producer writes to a topic that doesn't exist. This is controlled by the broker setting:

```properties
auto.create.topics.enable=true   # default is true
```

When auto-creation is enabled, topics are created with the broker's default settings:

- `num.partitions` (default: 1)
- `default.replication.factor` (default: 1)

**This is almost always wrong for production.** A single partition with replication factor 1 provides no parallelism and no fault tolerance. Best practice is to **disable auto-creation** and create topics explicitly with appropriate partition counts and replication factors.

```properties
auto.create.topics.enable=false
```

---

## Choosing Partition Count

The partition count is the most impactful decision when creating a topic.

| Consideration | Guidance |
|---|---|
| **Consumer parallelism** | Max parallelism = number of partitions (one consumer per partition per group). |
| **Throughput target** | Measure single-partition throughput, then divide total target throughput by that number. |
| **Key cardinality** | If using keyed messages, ensure enough partitions to avoid hot partitions from common keys. |
| **Overhead** | Each partition costs memory and file handles on every broker that hosts a replica. |
| **Future growth** | Partitions can be increased but not decreased. Over-provisioning slightly is safer than under-provisioning. |

**Rule of thumb:** For most topics, **6–12 partitions** is a reasonable starting point. High-throughput topics (millions of msgs/sec) may need 50–100+.

---

## Choosing Replication Factor

| Factor | Meaning |
|---|---|
| **1** | No replication. Single broker failure loses data. Never use in production. |
| **2** | Survives one broker failure, but no margin during rolling upgrades. |
| **3** | Standard production setting. Survives one broker failure with a healthy ISR. |

The replication factor cannot exceed the number of brokers. For a 3-broker cluster, the maximum replication factor is 3.

Pair with `min.insync.replicas=2` and producer `acks=all` for the strongest durability guarantee.

---

## Common Topic Configurations

| Config | Default | Description |
|---|---|---|
| `retention.ms` | 604800000 (7 days) | How long messages are retained. |
| `retention.bytes` | -1 (unlimited) | Max size per partition before old segments are deleted. |
| `cleanup.policy` | `delete` | `delete` removes old segments; `compact` keeps latest per key. |
| `max.message.bytes` | 1048576 (1 MB) | Max message size for this topic. |
| `min.insync.replicas` | 1 | Min replicas that must ack a write when `acks=all`. |
| `segment.bytes` | 1073741824 (1 GB) | Size of each log segment file. |
| `compression.type` | `producer` | Broker-side compression (or defer to producer's choice). |

---

## Modifying Topics After Creation

### Increase Partitions

```bash
kafka-topics.sh --bootstrap-server localhost:9092 \
  --alter \
  --topic orders \
  --partitions 12
```

**Warning:** Increasing partitions changes key-to-partition mapping. Existing messages stay in their original partitions, but new messages with the same key may land in different partitions. This breaks ordering guarantees for keyed data.

### Change Topic Configuration

```bash
kafka-configs.sh --bootstrap-server localhost:9092 \
  --alter \
  --entity-type topics \
  --entity-name orders \
  --add-config retention.ms=172800000
```

### Delete a Topic

```bash
kafka-topics.sh --bootstrap-server localhost:9092 \
  --delete \
  --topic orders
```

Deletion is enabled by default (`delete.topic.enable=true`). The topic and all its data are removed.

---

## Key Takeaways

- Create topics explicitly with `kafka-topics.sh --create` or the `AdminClient` API — don't rely on auto-creation in production.
- Partition count determines parallelism and can be increased but not decreased.
- Replication factor 3 with `min.insync.replicas=2` is the standard production durability configuration.
- Set topic-level configs (retention, cleanup policy, max message size) at creation time.
- Increasing partitions breaks key-based ordering for existing data.
