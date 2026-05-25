# Hive: Getting Started with Docker

## Start Hive

Run the official Apache Hive image:

```
docker run -d -p 10000:10000 -p 10002:10002 --env SERVICE_NAME=hiveserver2 --name hive4 apache/hive:4.0.1
```

This starts HiveServer2 with an embedded Derby metastore. Wait about a minute for it to fully initialize.

## Connect

Open a Beeline session (Hive's SQL client):

```
docker exec -it hive4 beeline -u 'jdbc:hive2://localhost:10000/'
```

You should see a `jdbc:hive2://localhost:10000/>` prompt.

## Your First Table

```sql
CREATE TABLE hello (name STRING, greeting STRING);
INSERT INTO hello VALUES ('World', 'Hello');
SELECT greeting, name FROM hello;
```

This creates a table, inserts a row, and queries it. The syntax is familiar SQL — that's the point. Hive provides a SQL interface over distributed big data infrastructure.

Notice the query takes a few seconds even though it's just one row. That's because Hive is translating your SQL into a distributed execution plan under the hood. On a real cluster processing terabytes, that overhead is negligible. On a one-row table, it feels slow. Hive is designed for large-scale analytical workloads, not small interactive queries.

## Clean Up

When you're done, stop and remove the container:

```
docker stop hive4
docker rm hive4
```

Note that this setup uses Derby as the metastore database and doesn't persist data between container restarts. Everything you create will be lost when the container is removed. For persistent data, you'd mount a volume — but for learning and experimentation, this disposable setup is fine.