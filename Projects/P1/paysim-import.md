# Importing the PaySim Dataset

## Overview

This is the PaySim dataset, it simulates one month of mobile money transactions. The set is divided into 744 time steps (one per hour). Each row is a transaction between two accounts.

We're going to load this data into a Neo4j Graph Database so that we can look for fraud in the data.

## The Data
Each of the ~6 million rows in the CSV is a single transaction between two accounts. These will be the edges in our graph, with the accounts themselves being the nodes. There isn't a set of data specifically for the accounts, we will use the source and destination identifiers to create the `Account` nodes. Here are the columns in the CSV:


| Column | Description |
|--------|-------------|
| `step` | Hour of the simulation (1–744) |
| `type` | PAYMENT, TRANSFER, CASH_OUT, CASH_IN, or DEBIT |
| `amount` | Transaction amount |
| `nameOrig` | Sender account ID |
| `nameDest` | Receiver account ID |
| `oldbalanceOrg` / `newbalanceOrig` | Sender balance before/after |
| `oldbalanceDest` / `newbalanceDest` | Receiver balance before/after |

## Getting the Data

A Python script is provided to handle downloading and preparing the dataset: `download_and_clean_data.py`.

**What it does:**

1. Downloads the PaySim dataset from Kaggle using the `kagglehub` library.
2. Drops the `isFraud` and `isFlaggedFraud` columns, leaving only the raw transaction data.
3. Writes the cleaned CSV as `paysim_clean.csv` in your current working directory.
4. Removes the cached download from disk to free up space.


**Run the script:**

```bash
pip install kagglehub pandas
python download_and_clean_data.py
```

Once complete, you should see `paysim_clean.csv` in this directory. Move or copy it to where your import method expects it (see each method below for the specific location).

## Import Methods

There are two ways to get this data into Neo4j: using the **Import tool** (a visual wizard built into Neo4j Desktop) or writing **Cypher queries** manually using `LOAD CSV`.

### Method 1: The Import Tool
Before doing this, create an index. This will make the process take far less time. We need to index the IDs that get used for the transactions, each transaction added needs to look up the account nodes it connects by ID.

```cypher
CREATE INDEX FOR (a:Account) ON (a.id);
```


1. Open **Import** under **Tools** in the Neo4j Desktop sidebar.
2. Drag in your CSV file.
3. Click the **Add Node** button to create the first Account node.
4. In the **details panel** on the right, give it the label `Account`, select your CSV file, and map its ID to the sender column.
5. Add a second Account node the same way, mapping its ID to the receiver column.
6. Hover over the first node until you see the **green plus icon**. Drag it to the second node to create a relationship. Type `TRANSACTION` as the relationship type.
7. In the details panel for the relationship, select the CSV file and map the remaining columns as properties.
8. Verify you see green checkmarks on both nodes and the relationship.
9. Run the import. This may take upwards of 15 minutes for the full dataset.



### Method 2: LOAD CSV (Cypher)

**Locate the import folder:**

Each database instance has its own import folder. In Neo4j Desktop, find your instance and look for the directory path on the instance card. Open that path — it will take you into the database directory. Find the `import` folder inside it and drop your CSV file in there. Make note of the filename.

**Create an index first:**

For the LOAD CSV method, MERGE has to check if an Account node already exists before creating one — it does this on every single row. Without the index, that's a full scan of all existing Account nodes for each of the ~6 million rows. With the index, it's a near-instant lookup.
```cypher
CREATE INDEX FOR (a:Account) ON (a.id);
```

**Load the data:**
 
`LOAD CSV` reads the file row by row using the first line as column headers. For each row, `MERGE` finds or creates Account nodes for the sender and receiver (avoiding duplicates), then `CREATE` adds a new TRANSACTION relationship between them with all the transaction properties. Values are converted from strings to the appropriate types with `toFloat()` and `toInteger()`. The whole thing is batched into chunks of 5000 rows to keep memory usage manageable.

This can take upwards of 15 minutes to complete. 

```cypher
LOAD CSV WITH HEADERS FROM 'file:///paysim_clean.csv' AS row
CALL {
  WITH row
  MERGE (a:Account {id: row.nameOrig})
  MERGE (b:Account {id: row.nameDest})
  CREATE (a)-[:TRANSACTION {
    type: row.type,
    amount: toFloat(row.amount),
    step: toInteger(row.step),
    oldbalanceOrg: toFloat(row.oldbalanceOrg),
    newbalanceOrig: toFloat(row.newbalanceOrig),
    oldbalanceDest: toFloat(row.oldbalanceDest),
    newbalanceDest: toFloat(row.newbalanceDest)
  }]->(b)
} IN TRANSACTIONS OF 5000 ROWS
```

## What You Should Have Now
 
Either method produces the same result: a graph database with `Account` nodes connected by `TRANSACTION` relationships. You can verify with these queries in the Query tool:
 
```cypher
MATCH (a:Account) RETURN count(a);
```
 
```cypher
MATCH ()-[t:TRANSACTION]->() RETURN t.type, count(t) ORDER BY count(t) DESC;
```
 
With the data loaded, we're ready to start writing queries to look for fraud patterns in the graph.