# Kafka Streaming — Reading & Discussion Questions

## Introduction to Streaming

1. What's the core difference between batch and stream processing? Give an example of when you'd want each.
2. What does it mean to call an event stream "unbounded"? Why does that matter for how we process it?
3. Name two real-world use cases where streaming is clearly better than batch, and explain why.

## Pub-Sub Messaging

4. In a pub-sub system, why don't producers need to know about consumers?
5. How does pub-sub scale better than point-to-point integrations as you add more systems?

## Introduction to Kafka

6. Kafka is often called a "distributed commit log." What does that mean in plain language?
7. What's the key difference between Kafka and a traditional message queue (like RabbitMQ) when it comes to message retention?

## Kafka Fundamentals

8. What are the parts of a Kafka message?
9. What is a partition, and why does Kafka split topics into partitions?
10. What is an offset, and who is responsible for tracking it?
11. What does replication factor mean? What's a typical production value and why?

## Kafka Architecture

12. What is a broker? What's the difference between a broker and a cluster?
13. For a given partition, what's the difference between the leader and a follower?
14. What happens when a partition's leader broker goes down?

## Topics, Brokers, Consumers, Producers

15. Explain the difference between the *logical* view of a topic and the *physical* view.
16. What is a consumer group, and what does it let you do?
17. If a topic has 4 partitions and a consumer group has 6 consumers, what happens?
18. Two different consumer groups subscribe to the same topic. Do they see the same messages or split them up? Why?

## Creating a Kafka Topic

19. What two things do you have to decide when creating a topic? Why do they matter?
20. Can you increase the number of partitions on an existing topic? Can you decrease them?

## Retrieve List of Topics

21. What does `kafka-topics.sh --describe` show you that `--list` doesn't?
22. What is the `__consumer_offsets` topic, and why does it exist?

## Producer & Consumer (CLI + Concepts)

23. When a producer sends a message with a key, how does Kafka decide which partition it goes to?
24. What happens if a producer sends messages without a key?
25. Why is it useful that messages with the same key always land in the same partition?