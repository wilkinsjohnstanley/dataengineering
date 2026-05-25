# Exercise 2: Build a Pipeline

## Scenario

Ridgeline Supply's regional managers each want a breakdown of Q3 2024 (July–September) sales in their region by product category. The raw sales data doesn't include region or category names — you'll need to bring those in from the lookup tables.

Your job: build a pipeline that produces the report they're asking for, starting from the raw files.

---

## Part 1: Load the Data

- Load `sales_data.csv` as an RDD. Handle the header.
- Load the products lookup. The file is CSV, but convert it and read it back as JSON before using it. Use the DataFrame reader.
- Load the stores lookup. Same idea — convert it and read it back as Parquet.
- Verify each dataset loaded correctly. Check row counts and look at sample data.

## Part 2: Prepare the Lookups

- You're going to use the products and stores data inside transformations on the sales RDD. Think about the most efficient way to make small datasets available to every executor.
- Set up both lookup tables so they can be accessed by `product_id` and `store_id` respectively.

## Part 3: Clean the Data

- Set up a way to track how many rows are dropped, broken down by the reason they were dropped. You should be counting from inside your transformations, not on the driver.
- Write a processing function that parses each row, checks for all the data quality issues you found in Exercise 1, and drops bad rows. Good rows should pass through.
- Run the pipeline and print a summary of how many rows were dropped for each reason. Verify that clean rows plus dropped rows equals your starting total.

## Part 4: Filter and Enrich

- Filter the clean data to only Q3 2024 transactions. The date field is a string — you'll need to work with it.
- Enrich each transaction with the store name, region, product name, and category from your lookup tables.
- Verify the enrichment worked. Spot check a few rows.

## Part 5: Build the Report

- Aggregate total revenue by region and product category. Each regional manager should be able to see how much revenue each category generated in their region during Q3.
- Sort the results in a way that's useful — think about what a regional manager would want to see first.
- Find the top-selling product in each region for Q3. This is by total revenue, not transaction count.

## Part 6: Save the Output

- Save the regional report as Parquet.
- Save the rejected rows as a separate file. Include the original row data and a reason code indicating why it was rejected.
- Verify your output files exist and contain what you expect.

---

## What You Just Did

You built an ETL pipeline from scratch — extract, transform, load. This is the core workflow of data engineering:

- You extracted data from multiple sources in different formats.
- You transformed it — cleaned bad records, filtered to a date range, enriched with lookup data, and aggregated into a report.
- You loaded the results into a structured output format ready for consumption.
- You tracked data quality throughout the process, accounting for every row.

The tools will get more sophisticated — DataFrames, Spark SQL, streaming — but the shape of the work stays the same.