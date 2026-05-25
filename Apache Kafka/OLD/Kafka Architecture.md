# Kafka Architecture

This document digs into how Kafka is assembled under the hood — how brokers form a cluster, how coordination works, and how data flows from the moment a producer sends a message to the moment a consumer reads it.

---

## Cluster Architecture

A Kafka cluster is a group of **brokers** (servers) that collectively store and serve data. The cluster has no single point of failure by design — leadership is distributed, data is replicated, and any broker can serve client metadata requests.

```
┌─────────────────────────────────────────────────────────┐
│                     Kafka Cluster                       │
│                                                         │
│   ┌──────────┐    ┌──────────┐    ┌──────────┐         │
│   │ Broker 0 │    │ Broker 1 │    │ Broker 2 │         │
│   │          │    │  (ctrl)  │    │          │         │
│   │ P0-lead  │    │ P1-lead  │    │ P2-lead  │         │
│   │ P2-repl  │    │ P0-repl  │    │ P1-repl  │         │
│   └──────────┘    └──────────┘    └──────────┘         │
│                                                         │
│   ┌─────────────────────────────────────────────┐       │
│   │  Coordination: ZooKeeper or KRaft            │       │
│   └─────────────────────────────────────────────┘       │
└─────────────────────────────────────────────────────────┘
```

### How Brokers Join a Cluster

Each broker is configured with a `broker.id` and a reference to the coordination layer (ZooKeeper or KRaft controller). On startup:

1. The broker registers itself with the coordination layer.
2. It receives metadata about existing topics and partition assignments.
3. It begins serving as leader or follower for its assigned partitions.
4. It starts accepting client connections on its configured listener (default port **9092**).

---

## Coordination: ZooKeeper vs KRaft

Kafka requires a coordination mechanism for cluster metadata, leader election, and configuration management. Historically this was ZooKeeper. Since Kafka 3.3, the replacement is **KRaft** (Kafka Raft).

### ZooKeeper Mode (Legacy)

**ZooKeeper** is an external distributed coordination service. In ZooKeeper mode:

- ZooKeeper stores cluster metadata: broker registrations, topic configurations, partition leader assignments, ACLs.
- One Kafka broker is elected as the **controller** — it watches ZooKeeper for changes and manages partition leadership.
- ZooKeeper runs as a separate ensemble (typically 3 or 5 nodes).

```
Kafka Brokers  ←→  ZooKeeper Ensemble (3 nodes)
```

**Limitations of ZooKeeper:**
- Adds operational complexity (another distributed system to manage).
- Scales poorly with very large numbers of partitions (metadata bottleneck).
- Controller failover requires re-reading all metadata from ZooKeeper, which can take minutes in large clusters.

### KRaft Mode (Current Standard)

**KRaft** (Kafka Raft metadata mode) eliminates the ZooKeeper dependency entirely. Metadata is managed by Kafka itself using a Raft-based consensus protocol.

- A subset of brokers run as **controller nodes** (typically 3). These form a Raft quorum.
- One controller is the **active controller**; the others are standbys.
- Metadata is stored in an internal Kafka topic (`__cluster_metadata`), replicated via Raft.
- Regular brokers fetch metadata from the controller quorum.

```
┌────────────────────────────────┐
│     Controller Quorum (Raft)   │
│  ┌────────┐ ┌────────┐ ┌────────┐ │
│  │Ctrl 0  │ │Ctrl 1  │ │Ctrl 2  │ │
│  │(active)│ │(stby)  │ │(stby)  │ │
│  └────────┘ └────────┘ └────────┘ │
└────────────────────────────────┘
         ↕ metadata
┌────────────────────────────────┐
│       Data Brokers             │
│  Broker 0   Broker 1   Broker 2│
└────────────────────────────────┘
```

