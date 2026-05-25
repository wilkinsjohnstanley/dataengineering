import csv
import random
from datetime import datetime
from faker import Faker

fake = Faker()


# --- Config ---
NUM_MERCHANTS = 10
NUM_PRODUCTS = 20
NUM_USERS = 100
NUM_PURCHASES = 3000
NUM_RETURNS = 500
NUM_REVIEWS = 1000
NUM_FRAUDULENT_RETURNS = 20
INFLUENCER_RATE = 0.4
DUPLICATE_TRANSACTIONS = 0.02
BAD_PRICE_RATE = 0.05

CATEGORIES = ["Electronics", "Clothing", "Home & Kitchen", "Books", "Sports", "Toys", "Beauty", "Food"]
RETURN_REASONS = ["Defective", "Wrong item", "Changed mind", "Too small", "Too large", "Not as described", "Arrived late"]

PRODUCT_NAMES = [
    "Wireless Headphones", "USB-C Cable", "Cotton T-Shirt", "Running Shoes", "Yoga Mat",
    "Coffee Maker", "Desk Lamp", "Backpack", "Water Bottle", "Bluetooth Speaker",
    "Novel Collection", "Cookbook", "Face Cream", "Sunglasses", "Phone Case",
    "Notebook Set", "Candle Pack", "Puzzle Game", "Protein Bars", "Travel Mug",
]

# --- Generate merchants ---
merchants = []
for i in range(NUM_MERCHANTS):
    merchants.append({
        "id": f"M{i+1:03d}",
        "name": fake.company(),
    })

# --- Generate products ---
products = []
for i in range(NUM_PRODUCTS):
    products.append({
        "id": f"P{i+1:03d}",
        "name": PRODUCT_NAMES[i],
        "category": random.choice(CATEGORIES),
        "price": round(random.uniform(5.0, 200.0), 2),
    })

# --- Generate users ---
users = []
for i in range(NUM_USERS):
    users.append({
        "id": f"U{i+1:03d}",
        "name": fake.name(),
        "email": fake.email(),
        "signup_date": fake.date_between(start_date="-2y", end_date="today").isoformat(),
    })

# --- Generate transactions (purchases and returns) ---
transactions = []
next_txn_id = 1

# Purchases
for _ in range(NUM_PURCHASES):
    product = random.choice(products)
    quantity = random.randint(1, 5)
    price = round(product["price"] * quantity, 2)
    if random.random() < BAD_PRICE_RATE:
        price = round(price * random.uniform(2.0, 3.0), 2)
    purchase = {
        "txn_id": f"T{next_txn_id:05d}",
        "type": "purchase",
        "user_id": random.choice(users)["id"],
        "product_id": product["id"],
        "merchant_id": random.choice(merchants)["id"],
        "quantity": quantity,
        "price": price,
        "reason": "",
        "date": fake.date_between(start_date="-1y", end_date="today").isoformat(),
    }
    next_txn_id += 1
    transactions.append(purchase)
    if random.random() < DUPLICATE_TRANSACTIONS:
        dup = purchase.copy()
        dup["txn_id"] = f"T{next_txn_id:05d}"
        next_txn_id += 1
        transactions.append(dup)

# Returns (based on random purchases)
purchases = [t for t in transactions if t["type"] == "purchase"]
returned_purchases = random.sample(purchases, min(NUM_RETURNS, len(purchases)))
for purchase in returned_purchases:
    product = next(p for p in products if p["id"] == purchase["product_id"])
    transactions.append({
        "txn_id": f"T{next_txn_id:05d}",
        "type": "return",
        "user_id": purchase["user_id"],
        "product_id": purchase["product_id"],
        "merchant_id": purchase["merchant_id"],
        "quantity": purchase["quantity"],
        "price": round(product["price"] * purchase["quantity"], 2),
        "reason": random.choice(RETURN_REASONS),
        "date": fake.date_between(
            start_date=datetime.fromisoformat(purchase["date"]),
            end_date="today"
        ).isoformat(),
    })
    next_txn_id += 1

