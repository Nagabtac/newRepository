# Activity 8 Answer Template

## Part 1: Star Schema Design

### 1. Fact Table Grain

<Write your grain statement here
1. Fact Table Grain

The grain of the fact table is one row per sales transaction — that is, one row for each combination of customer, product, branch, and transaction date. This allows detailed tracking of every individual sale.>

### 2. Fact Measures

<List measures here
qty – quantity of product sold in the transaction

unit_price – price per unit at the time of the sale

total_amount – total revenue for the transaction (calculated as qty * unit_price)>

### 3. Dimension Tables and Attributes

- `dim_date`: <attributes>
- `dim_customer`: <attributes>
- `dim_product`: <attributes>
- `dim_branch`: <attributes>
<
dim_date:
date_key (surrogate key)
date_id (source business key / original date)
full_date
day
month
quarter
year
weekday_name
is_weekend

dim_customer:
customer_key (surrogate key)
customer_id (source business key)
full_name
region_code
email
phone_number
customer_since
gender
birth_year

dim_product:
product_key (surrogate key)
product_id (source business key)
product_name
category
unit_price
brand
supplier

dim_branch:
branch_key (surrogate key)
branch_id (source business key)
branch_name
city
region
manager>

### 4. Relationship Summary

<Describe FK links from fact to dimensions
fact_sales.date_key → dim_date.date_key

fact_sales.customer_key → dim_customer.customer_key

fact_sales.product_key → dim_product.product_key

fact_sales.branch_key → dim_branch.branch_key>

## Part 2: Warehouse DDL

```sql
-- =========================================================
-- 1. Create schema
-- =========================================================
CREATE SCHEMA IF NOT EXISTS dw;

-- =========================================================
-- 2. Create dim_date
-- =========================================================
CREATE TABLE IF NOT EXISTS dw.dim_date (
    date_key SERIAL PRIMARY KEY,
    date_id DATE UNIQUE,            -- source business key
    full_date DATE NOT NULL,
    day INT,
    month INT,
    quarter INT,
    year INT,
    weekday_name VARCHAR(10),
    is_weekend BOOLEAN
);

-- Create index to help filtering by year/month
CREATE INDEX IF NOT EXISTS idx_dim_date_year_month ON dw.dim_date(year, month);

-- =========================================================
-- 3. Create dim_customer
-- =========================================================
CREATE TABLE IF NOT EXISTS dw.dim_customer (
    customer_key SERIAL PRIMARY KEY,
    customer_id INT UNIQUE,          -- source business key
    full_name VARCHAR(100),
    region_code VARCHAR(10),
    email VARCHAR(100),
    phone_number VARCHAR(20),
    customer_since DATE,
    gender VARCHAR(10),
    birth_year INT
);

-- =========================================================
-- 4. Create dim_product
-- =========================================================
CREATE TABLE IF NOT EXISTS dw.dim_product (
    product_key SERIAL PRIMARY KEY,
    product_id INT UNIQUE,           -- source business key
    product_name VARCHAR(100),
    category VARCHAR(50),
    unit_price NUMERIC(10,2),
    brand VARCHAR(50),
    supplier VARCHAR(100)
);

-- =========================================================
-- 5. Create dim_branch
-- =========================================================
CREATE TABLE IF NOT EXISTS dw.dim_branch (
    branch_key SERIAL PRIMARY KEY,
    branch_id INT UNIQUE,            -- source business key
    branch_name VARCHAR(100),
    city VARCHAR(50),
    region VARCHAR(10),
    manager VARCHAR(100)
);

-- Index for analytical queries on region
CREATE INDEX IF NOT EXISTS idx_branch_region ON dw.dim_branch(region);

-- =========================================================
-- 6. Create fact_sales
-- =========================================================
CREATE TABLE IF NOT EXISTS dw.fact_sales (
    fact_sales_id SERIAL PRIMARY KEY,
    date_key INT NOT NULL REFERENCES dw.dim_date(date_key),
    customer_key INT NOT NULL REFERENCES dw.dim_customer(customer_key),
    product_key INT NOT NULL REFERENCES dw.dim_product(product_key),
    branch_key INT NOT NULL REFERENCES dw.dim_branch(branch_key),
    qty INT NOT NULL,
    unit_price NUMERIC(10,2) NOT NULL,
    total_amount NUMERIC(12,2) GENERATED ALWAYS AS (qty * unit_price) STORED,
    source_id INT
);

-- Indexes for analytical queries
CREATE INDEX IF NOT EXISTS idx_fact_sales_date_key ON dw.fact_sales(date_key);
CREATE INDEX IF NOT EXISTS idx_fact_sales_branch_key ON dw.fact_sales(branch_key);

-- =========================================================
-- 7. Create ETL log table
-- =========================================================
CREATE TABLE IF NOT EXISTS dw.etl_log (
    run_id SERIAL PRIMARY KEY,
    run_ts TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    table_name VARCHAR(50),
    status VARCHAR(20),               -- e.g., 'SUCCESS', 'FAIL'
    rows_loaded INT,
    error_message TEXT
);

-- =========================================================
-- 8. Sample ON CONFLICT insert examples (dimensions)
-- =========================================================
-- Customers example:
-- INSERT INTO dw.dim_customer (customer_id, full_name, region_code)
-- VALUES (123, 'John Doe', 'CA')
-- ON CONFLICT (customer_id) DO UPDATE
--   SET full_name = EXCLUDED.full_name,
--       region_code = EXCLUDED.region_code;

-- Repeat similar ON CONFLICT logic for other dimensions in ETL
```