**Advantages of KRaft:**
- Simpler operations — no separate ZooKeeper cluster.
- Faster controller failover (seconds, not minutes).
- Better scalability — supports millions of partitions per cluster.
- Single security model (Kafka's own authentication/authorization).

> **For new deployments, KRaft is the recommended mode.** ZooKeeper mode is deprecated as of Kafka 3.5 and will be removed in Kafka 4.0.

---

## Data Flow: Produce to Consume

Here's what happens when a message moves through Kafka, step by step.

### Step 1: Producer Sends a Message

```
Producer                              Broker (partition leader)
   │                                        │
   │  1. Serialize key + value              │
   │  2. Determine partition                │
   │  3. Send ProduceRequest  ─────────────→│
   │                                        │  4. Append to log segment
   │                                        │  5. Replicate to followers
   │  6. Receive acknowledgement  ←─────────│
   │                                        │
```

1. The producer serializes the key and value into bytes.
2. The partitioner selects a partition (hash of key, round-robin, or custom).
3. The producer sends a `ProduceRequest` to the **leader broker** for that partition.
4. The leader appends the message to the end of the partition's log segment file on disk.
5. Follower brokers fetch the new message and append it to their own copies.
6. Once the required number of replicas acknowledge (based on the `acks` setting), the leader sends a response to the producer.

### Step 2: Replication

Replication is pull-based — followers fetch from the leader:

```
Leader Broker                      Follower Broker
      │                                  │
      │  ←── FetchRequest ──────────────│
      │  ──── FetchResponse ───────────→│
      │       (new records)              │  Append to local log
      │                                  │
```

- Followers send `FetchRequests` to the leader, specifying the offset they want to read from.
- The leader responds with any new records.
- A follower that is fully caught up is in the **In-Sync Replica set (ISR)**.
- If a follower falls too far behind (`replica.lag.time.max.ms`), it's removed from the ISR.

### Step 3: Consumer Reads the Message

```
Consumer                              Broker (partition leader)
   │                                        │
   │  1. Send FetchRequest  ──────────────→│
   │                                        │  2. Read from log segment
   │  3. Receive FetchResponse  ←──────────│
   │     (batch of records)                 │
   │  4. Deserialize and process            │
   │  5. Commit offset  ──────────────────→│
   │                                        │
```

1. The consumer sends a `FetchRequest` to the partition leader, specifying the offset to start from.
2. The broker reads from the log segment on disk (often served from the OS page cache).
3. The broker returns a batch of records.
4. The consumer deserializes and processes the records.
5. The consumer commits its new offset (to the `__consumer_offsets` topic).

---

## Disk Storage: Log Segments

Kafka stores partition data as a series of **log segment** files on disk.

```
/var/kafka-logs/orders-0/          ← partition 0 of topic "orders"
  ├── 00000000000000000000.log     ← segment file (offsets 0–9999)
  ├── 00000000000000000000.index   ← offset index
  ├── 00000000000000000000.timeindex ← timestamp index
  ├── 00000000000000010000.log     ← segment file (offsets 10000–...)
  ├── 00000000000000010000.index
  └── 00000000000000010000.timeindex
```

- Each segment has a `.log` file (the actual data), an `.index` file (offset-to-position mapping), and a `.timeindex` file (timestamp-to-offset mapping).
- The active segment is the one being written to. Older segments are read-only.
- When a segment reaches its size limit (`log.segment.bytes`, default 1 GB) or age limit (`log.roll.ms`), Kafka rolls to a new segment.
- Retention policies apply to whole segments, not individual messages.

---

## Network Protocol and Zero-Copy

Kafka achieves high throughput through several design decisions:

- **Sequential I/O** — Appending to and reading from log files is sequential, which is extremely fast on both spinning disks and SSDs.
- **Zero-copy transfer** — When serving fetch requests, Kafka uses the OS `sendfile()` system call to transfer data directly from the page cache to the network socket, bypassing user-space memory copies.
- **Batching** — Both producers and consumers work with batches of messages, amortizing the cost of network round-trips.
- **Compression** — Messages can be compressed (gzip, snappy, lz4, zstd) at the batch level, reducing network and storage costs.

---

## Key Takeaways

- A Kafka cluster is a group of brokers with distributed partition leadership — no single master.
- ZooKeeper handled coordination historically; **KRaft** is the modern replacement, simplifying operations and improving scalability.
- Data flow: producer sends to partition leader → leader writes to log → followers replicate → consumer fetches from leader.
- Partition data is stored as sequential log segment files with offset and time indexes.
- High throughput comes from sequential I/O, zero-copy transfers, batching, and compression.
