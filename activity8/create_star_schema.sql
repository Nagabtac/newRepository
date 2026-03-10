-- ============================
-- Dimension: dim_date
-- ============================
CREATE TABLE dim_date (
    date_key SERIAL PRIMARY KEY,
    date_id DATE UNIQUE,             -- source business key
    full_date DATE NOT NULL,
    day INT,
    month INT,
    quarter INT,
    year INT,
    weekday_name VARCHAR(10),
    is_weekend BOOLEAN
);

-- ============================
-- Dimension: dim_customer
-- ============================
CREATE TABLE dim_customer (
    customer_key SERIAL PRIMARY KEY, -- surrogate key
    customer_id INT UNIQUE,          -- source business key
    full_name VARCHAR(100),
    region_code VARCHAR(10),
    email VARCHAR(100),
    phone_number VARCHAR(20),
    customer_since DATE,
    gender VARCHAR(10),
    birth_year INT
);

-- ============================
-- Dimension: dim_product
-- ============================
CREATE TABLE dim_product (
    product_key SERIAL PRIMARY KEY,
    product_id INT UNIQUE,           -- source business key
    product_name VARCHAR(100),
    category VARCHAR(50),
    unit_price NUMERIC(10,2),
    brand VARCHAR(50),
    supplier VARCHAR(100)
);

-- ============================
-- Dimension: dim_branch
-- ============================
CREATE TABLE dim_branch (
    branch_key SERIAL PRIMARY KEY,
    branch_id INT UNIQUE,           -- source business key
    branch_name VARCHAR(100),
    city VARCHAR(50),
    region VARCHAR(10),
    manager VARCHAR(100)
);

-- ============================
-- Fact Table: fact_sales
-- ============================
CREATE TABLE fact_sales (
    fact_sales_id SERIAL PRIMARY KEY,
    date_key INT NOT NULL REFERENCES dim_date(date_key),
    customer_key INT NOT NULL REFERENCES dim_customer(customer_key),
    product_key INT NOT NULL REFERENCES dim_product(product_key),
    branch_key INT NOT NULL REFERENCES dim_branch(branch_key),
    qty INT NOT NULL,
    unit_price NUMERIC(10,2) NOT NULL,
    total_amount NUMERIC(12,2) GENERATED ALWAYS AS (qty * unit_price) STORED,
    source_id INT                     -- optional, original transaction ID
);