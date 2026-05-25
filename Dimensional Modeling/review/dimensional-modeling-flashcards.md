# Dimensional Modeling — Review Flashcards

---

## Core Concepts

**Q: What is dimensional modeling and who popularized it?**
A: A design approach for organizing data to make analytical querying simple and fast. Popularized by **Ralph Kimball**. The core idea: separate data into things that happened (**facts**) and the context around what happened (**dimensions**).

---

**Q: What is the fundamental difference in design philosophy between OLTP and dimensional models?**
A: An **OLTP (transactional)** database is optimized for individual operations (inserts, updates, deletes) — it normalizes heavily to eliminate redundancy. A **dimensional model** is optimized for analytical queries — it intentionally denormalizes to minimize joins and query complexity. Same tools, different goals.

---

**Q: What are the two primary types of tables in a dimensional model?**
A: **Fact tables** — store measurable events (what happened). **Dimension tables** — describe the entities involved in those events (who, what, where, when, how).

---

**Q: What does a fact table contain?**
A: Each row represents one business event at the declared grain. It contains **numeric measures** (revenue, quantity, duration) and **foreign keys** pointing to dimension tables.

---

**Q: What does a dimension table contain?**
A: Rows representing instances of business entities (products, customers, stores, dates). Columns are descriptive attributes — names, categories, addresses, tiers. Dimension tables are typically wide and flat.

---

**Q: What is the grain of a fact table?**
A: The precise definition of what one row represents — e.g., "one line item on a receipt" or "one package shipped." The grain determines which dimensions attach to the fact table, which measures belong on it, and what questions it can answer.

---

**Q: Why is declaring the grain the most important decision in dimensional modeling?**
A: An unclear or inconsistent grain causes miscounts. For example, if you think the grain is "one transaction" but it's actually "one line item," you'll overcount transactions whenever a customer buys more than one product. The numbers look plausible but are wrong — and that's what makes grain mistakes dangerous.

---

**Q: What is a bridge table and when is it used?**
A: A bridge table resolves **many-to-many relationships** that don't fit cleanly into the fact-dimension model (e.g., students enrolled in multiple courses, where each course also has multiple students). It sits between two dimensions to resolve the relationship without duplicating fact rows.

---

**Q: What are conformed dimensions?**
A: Dimension tables that are **shared across multiple fact tables**. They allow cross-process analysis — e.g., a product dimension used by both a sales fact table and a returns fact table lets you calculate return rates by product category.

---

## Star Schema vs. Snowflake Schema

**Q: What is a star schema?**
A: A dimensional model layout where each dimension is a single **flat, denormalized table**. All descriptive attributes live directly on the dimension. The fact table sits in the center with dimension tables radiating outward — visually resembling a star.

---

**Q: What is a snowflake schema?**
A: A dimensional model layout where dimensions are **normalized** — broken into sub-tables to eliminate redundancy. Hierarchies (e.g., product → subcategory → category → department) are split into separate tables joined by foreign keys.

---

**Q: What are the advantages of a star schema?**
A: Simpler queries (fewer joins), better query performance, and easier for BI tools like Tableau and Power BI which expect the one-fact-surrounded-by-dimensions pattern. Analyst-friendly — anyone can read the model and understand it quickly.

---

**Q: What are the advantages of a snowflake schema?**
A: Eliminates data redundancy, enforces referential integrity more strictly (hierarchy changes propagate automatically), and can simplify ETL when hierarchies come from separate source systems.

---

**Q: What is the tradeoff of a snowflake schema?**
A: More complex queries with deeper join chains. Harder to write, harder to read, and slower to execute. To query "total revenue by region" in a snowflake, you might join Sales → Store → City → State → Region instead of just Sales → Store.

---

**Q: Which schema is more common in modern data warehousing, and why?**
A: **Star schema** is far more common. Storage savings from snowflaking are rarely worth the added query complexity, especially since modern columnar formats (Parquet, ORC) compress repeated values efficiently anyway.

---

**Q: Give an example of when snowflaking a dimension might be the right call.**
A: When a hierarchy changes frequently. In a star schema, reassigning all New York stores from "Northeast" to "Atlantic" requires updating every affected row. In a snowflake schema, you update one row in the region table and every store picks up the change automatically through the join.

---

## Slowly Changing Dimensions (SCDs)