## Part 3: ETL Procedure

### 1. Procedure Code

```sql
-- =========================================================
-- Stored Procedure: dw.run_sales_etl
-- =========================================================
CREATE OR REPLACE PROCEDURE dw.run_sales_etl()
LANGUAGE plpgsql
AS $$
DECLARE
    v_rows_loaded INT := 0;
BEGIN
    -- ========================================
    -- 1. Load dim_date
    -- ========================================
    INSERT INTO dw.dim_date (date_id, full_date, day, month, quarter, year, weekday_name, is_weekend)
    SELECT DISTINCT txn_date,
                    txn_date,
                    EXTRACT(DAY FROM txn_date)::INT,
                    EXTRACT(MONTH FROM txn_date)::INT,
                    EXTRACT(QUARTER FROM txn_date)::INT,
                    EXTRACT(YEAR FROM txn_date)::INT,
                    TO_CHAR(txn_date,'Day')::VARCHAR,
                    CASE WHEN EXTRACT(DOW FROM txn_date) IN (0,6) THEN TRUE ELSE FALSE END
    FROM public.sales_txn s
    ON CONFLICT (date_id) DO NOTHING;

    -- ========================================
    -- 2. Load dim_customer
    -- ========================================
    INSERT INTO dw.dim_customer (customer_id, full_name, region_code, email, phone_number, customer_since)
    SELECT DISTINCT c.id, c.full_name, c.region_code, NULL, NULL, CURRENT_DATE
    FROM public.customers c
    ON CONFLICT (customer_id) DO UPDATE
        SET full_name = EXCLUDED.full_name,
            region_code = EXCLUDED.region_code;

    -- ========================================
    -- 3. Load dim_product
    -- ========================================
    INSERT INTO dw.dim_product (product_id, product_name, category, unit_price)
    SELECT DISTINCT p.id, p.product_name, p.category, p.unit_price
    FROM public.products p
    ON CONFLICT (product_id) DO UPDATE
        SET product_name = EXCLUDED.product_name,
            category = EXCLUDED.category,
            unit_price = EXCLUDED.unit_price;

    -- ========================================
    -- 4. Load dim_branch
    -- ========================================
    INSERT INTO dw.dim_branch (branch_id, branch_name, city, region)
    SELECT DISTINCT b.id, b.branch_name, b.city, b.region
    FROM public.branches b
    ON CONFLICT (branch_id) DO UPDATE
        SET branch_name = EXCLUDED.branch_name,
            city = EXCLUDED.city,
            region = EXCLUDED.region;

    -- ========================================
    -- 5. Load fact_sales incrementally
    -- ========================================
    WITH source_data AS (
        SELECT s.id AS source_id,
               s.txn_date,
               s.customer_id,
               s.product_id,
               s.branch_id,
               s.qty,
               s.unit_price
        FROM public.sales_txn s
        LEFT JOIN dw.fact_sales f ON s.id = f.source_id
        WHERE f.source_id IS NULL              -- incremental load
          AND s.qty > 0                        -- data quality
          AND s.unit_price > 0
    )
    INSERT INTO dw.fact_sales (date_key, customer_key, product_key, branch_key, qty, unit_price, source_id)
    SELECT d.date_key,
           c.customer_key,
           p.product_key,
           b.branch_key,
           sd.qty,
           sd.unit_price,
           sd.source_id
    FROM source_data sd
    JOIN dw.dim_date d       ON d.date_id = sd.txn_date
    JOIN dw.dim_customer c   ON c.customer_id = sd.customer_id
    JOIN dw.dim_product p    ON p.product_id = sd.product_id
    JOIN dw.dim_branch b     ON b.branch_id = sd.branch_id;

    -- Get number of rows inserted
    GET DIAGNOSTICS v_rows_loaded = ROW_COUNT;

    -- ========================================
    -- 6. ETL Logging - SUCCESS
    -- ========================================
    INSERT INTO dw.etl_log(table_name, status, rows_loaded)
    VALUES ('fact_sales', 'SUCCESS', COALESCE(v_rows_loaded,0));

EXCEPTION
    WHEN OTHERS THEN
        -- Log the error
        INSERT INTO dw.etl_log(table_name, status, rows_loaded, error_message)
        VALUES ('fact_sales', 'FAIL', 0, SQLERRM);
        RAISE;
END;
$$;
```

