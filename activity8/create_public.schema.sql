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