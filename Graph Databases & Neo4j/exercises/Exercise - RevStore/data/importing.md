# RevStore Dataset Import Steps

## 1. Create Indexes

```cypher
CREATE INDEX FOR (u:User) ON (u.id);
CREATE INDEX FOR (p:Product) ON (p.id);
CREATE INDEX FOR (m:Merchant) ON (m.id);
```

## 2. Load Nodes

### Merchants
```cypher
LOAD CSV WITH HEADERS FROM 'file:///merchants.csv' AS row
CREATE (:Merchant {id: row.id, name: row.name})
```

### Products
```cypher
LOAD CSV WITH HEADERS FROM 'file:///products.csv' AS row
CREATE (:Product {id: row.id, name: row.name, category: row.category, price: toFloat(row.price)})
```

### Users
```cypher
LOAD CSV WITH HEADERS FROM 'file:///users.csv' AS row
CREATE (:User {id: row.id, name: row.name, email: row.email, signup_date: date(row.signup_date)})
```

## 3. Load Relationships

### Purchases
```cypher
LOAD CSV WITH HEADERS FROM 'file:///transactions.csv' AS row
WITH row WHERE row.type = 'purchase'
CALL (row) {
  MATCH (u:User {id: row.user_id})
  MATCH (p:Product {id: row.product_id})
  CREATE (u)-[:PURCHASED {
    txn_id: row.txn_id,
    merchant_id: row.merchant_id,
    quantity: toInteger(row.quantity),
    price: toFloat(row.price),
    date: date(row.date)
  }]->(p)
} IN TRANSACTIONS OF 5000 ROWS
```

### Returns
```cypher
LOAD CSV WITH HEADERS FROM 'file:///transactions.csv' AS row
WITH row WHERE row.type = 'return'
CALL (row) {
  MATCH (u:User {id: row.user_id})
  MATCH (p:Product {id: row.product_id})
  CREATE (u)-[:RETURNED {
    txn_id: row.txn_id,
    merchant_id: row.merchant_id,
    quantity: toInteger(row.quantity),
    price: toFloat(row.price),
    reason: row.reason,
    date: date(row.date)
  }]->(p)
} IN TRANSACTIONS OF 5000 ROWS
```

### Reviews
```cypher
LOAD CSV WITH HEADERS FROM 'file:///reviews.csv' AS row
CALL (row) {
  MATCH (u:User {id: row.user_id})
  MATCH (p:Product {id: row.product_id})
  CREATE (u)-[:REVIEWED {
    rating: toInteger(row.rating),
    review_text: row.review_text,
    date: date(row.date)
  }]->(p)
} IN TRANSACTIONS OF 5000 ROWS
```

## 4. Verify

```cypher
MATCH (u:User) RETURN 'Users' AS label, count(u) AS count
UNION ALL
MATCH (p:Product) RETURN 'Products' AS label, count(p) AS count
UNION ALL
MATCH (m:Merchant) RETURN 'Merchants' AS label, count(m) AS count
```

```cypher
MATCH ()-[r]->()
RETURN type(r) AS relationship, count(r) AS count
```