**Q: What problem do Slowly Changing Dimensions (SCDs) solve?**
A: They define how to handle dimension attributes that change over time (e.g., a customer moves cities, a product gets recategorized, an employee changes roles). The strategy determines whether historical reports reflect what things looked like *at the time of the event* or only what they look like *now*.

---

**Q: What are the three standard SCD types?**
A: **Type 1** — Overwrite. **Type 2** — Add a new row. **Type 3** — Add a column.

---

**Q: Describe SCD Type 1. When should you use it?**
A: Overwrite the old value with the new one. No history is preserved. Use it when history doesn't matter for that attribute — fixing a typo, correcting a data entry error, updating a description where the old value was simply wrong.

---

**Q: What is the downside of SCD Type 1?**
A: You lose the ability to report on what things looked like at a point in time. Historical fact rows now link to the updated dimension value, so reports may be misleading — e.g., a customer's past sales appear under their new city, not the city where they lived when the purchases occurred.

---

**Q: Describe SCD Type 2. When should you use it?**
A: Keep the old row and **insert a new row** with a new surrogate key when a value changes. Add columns to track validity: `effective_date`, `expiration_date`, and `is_current`. Use it when you need accurate historical reporting — customer location, employee department, product category.

---

**Q: How does SCD Type 2 preserve historical accuracy in fact tables?**
A: Fact rows loaded before a change point to the old surrogate key; new fact rows point to the new surrogate key. Because the foreign key in the fact table is the surrogate (not the natural key), historical queries automatically retrieve the correct dimension version.

---

**Q: Why are surrogate keys essential for SCD Type 2?**
A: When a dimension record is versioned, the natural key (e.g., `CUST-5001`) is the same on multiple rows — it can't serve as a primary key. The surrogate key gives each version a unique identifier so fact rows can point to a specific version.

---

**Q: What columns are typically added to a dimension table to support SCD Type 2?**
A: `effective_date` (when this version became active), `expiration_date` (when it was superseded — often `9999-12-31` for current rows), and `is_current` (boolean flag for the active version).

---

**Q: Describe SCD Type 3. When should you use it?**
A: Add a **new column** to hold the previous value alongside the current one. One row per entity, but both current and prior values are accessible. Use it when only one level of history ("current vs. previous") is sufficient.

---

**Q: What is the main limitation of SCD Type 3?**
A: It only captures **one prior state**. If the value changes again, the oldest prior value is lost. Not suitable when full history is required.

---

**Q: Can a single dimension table use different SCD types for different columns?**
A: Yes. SCD type is a per-attribute decision. A customer table might use Type 1 for a corrected phone number (history irrelevant) and Type 2 for loyalty tier changes (history matters for revenue analysis).

---

**Q: Which SCD type is most important to understand for data engineering work, and why?**
A: **Type 2** — it's the most common in production systems, the most complex to implement in ETL pipelines, and the most likely to cause bugs if handled incorrectly.

---

## Data Modeling Decisions

**Q: What is the general query pattern against a dimensional model?**
A: Join the fact table to the dimensions you need → filter on dimension attributes → group by dimension attributes → aggregate the fact measures. Every analytical query follows this same shape.

---

**Q: What is denormalization in the context of dimensional modeling?**
A: Intentionally storing redundant data on wide, flat dimension tables (e.g., repeating "Electronics" on every electronics product row) to eliminate joins and simplify queries. The redundancy cost is negligible at dimension table scale.

---

**Q: Why do dimension tables typically include a surrogate key in addition to the natural key?**
A: The surrogate key is a system-generated integer that uniquely identifies a row — it's stable, compact, and required for SCD Type 2 versioning. The natural key (e.g., a customer ID from the source system) can be non-unique across versions and shouldn't be used as a join key in a dimensional model.

---

**Q: What is the difference between a measure and a dimension attribute?**
A: A **measure** is a numeric value that gets aggregated (sum, average, count) — revenue, quantity, duration. A **dimension attribute** is a descriptive value used to filter, group, or label — category, region, name, date.

---

**Q: Why is a date dimension table useful instead of just storing raw dates on the fact table?**
A: A date dimension pre-calculates calendar attributes (day of week, month, quarter, fiscal year, is_holiday) so every query can join to them without recomputing. It makes time-based grouping and filtering simple and consistent across all fact tables.
