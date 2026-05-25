# Structured vs Unstructured Data

## The Structured World You Already Know

By this point in your training, you've spent a lot of time in the structured data world. Rows and columns. Schemas defined up front. Data types enforced. You know that a `customer` table has an `id`, a `name`, a `created_at`, and that every row follows the same shape. This is the world of relational databases, dimensional models, and SQL queries.

Structured data has some powerful properties:

- **Schema-on-write** — the structure is defined before data enters the system, so you always know what you're working with
- **Queryable by value** — you can filter, join, aggregate, and sort on any column
- **Well understood** — decades of tooling, optimization, and best practices

This is the foundation of data engineering, and it's not going away. But it only covers part of the picture.

## The Unstructured Data Problem

**Unstructured data** is data that doesn't fit neatly into rows and columns. It has no predefined schema. Examples include:

- **Text** — emails, support tickets, product reviews, legal contracts, Slack messages, documentation
- **Images** — product photos, medical scans, satellite imagery
- **Audio** — call center recordings, podcasts, voice memos
- **Video** — security footage, training videos, user-generated content
- **Code** — source files, configuration, logs (partly structured, but the meaning is unstructured)

Here's the critical thing to understand: **the vast majority of data in most organizations is unstructured.** Industry estimates put it at 80-90%. Think about your own company — for every neatly organized database table, there are thousands of documents, emails, images, and recordings sitting in file shares, blob storage, and SaaS platforms.

Traditionally, this data has been difficult to work with at scale. You could store it (that's just file storage), but you couldn't meaningfully **search** it or **query** it the way you query structured data.

## Semi-Structured: The Middle Ground

It's worth noting the middle ground. **Semi-structured data** — JSON, XML, log files — has some organizational structure but doesn't conform to a rigid schema. You've probably worked with this in the context of APIs and data lakes. It's queryable to a degree, but it's not the same challenge as truly unstructured data like free-form text or images.

## Why This Matters for Data Engineers

The reason we're talking about this distinction is that **vector databases exist specifically to make unstructured data queryable.** They do this by converting unstructured data into vectors (numerical representations) that capture the **meaning** or **content** of the data, and then enabling similarity-based search over those vectors.

This is a fundamental shift in what's possible:

- **Before:** You could store a million product reviews in S3, but searching them meant either full-text keyword search (brittle) or building a complex NLP pipeline
- **After:** You generate embeddings for each review, store them in a vector database, and instantly search by meaning — "customers who complained about battery life" returns relevant reviews regardless of the exact words used

As a data engineer, your job increasingly involves building pipelines that bridge the structured and unstructured worlds. You might extract text from PDFs, generate embeddings, load them into a vector database, and expose that through an API — all while keeping the structured metadata (dates, authors, categories) available for filtering. Understanding both sides of this divide is essential to designing those systems well.
