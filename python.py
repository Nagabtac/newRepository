import psycopg2
from psycopg2 import sql
from faker import Faker
import random

fake = Faker()

# ---------- DB Connection ----------
DB_NAME = "activity8"
DB_USER = "postgres"
DB_PASS = "1234"
DB_HOST = "localhost"
DB_PORT = "5432"

# Connect to default postgres to create database if not exists
conn = psycopg2.connect(dbname="postgres", user=DB_USER, password=DB_PASS, host=DB_HOST, port=DB_PORT)
conn.autocommit = True
cur = conn.cursor()

# Create database if not exists
cur.execute(f"SELECT 1 FROM pg_catalog.pg_database WHERE datname = '{DB_NAME}'")
exists = cur.fetchone()
if not exists:
    cur.execute(sql.SQL("CREATE DATABASE {}").format(sql.Identifier(DB_NAME)))
    print(f"Database '{DB_NAME}' created.")
else:
    print(f"Database '{DB_NAME}' already exists.")

cur.close()
conn.close()

# Connect to the target database
conn = psycopg2.connect(dbname=DB_NAME, user=DB_USER, password=DB_PASS, host=DB_HOST, port=DB_PORT)
cur = conn.cursor()

# ---------- Create Tables ----------
cur.execute("""
CREATE TABLE IF NOT EXISTS customers (
    id SERIAL PRIMARY KEY,
    full_name VARCHAR(100),
    region_code VARCHAR(10)
);
""")

cur.execute("""
CREATE TABLE IF NOT EXISTS products (
    id SERIAL PRIMARY KEY,
    product_name VARCHAR(100),
    category VARCHAR(50),
    unit_price NUMERIC(10,2)
);
""")

cur.execute("""
CREATE TABLE IF NOT EXISTS branches (
    id SERIAL PRIMARY KEY,
    branch_name VARCHAR(100),
    city VARCHAR(50),
    region VARCHAR(10)
);
""")

cur.execute("""
CREATE TABLE IF NOT EXISTS sales_txn (
    id SERIAL PRIMARY KEY,
    txn_date DATE,
    customer_id INT REFERENCES customers(id),
    product_id INT REFERENCES products(id),
    branch_id INT REFERENCES branches(id),
    qty INT,
    unit_price NUMERIC(10,2)
);
""")

conn.commit()
print("Tables created.")

# ---------- Generate Data ----------
NUM_CUSTOMERS = 10000
NUM_PRODUCTS = 100000
NUM_BRANCHES = 5000
NUM_SALES = 50000

# Customers
customers = [(fake.name(), fake.state_abbr()) for _ in range(NUM_CUSTOMERS)]
cur.executemany("INSERT INTO customers (full_name, region_code) VALUES (%s, %s)", customers)

# Products
categories = ['Electronics', 'Clothing', 'Food', 'Furniture', 'Books', 'Toys']
products = [(fake.word().capitalize(), random.choice(categories), round(random.uniform(5,500),2)) for _ in range(NUM_PRODUCTS)]
cur.executemany("INSERT INTO products (product_name, category, unit_price) VALUES (%s, %s, %s)", products)

# Branches
cities = [fake.city() for _ in range(NUM_BRANCHES)]
branches = [(f"Branch {i+1}", cities[i], fake.state_abbr()) for i in range(NUM_BRANCHES)]
cur.executemany("INSERT INTO branches (branch_name, city, region) VALUES (%s, %s, %s)", branches)

conn.commit()

# Get IDs for sales generation
cur.execute("SELECT id FROM customers")
customer_ids = [row[0] for row in cur.fetchall()]

cur.execute("SELECT id, unit_price FROM products")
product_rows = cur.fetchall()  # (id, unit_price)
product_ids = [row[0] for row in product_rows]
product_prices = {row[0]: row[1] for row in product_rows}

cur.execute("SELECT id FROM branches")
branch_ids = [row[0] for row in cur.fetchall()]

# Sales transactions
sales_txn = []
for _ in range(NUM_SALES):
    customer_id = random.choice(customer_ids)
    product_id = random.choice(product_ids)
    branch_id = random.choice(branch_ids)
    qty = random.randint(1, 10)
    unit_price = product_prices[product_id]
    txn_date = fake.date_between(start_date='-1y', end_date='today')
    sales_txn.append((txn_date, customer_id, product_id, branch_id, qty, unit_price))

cur.executemany("""
INSERT INTO sales_txn (txn_date, customer_id, product_id, branch_id, qty, unit_price)
VALUES (%s, %s, %s, %s, %s, %s)
""", sales_txn)

conn.commit()
print("Data inserted successfully.")

cur.close()
conn.close()