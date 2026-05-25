# PyMongo

## What is PyMongo?

**PyMongo** is the official Python driver for MongoDB. It lets us connect to a MongoDB server, run queries, insert and update documents, and manage databases — all from Python code. If you've been working with MongoDB through the `mongosh` shell, PyMongo will feel familiar. The query syntax maps almost directly from the shell's JavaScript notation to Python dictionaries.

---

## Installation

Install PyMongo with pip:

```bash
pip install pymongo
```

For MongoDB Atlas connections that use the `mongodb+srv://` connection string format, also install the DNS dependencies:

```bash
pip install "pymongo[srv]"
```

---

## Connecting to MongoDB

```python
from pymongo import MongoClient

# Connect to a local MongoDB instance (default host and port)
client = MongoClient("mongodb://localhost:27017/")

# Or connect to MongoDB Atlas
client = MongoClient("mongodb+srv://username:password@cluster.mongodb.net/")
```

The `MongoClient` object represents the connection to the MongoDB server. From it, we access databases, and from databases, we access collections.

```python
# Access a database
db = client["ecommerce"]

# Access a collection
users = db["users"]
```

Bracket notation and attribute-style access both work — `client["ecommerce"]` and `client.ecommerce` are equivalent. Bracket notation is preferred because it handles database and collection names that contain special characters or conflict with Python attributes.

---

## Inserting Documents

Documents in PyMongo are represented as Python dictionaries:

```python
# Insert one document
result = users.insert_one({
    "name": "Alice Chen",
    "email": "alice@example.com",
    "age": 34,
    "department": "Engineering",
    "skills": ["Python", "MongoDB", "Spark"]
})

print(result.inserted_id)  # The generated ObjectId
```

```python
# Insert multiple documents
result = users.insert_many([
    {"name": "Bob Rivera", "email": "bob@example.com", "age": 28},
    {"name": "Carol Davis", "email": "carol@example.com", "age": 41},
    {"name": "Dan Park", "email": "dan@example.com", "age": 35}
])

print(result.inserted_ids)  # List of ObjectIds
```

---

## Querying Documents

PyMongo queries use the same operators as the shell, with Python dictionaries in place of JavaScript objects:

```python
# Find one document
user = users.find_one({"name": "Alice Chen"})
print(user)

# Find all documents (returns a cursor)
all_users = users.find()
for user in all_users:
    print(user["name"])

# Find with a filter
engineers = users.find({"department": "Engineering"})

# Query operators use the same $ syntax
experienced = users.find({"age": {"$gte": 30}})

# Projection — select specific fields
names_only = users.find({}, {"name": 1, "email": 1, "_id": 0})
```

### Cursors

`find()` returns a **Cursor** object, not a list. Cursors are lazy — they fetch documents from the server in batches as you iterate. To get all results as a list:

```python
user_list = list(users.find({"department": "Engineering"}))
```

Be cautious with `list()` on large result sets — it loads everything into memory.

### Sorting, Limiting, and Skipping

```python
# Sort by age descending
users.find().sort("age", -1)

# Sort by multiple fields (list of tuples)
users.find().sort([("department", 1), ("age", -1)])

# Limit results
users.find().limit(5)

# Skip results
users.find().skip(10).limit(5)

# Chain them together
users.find({"department": "Engineering"}).sort("age", 1).limit(3)
```

Note the syntax difference from the shell: `sort()` takes a field name and direction as arguments (or a list of tuples), not a dictionary.

### Counting

```python
# Count documents matching a filter
count = users.count_documents({"department": "Engineering"})
print(count)
```

---

## Updating Documents

```python
# Update one document
users.update_one(
    {"name": "Alice Chen"},
    {"$set": {"department": "Data Engineering"}}
)

# Update many documents
users.update_many(
    {"department": "Marketing"},
    {"$set": {"department": "Growth"}}
)

# Increment a value
users.update_one(
    {"name": "Alice Chen"},
    {"$inc": {"age": 1}}
)

# Upsert — insert if not found
users.update_one(
    {"email": "new@example.com"},
    {"$set": {"name": "New User", "department": "Engineering"}},
    upsert=True
)
```

The result object has `matched_count` and `modified_count` attributes:

```python
result = users.update_many({"age": {"$lt": 30}}, {"$set": {"level": "junior"}})
print(f"Matched: {result.matched_count}, Modified: {result.modified_count}")
```

---

## Deleting Documents

```python
# Delete one document
users.delete_one({"name": "Dan Park"})

# Delete many documents
result = users.delete_many({"status": "inactive"})
print(f"Deleted: {result.deleted_count}")
```

---

## Working with ObjectId

MongoDB's `_id` values are `ObjectId` instances. To query by `_id` in Python, import and use the `ObjectId` class:

```python
from bson.objectid import ObjectId

user = users.find_one({"_id": ObjectId("64a7f2e3b1c2d3e4f5a6b7c8")})
```

A common mistake is passing `_id` as a plain string — this won't match because the string `"64a7f2..."` is not equal to `ObjectId("64a7f2...")`.

---

## Indexes

```python
# Create a single-field index
users.create_index("email")

# Create a unique index
users.create_index("email", unique=True)

# Create a compound index
users.create_index([("department", 1), ("age", -1)])

# List indexes
for index in users.list_indexes():
    print(index)

# Drop an index
users.drop_index("email_1")
```

---

## Aggregation Pipelines

PyMongo supports MongoDB's **aggregation framework** for complex data processing:

```python
pipeline = [
    {"$match": {"department": "Engineering"}},
    {"$group": {"_id": "$department", "avg_age": {"$avg": "$age"}, "count": {"$sum": 1}}},
    {"$sort": {"avg_age": -1}}
]

results = users.aggregate(pipeline)
for doc in results:
    print(doc)
```

Each stage in the pipeline transforms the data and passes it to the next stage — similar to piping commands in a Unix shell.

---

## Error Handling

PyMongo raises exceptions from the `pymongo.errors` module:

```python
from pymongo.errors import DuplicateKeyError, ConnectionFailure

try:
    users.insert_one({"_id": "duplicate", "name": "Test"})
    users.insert_one({"_id": "duplicate", "name": "Test Again"})
except DuplicateKeyError:
    print("Document with that _id already exists")

try:
    client = MongoClient("mongodb://localhost:27017/", serverSelectionTimeoutMS=3000)
    client.admin.command("ping")
except ConnectionFailure:
    print("Could not connect to MongoDB")
```

---

## Putting It Together

A complete example that connects, inserts data, queries it, and cleans up:

```python
from pymongo import MongoClient

client = MongoClient("mongodb://localhost:27017/")
db = client["training_db"]
products = db["products"]

# Insert sample data
products.insert_many([
    {"name": "Widget", "category": "hardware", "price": 9.99, "stock": 150},
    {"name": "Gadget", "category": "electronics", "price": 24.99, "stock": 75},
    {"name": "Doohickey", "category": "hardware", "price": 3.49, "stock": 300},
    {"name": "Thingamajig", "category": "electronics", "price": 49.99, "stock": 20}
])

# Find electronics under $30
affordable_electronics = products.find({
    "category": "electronics",
    "price": {"$lt": 30}
})

for product in affordable_electronics:
    print(f"{product['name']}: ${product['price']}")

# Update stock
products.update_one({"name": "Widget"}, {"$inc": {"stock": -10}})

# Aggregation: average price by category
pipeline = [
    {"$group": {"_id": "$category", "avg_price": {"$avg": "$price"}}}
]

for result in products.aggregate(pipeline):
    print(f"{result['_id']}: ${result['avg_price']:.2f}")

# Clean up
products.drop()
client.close()
```

---

## Shell to PyMongo Translation

The mapping from `mongosh` to PyMongo is consistent:

| mongosh                          | PyMongo                                        |
|----------------------------------|------------------------------------------------|
| `db.users.find({...})`           | `users.find({...})`                            |
| `db.users.insertOne({...})`      | `users.insert_one({...})`                      |
| `db.users.updateOne({...}, {...})` | `users.update_one({...}, {...})`              |
| `db.users.deleteMany({...})`     | `users.delete_many({...})`                     |
| `.sort({ age: -1 })`            | `.sort("age", -1)`                             |
| `.limit(5)`                      | `.limit(5)`                                    |

The main pattern: camelCase in the shell becomes snake_case in Python, and JavaScript objects become Python dictionaries.
