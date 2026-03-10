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