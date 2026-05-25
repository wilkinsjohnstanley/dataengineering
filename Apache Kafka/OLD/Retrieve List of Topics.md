# Retrieve List of Topics

Once a Kafka cluster is running, we often need to inspect what topics exist, how they're configured, and how their partitions are distributed. Kafka provides both CLI tools and programmatic APIs for this.

---

## Using the Kafka CLI

The `kafka-topics.sh` script (or `kafka-topics.bat` on Windows) is the primary CLI tool for topic management. It ships with every Kafka installation.

### List All Topics

```bash
kafka-topics.sh --bootstrap-server localhost:9092 --list
```

Output:

```
__consumer_offsets
orders
user-clicks
sensor-readings
```

The `__consumer_offsets` topic is Kafka's internal topic for storing consumer group offsets. It's always present.

### Describe a Specific Topic

To see partition details, replication, and configuration for a single topic:

```bash
kafka-topics.sh --bootstrap-server localhost:9092 --describe --topic orders
```

Output:

```
Topic: orders   TopicId: abc123   PartitionCount: 6   ReplicationFactor: 3   Configs: retention.ms=604800000
  Topic: orders   Partition: 0   Leader: 1   Replicas: 1,2,3   Isr: 1,2,3
  Topic: orders   Partition: 1   Leader: 2   Replicas: 2,3,1   Isr: 2,3,1
  Topic: orders   Partition: 2   Leader: 3   Replicas: 3,1,2   Isr: 3,1,2
  Topic: orders   Partition: 3   Leader: 1   Replicas: 1,3,2   Isr: 1,3,2
  Topic: orders   Partition: 4   Leader: 2   Replicas: 2,1,3   Isr: 2,1,3
  Topic: orders   Partition: 5   Leader: 3   Replicas: 3,2,1   Isr: 3,2,1
```

This tells us:
- The topic has **6 partitions** with **replication factor 3**.
- Each partition's leader broker, full replica list, and current ISR.
- The configured retention is 7 days.

### Describe All Topics

Omit the `--topic` flag to describe every topic:

```bash
kafka-topics.sh --bootstrap-server localhost:9092 --describe
```

### Filter by Configuration Overrides

To see only topics with non-default configurations:

```bash
kafka-topics.sh --bootstrap-server localhost:9092 --describe --topics-with-overrides
```

### List Topics Matching a Pattern

Kafka's CLI doesn't have built-in regex filtering, but we can combine it with standard tools:

```bash
kafka-topics.sh --bootstrap-server localhost:9092 --list | grep "^user-"
```

---

## Using the Kafka AdminClient API (Java)

For programmatic access — in applications, automation scripts, or integration tests — we use the `AdminClient` class from the Kafka client library.

### Setup

Add the Kafka client dependency:

```xml
<dependency>
    <groupId>org.apache.kafka</groupId>
    <artifactId>kafka-clients</artifactId>
    <version>3.7.0</version>
</dependency>
```

### List All Topics

```java
import org.apache.kafka.clients.admin.AdminClient;
import org.apache.kafka.clients.admin.AdminClientConfig;
import org.apache.kafka.clients.admin.ListTopicsResult;

import java.util.Properties;
import java.util.Set;

public class ListTopicsExample {
    public static void main(String[] args) throws Exception {
        Properties props = new Properties();
        props.put(AdminClientConfig.BOOTSTRAP_SERVERS_CONFIG, "localhost:9092");

        try (AdminClient admin = AdminClient.create(props)) {
            // List non-internal topics
            ListTopicsResult result = admin.listTopics();
            Set<String> topicNames = result.names().get();

            System.out.println("Topics:");
            topicNames.forEach(System.out::println);
        }
    }
}
```

### Include Internal Topics

By default, `listTopics()` excludes internal topics (like `__consumer_offsets`). To include them:

```java
import org.apache.kafka.clients.admin.ListTopicsOptions;

ListTopicsOptions options = new ListTopicsOptions().listInternal(true);
Set<String> allTopics = admin.listTopics(options).names().get();
```

### Describe Topics

```java
import org.apache.kafka.clients.admin.DescribeTopicsResult;
import org.apache.kafka.clients.admin.TopicDescription;
import org.apache.kafka.common.TopicPartitionInfo;

import java.util.Collections;
import java.util.Map;

DescribeTopicsResult result = admin.describeTopics(Collections.singletonList("orders"));
Map<String, TopicDescription> descriptions = result.allTopicNameValues().get();

TopicDescription desc = descriptions.get("orders");
System.out.println("Topic: " + desc.name());
System.out.println("Partitions: " + desc.partitions().size());
System.out.println("Internal: " + desc.isInternal());

for (TopicPartitionInfo partitionInfo : desc.partitions()) {
    System.out.printf("  Partition %d: leader=%d, replicas=%s, isr=%s%n",
        partitionInfo.partition(),
        partitionInfo.leader().id(),
        partitionInfo.replicas(),
        partitionInfo.isr());
}
```

### Get Topic Configuration

```java
import org.apache.kafka.clients.admin.DescribeConfigsResult;
import org.apache.kafka.clients.admin.Config;
import org.apache.kafka.clients.admin.ConfigEntry;
import org.apache.kafka.common.config.ConfigResource;

ConfigResource resource = new ConfigResource(ConfigResource.Type.TOPIC, "orders");
DescribeConfigsResult configResult = admin.describeConfigs(Collections.singletonList(resource));
Config config = configResult.all().get().get(resource);

for (ConfigEntry entry : config.entries()) {
    if (!entry.isDefault()) {  // Only show non-default configs
        System.out.printf("  %s = %s%n", entry.name(), entry.value());
    }
}
```

---

## Using the AdminClient API (Scala)

The same Java API works from Scala. Here's a concise version:

```scala
import org.apache.kafka.clients.admin.{AdminClient, AdminClientConfig}
import java.util.Properties
import scala.jdk.CollectionConverters._

val props = new Properties()
props.put(AdminClientConfig.BOOTSTRAP_SERVERS_CONFIG, "localhost:9092")

val admin = AdminClient.create(props)
try {
  val topics = admin.listTopics().names().get().asScala
  topics.foreach(println)
} finally {
  admin.close()
}
```

---

## Useful CLI Variations

| Command | Purpose |
|---|---|
| `--list` | List all topic names |
| `--describe --topic <name>` | Partition and replica details for a topic |
| `--describe` | Describe all topics |
| `--describe --under-replicated-partitions` | Show partitions where ISR < replicas |
| `--describe --unavailable-partitions` | Show partitions with no leader |
| `--describe --topics-with-overrides` | Show topics with non-default configs |

### Check for Under-Replicated Partitions

This is a common health check:

```bash
kafka-topics.sh --bootstrap-server localhost:9092 --describe --under-replicated-partitions
```

If this returns nothing, all partitions are fully replicated. If it returns results, some followers are behind — investigate broker health.

---

## Key Takeaways

- `kafka-topics.sh --list` and `--describe` are the go-to CLI commands for inspecting topics.
- The `AdminClient` API provides programmatic access to the same information from Java or Scala.
- Use `--under-replicated-partitions` and `--unavailable-partitions` for cluster health checks.
- The `AdminClient` is autocloseable and should always be used within a try-with-resources or try-finally block.
