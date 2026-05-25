# Exercise: Exploring the RevStore Dataset

## Prerequisites

You should have already imported the RevStore dataset into Neo4j. If you haven't, refer to the import steps document first.

## The Scenario

You're a data analyst at RevStore, an e-commerce platform. Management has concerns about data quality and suspicious activity in the system. Your job is to write Cypher queries to investigate the following five issues.

## 1. Bad Transactions

Some purchase transactions have incorrect prices. The total price on a transaction should equal the product's unit price multiplied by the quantity purchased. Write a query to find all transactions where the price doesn't match what it should be. How many are there? How far off are they?

## 2. Influencer Detection

The marketing team suspects that a small number of users are responsible for a disproportionate share of product reviews. Write a query that counts the number of reviews per user. Who are the top reviewers, and how do their review counts compare to the average user?

## 3. Bad Returns

A return should only exist if the customer previously purchased that product. Write a query to find all returns where the user never purchased the product they're returning. How many suspicious returns are there?

## 4. Heavy Returners

Some users may be abusing the return policy. Write a query to identify users who return products at a significantly higher rate than others. Can you identify the problem users?

## 5. Duplicate Transactions

There may be duplicate purchase records in the system — transactions where everything is identical (same user, product, merchant, quantity, price, and date) but with different transaction IDs. Write a query to find these duplicates. How many are there?