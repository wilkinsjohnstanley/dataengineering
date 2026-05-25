# Exercise 1: Exploring the Data

## Setup

Load `sales_data.csv` into an RDD using `sc.textFile`. Remember that the first row is a header — you'll need to handle that before you start working with the data.

All of these exercises use the Ridgeline Supply sales dataset. You have the notes and demo as reference, but try to work through the problems before looking back.

---

## Part 1: Get Your Bearings

Before you can answer questions about the data, you need to understand what you're working with.

- Parse the data into fields. How many rows have the expected number of fields?
- How many rows don't have the expected number of fields? Look at a few of them — what's wrong with them?

## Part 2: Investigate Data Quality

The data has several types of problems baked in. Find them.

- Some rows are missing a `product_id` (the field is empty). How many?
- Some rows are missing a `store_id`. How many?
- Some rows have a `quantity` that's zero or negative. How many?
- Are there any `product_id` values in the sales data that don't exist in `products.csv`? You'll need to load the products file and compare.
- How many orphan references are there?
- What `product_id` are they using?
- Are there duplicate `transaction_id` values?

## Part 3: Answer Questions About the Clean Data

Filter out all the bad rows first — malformed, missing fields, invalid quantities, orphan product IDs. Work with only the clean data for these questions.

- How many clean transactions remain?
- Which `store_id` has the most transactions?
- What is the total revenue across all clean transactions? Use `reduce` — don't collect and sum in Python.
- What is the single largest transaction by total?
- What product and store was that transaction for?
- Which `product_id` appears most frequently in the data?
- Break down transaction count by month. You'll need to extract the month from the date field.

## Part 4: Aggregate

- Calculate total revenue per `store_id`. Sort the results from highest to lowest.
- Calculate total revenue per `product_id`.
- What are the top 5 products by revenue?
- Calculate the average transaction total per store. Hint: you'll need both the sum and the count per store to compute the average.
- How many distinct products were sold at each store?

---

## What You Just Did

If you worked through all of that, you've done real data engineering work:

- You loaded raw data and immediately discovered it wasn't clean. That's normal — production data is always messy.
- You identified several categories of data quality problems and quantified each one. Knowing what's wrong and how much of it is wrong is the first step in any pipeline.
- You filtered bad data out and worked with what remained. Every pipeline has to make decisions about what to keep and what to discard.
- You used `reduce` and `reduceByKey` to compute results on the cluster instead of pulling everything to your machine. That pattern scales — the same code works on 1,500 rows or 1.5 billion.
- You aggregated and sorted to answer business questions. That's the end goal of most data work — turning raw records into something someone can make decisions with.