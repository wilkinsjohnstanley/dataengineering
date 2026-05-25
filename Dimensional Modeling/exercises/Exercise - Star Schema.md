# Exercise: Building a Star Schema from Raw Data

## Overview

You've been given a flat, denormalized table called `raw_sales` containing sales transaction data from a retail store chain. Every column — customer info, product info, store info, employee info, dates, and transaction amounts — is crammed into a single table.

Your task is to design and build a proper star schema from this data.

## Step 1: Explore the Data

Start by looking at what's in the table. Run some queries to understand the shape of the data. How many rows are there? How many distinct customers, products, stores, employees? What columns are available?

Pay attention to what's repeated. How many times does the same customer name and email appear? How many times is the same store address repeated? This redundancy is what dimensional modeling is designed to eliminate.

## Step 2: Identify the Grain

Before you create any tables, you need to answer one question: what does one row in this data represent?

Look at the `transaction_id` and `line_item_number` columns. Are they unique on their own, or only in combination? What does that tell you about the grain?

This decision will define your fact table. Get it right before moving on.

## Step 3: Separate Facts from Dimensions

Look at every column in the raw table and decide where it belongs.

Which columns are numeric measures — things you'd sum, average, or count in a report? Those belong on the fact table.

Which columns describe an entity — a person, a product, a place, a point in time? Those belong on dimension tables.

Which columns are identifiers that link facts to dimensions? Those become your foreign keys.

Group the descriptive columns by the entity they describe. You should see natural clusters forming — columns that always appear together and describe the same thing.

## Step 4: Design Your Dimension Tables

For each dimension you identified, design the table. Decide what columns belong on it.

Each dimension needs a surrogate key — a system-generated integer that serves as the primary key. The original business identifier from the source data (like a customer ID or store ID) should still be on the table, but it's not the primary key.

Think about the date dimension. The raw data has a `transaction_date` column, but a date dimension is more than just a date — what additional attributes would be useful for reporting?

## Step 5: Design Your Fact Table

Your fact table should contain surrogate foreign keys pointing to each dimension, plus the numeric measures.

Look back at your grain declaration from Step 2. Does each row in your planned fact table match that grain? Are the measures appropriate for that grain — can they be meaningfully summed and aggregated?

## Step 6: Build It

Create your dimension tables and fact table in SQL. Load the data from `raw_sales` using INSERT...SELECT statements that pull the right columns into the right tables.

Load the dimensions first, then the fact table — the fact table needs the surrogate keys from the dimensions to populate its foreign key columns.

## Step 7: Validate

Run the same analytical question against both the raw table and your star schema to make sure the numbers match. Some good test queries:

- Total revenue by product department
- Total revenue by store region
- Number of transactions by customer
- Total quantity sold by product

If the numbers don't match, something went wrong in the modeling or the load. Investigate before moving on.

## Step 8: Query Your Model

Now that you've validated, answer these business questions using your star schema:

- Which product department generated the most revenue?
- Which store had the highest total sales?
- Which customer spent the most overall?
- What was the average discount amount by store region?
- Which employee processed the most line items?
- What day of the week had the highest sales volume?

Notice how each query follows the same pattern: join the fact table to the dimensions you need, filter or group by dimension attributes, and aggregate the measures.

## For Discussion: From Star to Snowflake

Look at your dimension tables. Some of them have natural hierarchies embedded in their columns — attributes that describe not just the entity itself, but a chain of broader groupings it belongs to.

Which dimensions have these hierarchies? What columns form the hierarchy, and in what order?

Consider what it would look like to normalize one of those dimensions — pull the hierarchy levels out into their own tables, each linked by foreign keys. How many tables would you end up with? How would it change the queries you wrote in Step 8?

Think about the tradeoffs. What do you gain by normalizing? What do you lose? When might the normalization be worth it, and when would you rather keep the dimension flat?

## For Discussion: Handling Changes Over Time

Dimension data doesn't stay the same forever. Consider these scenarios:

- Jane Miller moves from New York to Chicago.
- The company reorganizes and moves the "Audio" subcategory from the "Electronics" department to a new "Media" department.
- Tom Chen's loyalty tier is upgraded from Silver to Gold.
- You discover that Sara Lopez's email address was entered incorrectly and needs to be corrected.

For each scenario, think about:

What happens if you simply overwrite the old value with the new one? Run a query showing total revenue by customer city before and after changing Jane's city. What happens to New York's numbers? What happens to Chicago's? Is that the result you'd want?

What if instead of overwriting, you kept both versions — the old value and the new one — as separate rows? What columns would you need to add to the dimension table to track which version is current and when each was valid? How would your fact table's foreign keys work with multiple rows for the same person?

Are all four of those scenarios the same kind of change? Or would you handle some differently than others? What's the difference between correcting an error and recording a legitimate change in the real world?