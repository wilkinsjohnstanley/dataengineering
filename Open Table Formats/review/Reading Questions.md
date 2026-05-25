# Reading Questions: Lakehouse Table Formats

Use these questions to guide your reading. You don't need to write full answers — just enough notes to discuss each one. Questions are roughly in the order the topics appear in the readings.

---

## Table Concepts

1. What does each letter of ACID stand for, and which one does plain Parquet on object storage actually give you on its own?
2. Both Delta and Iceberg achieve atomicity through a single mechanism. What is it, conceptually? (Hint: think about what one operation has to be atomic for everything else to work.)
3. Why is partitioning by a high-cardinality column like `user_id` usually a bad idea? What problem does it create?
4. Which schema changes are safe to make without rewriting data, and which ones require a rewrite? Pick three examples.
5. Why does Iceberg track columns by internal ID rather than by name? What problem does that solve that name-based tracking (Delta's default) doesn't?
6. What's the central tradeoff with time travel? Why can't you just keep all snapshots forever?

---

## Delta Lake

7. When you run an `UPDATE` on a Delta table, what actually happens to the underlying Parquet files? Why does this design choice make time travel possible?
8. Delta enforces schema by default — a write with mismatched columns is rejected. How do you intentionally evolve the schema, and why is the explicit opt-in the right default?

---

## Apache Iceberg

9. Iceberg's metadata is structured as a tree (metadata.json → manifest list → manifests → data files), while Delta's is a linear log. What advantage does the tree structure give Iceberg on very large tables?
10. What is partition evolution, and why is it Iceberg's headline feature? Walk through an example of when you'd actually use it.
11. Iceberg requires a catalog; Delta doesn't. What does a catalog do, and why does Iceberg's design depend on having one?
12. When would a team realistically pick Delta over Iceberg, and vice versa? Name at least one reason for each.

---

## Table Maintenance

13. What are the three problems that compound over time in an unmaintained lakehouse table? Briefly describe each.
14. Compaction (`OPTIMIZE` / `rewrite_data_files`) reduces small files but doesn't actually free up disk space. What's the separate operation that does, and what do you give up by running it?
15. What does Z-ordering (or Iceberg's sort/cluster) do, and how does it work together with Parquet's per-file statistics to speed up queries?
16. Why does Delta default to a 7-day minimum retention for `VACUUM`, and what's the risk of overriding it?