# Fraudulent returns (no matching purchase)
purchased_pairs = {(t["user_id"], t["product_id"]) for t in transactions if t["type"] == "purchase"}
all_pairs = [(u["id"], p["id"]) for u in users for p in products]
unpurchased_pairs = [pair for pair in all_pairs if pair not in purchased_pairs]
fraudulent_pairs = random.sample(unpurchased_pairs, min(NUM_FRAUDULENT_RETURNS, len(unpurchased_pairs)))

for user_id, product_id in fraudulent_pairs:
    product = next(p for p in products if p["id"] == product_id)
    quantity = random.randint(1, 3)
    transactions.append({
        "txn_id": f"T{next_txn_id:05d}",
        "type": "return",
        "user_id": user_id,
        "product_id": product_id,
        "merchant_id": random.choice(merchants)["id"],
        "quantity": quantity,
        "price": round(product["price"] * quantity, 2),
        "reason": random.choice(RETURN_REASONS),
        "date": fake.date_between(start_date="-1y", end_date="today").isoformat(),
    })
    next_txn_id += 1

# Heavy returners — a few users with disproportionate purchase/return activity
heavy_returners = random.sample(users, 3)
EXTRA_TRANSACTIONS_PER_RETURNER = 50

for user in heavy_returners:
    for _ in range(EXTRA_TRANSACTIONS_PER_RETURNER):
        product = random.choice(products)
        quantity = random.randint(1, 5)
        merchant = random.choice(merchants)
        purchase_date = fake.date_between(start_date="-1y", end_date="today")

        purchase = {
            "txn_id": f"T{next_txn_id:05d}",
            "type": "purchase",
            "user_id": user["id"],
            "product_id": product["id"],
            "merchant_id": merchant["id"],
            "quantity": quantity,
            "price": round(product["price"] * quantity, 2),
            "reason": "",
            "date": purchase_date.isoformat(),
        }
        next_txn_id += 1
        transactions.append(purchase)

        # Return most of them
        if random.random() < 0.8:
            transactions.append({
                "txn_id": f"T{next_txn_id:05d}",
                "type": "return",
                "user_id": user["id"],
                "product_id": product["id"],
                "merchant_id": merchant["id"],
                "quantity": quantity,
                "price": round(product["price"] * quantity, 2),
                "reason": random.choice(RETURN_REASONS),
                "date": fake.date_between(
                    start_date=purchase_date,
                    end_date="today"
                ).isoformat(),
            })
            next_txn_id += 1

random.shuffle(transactions)

# --- Generate reviews ---
power_reviewers = random.sample(users, 5)
reviews = []
for _ in range(NUM_REVIEWS):
    if random.random() < INFLUENCER_RATE:
        user = random.choice(power_reviewers)
    else:
        user = random.choice(users)
    reviews.append({
        "user_id": user["id"],
        "product_id": random.choice(products)["id"],
        "rating": random.randint(1, 5),
        "review_text": fake.sentence(nb_words=random.randint(5, 20)),
        "date": fake.date_between(start_date="-1y", end_date="today").isoformat(),
    })

# --- Write CSVs ---
def write_csv(filename, rows, fieldnames):
    with open(filename, "w", newline="") as f:
        writer = csv.DictWriter(f, fieldnames=fieldnames)
        writer.writeheader()
        writer.writerows(rows)

write_csv("merchants.csv", merchants, ["id", "name"])
write_csv("products.csv", products, ["id", "name", "category", "price"])
write_csv("users.csv", users, ["id", "name", "email", "signup_date"])
write_csv("transactions.csv", transactions, ["txn_id", "type", "user_id", "product_id", "merchant_id", "quantity", "price", "reason", "date"])
write_csv("reviews.csv", reviews, ["user_id", "product_id", "rating", "review_text", "date"])

print(f"Generated:")
print(f"  {len(merchants)} merchants")
print(f"  {len(products)} products")
print(f"  {len(users)} users")
print(f"  {len(transactions)} transactions ({NUM_PURCHASES} purchases, {NUM_RETURNS} returns)")
print(f"  {len(reviews)} reviews")