### 2. Procedure Execution

```sql
CALL dw.run_sales_etl();
```

```txt
activity8=# CALL dw.run_sales_etl();
CALL
activity8=# -- Check fact table row count
activity8=# SELECT COUNT(*) FROM dw.fact_sales;
 count
-------
 50000
(1 row)


activity8=#
activity8=# -- Check ETL log
activity8=# SELECT * FROM dw.etl_log ORDER BY run_ts DESC;
 run_id |           run_ts           | table_name | status  | rows_loaded | error_message
--------+----------------------------+------------+---------+-------------+---------------
      2 | 2026-03-10 17:52:40.981288 | fact_sales | SUCCESS |       50000 |
(1 row)

```

### 3. ETL Log Output

```sql
SELECT * FROM dw.etl_log ORDER BY run_ts DESC;
```

## Part 4: Analytical Queries

### Query 1: Monthly Revenue by Branch Region

```sql
SELECT 
    d.year,
    d.month,
    b.region,
    SUM(f.total_amount) AS monthly_revenue
FROM dw.fact_sales f
JOIN dw.dim_date d       ON f.date_key = d.date_key
JOIN dw.dim_branch b     ON f.branch_key = b.branch_key
GROUP BY d.year, d.month, b.region
ORDER BY d.year, d.month, b.region;
```

Interpretation:

<This query shows the total sales revenue for each branch region broken down by month and year.
It helps identify seasonal trends and which regions are performing better over time.>

### Query 2: Top 5 Products by Total Revenue

```sql
SELECT 
    p.product_name,
    SUM(f.total_amount) AS total_revenue
FROM dw.fact_sales f
JOIN dw.dim_product p   ON f.product_key = p.product_key
GROUP BY p.product_name
ORDER BY total_revenue DESC
LIMIT 5;
```

Interpretation:

<This query identifies the five products that generate the highest total revenue
 It highlights best-selling products and can guide inventory management and marketing focus.>

### Query 3: Customer Region Contribution to Sales

```sql
SELECT
    c.region_code AS customer_region,
    COUNT(DISTINCT c.customer_key) AS num_customers,
    SUM(f.total_amount) AS region_sales,
    ROUND(100.0 * SUM(f.total_amount) / (SELECT SUM(total_amount) FROM dw.fact_sales), 2) AS pct_of_total_sales
FROM dw.fact_sales f
JOIN dw.dim_customer c  ON f.customer_key = c.customer_key
GROUP BY c.region_code
ORDER BY pct_of_total_sales DESC;
```

Interpretation:

<Interpretation:
This query shows which customer regions generate the most revenue and
how much each region contributes as a percentage of total sales.
It helps identify high-value regions and prioritize marketing or
sales efforts accordingly.>
