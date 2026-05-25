# Slowly Changing Dimensions (SCDs)

## The Problem

Dimension data changes over time. A customer moves to a new city. A product gets recategorized. An employee changes roles. A store switches from "Standard" to "Flagship."

The question is: what do you do when that happens? Do you overwrite the old value? Keep both? Your answer determines how historical reporting works — and whether you can accurately analyze what things looked like at the time an event occurred versus what they look like now.

This is what Slowly Changing Dimensions address. The "slowly" is relative — these aren't values that change every second (that would be a fact, not a dimension). They're attributes that are mostly stable but occasionally update: addresses, job titles, categories, tiers.

There are three standard approaches, referred to as Type 1, Type 2, and Type 3.

---

## Type 1: Overwrite

The simplest approach. When a value changes, you overwrite the old value with the new one. No history is preserved.

### Example

A customer moves from New York to Chicago. Before the change:

| customer_key | customer_id | name | city | state | loyalty_tier |
|--------------|-------------|------|------|-------|--------------|
| 401 | CUST-5001 | Jane Miller | New York | NY | Gold |

After the change:

| customer_key | customer_id | name | city | state | loyalty_tier |
|--------------|-------------|------|------|-------|--------------|
| 401 | CUST-5001 | Jane Miller | Chicago | IL | Gold |

New York is gone. If you run a report asking "what were our sales by customer city last year," Jane's historical sales will now show up under Chicago, even though she was in New York when those purchases happened.

### When to Use Type 1

Use it when history doesn't matter for that attribute. Fixing a typo in a customer's name, correcting a data entry error, updating a product description — cases where the old value was wrong or irrelevant and you don't need to report on it.

### Tradeoff

Simple to implement, no extra rows or columns. But you lose the ability to analyze what things looked like at a point in time.

---

## Type 2: Add a New Row

The most common approach for attributes where history matters. When a value changes, you keep the old row and insert a new one. Each row gets a different surrogate key, and you add columns to track which version is current and when each version was valid.

### Example

Same scenario — Jane moves from New York to Chicago. Before the change:

| customer_key | customer_id | name | city | state | loyalty_tier | effective_date | expiration_date | is_current |
|--------------|-------------|------|------|-------|--------------|----------------|-----------------|------------|
| 401 | CUST-5001 | Jane Miller | New York | NY | Gold | 2021-03-15 | 9999-12-31 | Y |

After the change:

| customer_key | customer_id | name | city | state | loyalty_tier | effective_date | expiration_date | is_current |
|--------------|-------------|------|------|-------|--------------|----------------|-----------------|------------|
| 401 | CUST-5001 | Jane Miller | New York | NY | Gold | 2021-03-15 | 2025-06-01 | N |
| 404 | CUST-5001 | Jane Miller | Chicago | IL | Gold | 2025-06-01 | 9999-12-31 | Y |

Jane now has two rows with two different surrogate keys. The old row is expired (is_current = N) and the new row is active. The natural key (CUST-5001) ties them together as the same person.

Fact rows that were loaded while Jane was in New York still point to surrogate key 401, so historical reports correctly show those sales under New York. New fact rows will point to surrogate key 404 and show up under Chicago.

### When to Use Type 2

Use it when you need to accurately report on what things looked like at the time events occurred. Customer location, employee department, product category — any attribute where historical accuracy matters for analysis.

### Tradeoff

You preserve full history, but the dimension table grows. A customer who moves five times has five rows. Queries that want the current state need to filter on is_current = Y or use the effective/expiration dates. ETL logic is more complex because you need to detect changes, expire old rows, and insert new ones with correct dates.

This is also where surrogate keys become essential. The natural key (CUST-5001) is the same on both rows — it can't serve as a primary key. The surrogate key gives each version a unique identifier.

---

## Type 3: Add a Column

A middle ground. Instead of adding a new row, you add a column to hold the previous value. The dimension table stays the same size, but you can see both the current and prior value.

### Example

Same scenario — Jane moves from New York to Chicago:

| customer_key | customer_id | name | current_city | current_state | previous_city | previous_state | loyalty_tier |
|--------------|-------------|------|--------------|---------------|---------------|----------------|--------------|
| 401 | CUST-5001 | Jane Miller | Chicago | IL | New York | NY | Gold |

One row, no versioning, but you can see where she was before.

### When to Use Type 3

Use it when you only care about the most recent change — "current vs. previous" is enough context. It's rare in practice because it only tracks one level of history. If Jane moves again, the New York value gets pushed out and lost.

### Tradeoff

Simple, no extra rows, easy to query both current and previous values. But it only captures one prior state. If you need full history, Type 2 is the answer.

---

## Choosing Between Types

The choice is per attribute, not per table. A single dimension table might use Type 1 for some columns and Type 2 for others. You might overwrite a corrected phone number (Type 1) while versioning a change in loyalty tier (Type 2).

The decision comes down to one question: does the business need to report on what this attribute looked like in the past? If yes, use Type 2. If no, use Type 1. Type 3 is a niche option for cases where only the immediate prior value matters.

In data engineering work, Type 2 is by far the most important to understand. It's the most common in production systems, the most complex to implement in ETL pipelines, and the one most likely to cause bugs if handled incorrectly.