1. 
Part 1: Data Generation and Initial Insertion (5 points)
1,000,000 rows successfully inserted (2 points)
Initial insertion time recorded (1 point)
 SELECT COUNT(*) FROM dummy_users;
![](images/image.png)

2. 
Screenshot of row count verification (2 points)
Part 2: Querying Without an Index (5 points)
Non-indexed query executed correctly (2 points)
Non-indexed query execution time recorded (1 point)
Run a SELECT Query:
Choose a column that is not a primary key to query against (e.g., the random string or numerical column).
Run a SELECT statement with a WHERE clause on this column. For example:

SELECT * 
FROM dummy_users 
WHERE fname = 'Kathy' 
  AND salary = 83261.00;
Hint: Pick a value that you know exists in your dataset.
non-inded query no explain analyze
![](images/image2.png)

3. 
Screenshot of EXPLAIN ANALYZE output for non-indexed query (2 points)

EXPLAIN ANALYZE
SELECT * 
FROM dummy_users 
WHERE fname = 'Kathy' 
  AND salary = 83261.00;
non-indexed queary
![](images/image3.png)


4. 
Part 3: Creating an Index and Querying (5 points)
Index created on appropriate column (2 points)

CREATE INDEX idx_fname ON dummy_users(fname);
![](images/image4.png)

5. 
Indexed query execution time recorded (1 point)
Screenshot of EXPLAIN ANALYZE output for indexed query (2 points)

EXPLAIN ANALYZE
SELECT * 
FROM dummy_users 
WHERE fname = 'Kathy' 
  AND salary = 83261.00;

![](images/images5.png)

Part 4: Analyzing Insertion with an Index (5 points)

6. 
Single row insertion time recorded (1 point)
INSERT INTO dummy_users (fname) 
VALUES ('Darwin');

![](images/images6.png)

Answers to analysis questions (3 questions x 1 point each = 3 points)
Clarity and completeness of the submitted Markdown file (1 point)


Analysis Questions
Fill in the following with your recorded measurements.

Initial Data Insertion Time (1,000,000 rows): 10 seconds(with python)
Query Execution Time (Non-Indexed): 8.924ms
Query Execution Time (Indexed): 1.581ms
Single Row Insertion Time (With Index): 2.881ms

Answer the following questions:

How did the query execution time change after creating the index? Was it faster or slower? By approximately how much?
- Faster, By aproximately 7 microsecods

Why do you think the query performance changed as you observed?
- because of the idex that i made which made the proccess time faster by making a separate table like a virtual table in sorted form and when i made another query the process was faster

What is the trade-off of having an index on a table? (Hint: Compare the initial bulk 
- larger need for a larger capacity as it makes a separate related table

insertion time with the single row insertion time after the index was created).
- 2.881ms




### Part 1: Data Generation and Initial Insertion

1.  **Generate Mock Data:**
    *   Go to [FillDB](https://filldb.info/).
    *   Create a schema for a table of your choice (e.g., `employees`, `products`, `sales`).
    *   Your table must include at least the following columns:
        *   An `id` column (using the "ID" type).
        *   A column with random string data (e.g., `first_name`, `product_name`).
        *   A column with random numerical data (e.g., `salary`, `price`).
        *   A date column.
    *   Generate **100,000 (one hundred thousand)** rows. For the "Output type," select **SQL (PostgreSQL)**. Download the generated `.sql` file.
    *   The generator uses MySQL so make sure to convert the CREATE statement to make it PostgreSQL-compatible

2.  **Create Table and Insert Data:**
    *   Connect to your PostgreSQL database using `psql` or another client.
    *   Create the table you defined in the previous step.
    *   To quickly insert 1,000,000 records, execute the downloaded SQL script **10 times**. This simulates a large data insertion process.
        *   *Tip for `psql` users:* You can run `\i path/to/your/downloaded_file.sql` ten consecutive times.
    *   **Record the total time it takes to complete all 10 insertions.**
    



3.  **Verify Row Count:**
    *   Run the following query to ensure you have 1,000,000 rows.
        ```sql
        SELECT COUNT(*) FROM your_table_name;
        ```
    *   ![alt text](images/image.png)

### Part 2: Querying Without an Index

1.  **Run a SELECT Query:**
    *   Choose a column that is **not** a primary key to query against (e.g., the random string or numerical column).
    *   Run a `SELECT` statement with a `WHERE` clause on this column. For example:
        ```sql
        SELECT * FROM your_table_name WHERE your_string_column = 'some_random_value';
        ```
        *Hint: Pick a value that you know exists in your dataset.*
    *   Using `EXPLAIN ANALYZE`, measure the execution time of this query.
        ```sql
        EXPLAIN ANALYZE SELECT * FROM your_table_name WHERE your_string_column = 'some_random_value';
        ```
    *   **Record the execution time.**
    EXPLAIN ANALYZE
SELECT * 
FROM employees 
WHERE last_name = 'Becker';

    *![alt text](images/image-1.png)

### Part 3: Creating an Index and Querying

1.  **Create an Index:**
    *   Create an index on the column you just queried.
        ```sql
        CREATE INDEX idx_your_column_name ON your_table_name(your_column_name);
        ```
        ```sql
        CREATE INDEX idx_last_name ON employees(last_name);
        ```

2.  **Run the SELECT Query Again:**
    *   Run the *exact same* `SELECT` query as in Part 2.
    *   Again, use `EXPLAIN ANALYZE` to measure the execution time.
        ```sql
        EXPLAIN ANALYZE SELECT * FROM your_table_name WHERE your_string_column = 'some_random_value';
        ```
    *   **Record the execution time.**
    *   Take a screenshot of the new query plan and execution time.
    ```sql
    EXPLAIN ANALYZE SELECT * FROM employees WHERE last_name = 'Becker'; 
    ```
    ![alt text](images/image-2.png)

### Part 4: Analyzing Insertion with an Index

1.  **Insert a Single Row:**
    *   Insert one additional row into your table.
        ```sql
        EXPLAIN ANALYZE INSERT INTO employees (first_name, last_name, salary, hire_date)
VALUES ('Alice', 'Anderson', 50000.00, '2024-02-12');

        ```
    *  ![alt text](images/image-3.png)

## Analysis Questions

Fill in the following with your recorded measurements.

*   **Initial Data Insertion Time (1,000,000 rows):** about 1 minute
*   **Query Execution Time (Non-Indexed):** 8.176ms
*   **Query Execution Time (Indexed):** 7.8ms
*   **Single Row Insertion Time (With Index):** 0.057ms

**Answer the following questions:**

1.  How did the query execution time change after creating the index? Was it faster or slower? By approximately how much?
faster by about 1 whole microsecond

2.  Why do you think the query performance changed as you observed?
    because of the indexed columns that ive made the searching was faster

3.  What is the trade-off of having an index on a table? (Hint: Compare the initial bulk insertion time with the single row insertion time after the index was created).
insert was slower after making an index on the same column

## What to Submit

*   A single Markdown file (`.md`) containing:
    1.  The completed **Analysis Questions** section with your recorded times.
    2.  Your answers to the analysis questions.
    3.  Screenshots linked within the document for:
        *   Row count verification (`SELECT COUNT(*)`).
        *   The `EXPLAIN ANALYZE` output for the non-indexed query.
        *   The `EXPLAIN ANALYZE` output for the indexed query.

## Grading Rubric (Total: 20 Points)

*   **Part 1: Data Generation and Initial Insertion (5 points)**
    *   1,000,000 rows successfully inserted (2 points)
    *   Initial insertion time recorded (1 point)
    *   Screenshot of row count verification (2 points)

*   **Part 2: Querying Without an Index (5 points)**
    *   Non-indexed query executed correctly (2 points)
    *   Non-indexed query execution time recorded (1 point)
    *   Screenshot of `EXPLAIN ANALYZE` output for non-indexed query (2 points)

*   **Part 3: Creating an Index and Querying (5 points)**
    *   Index created on appropriate column (2 points)
    *   Indexed query execution time recorded (1 point)
    *   Screenshot of `EXPLAIN ANALYZE` output for indexed query (2 points)

*   **Part 4: Analyzing Insertion with an Index (5 points)**
    *   Single row insertion time recorded (1 point)
    *   Answers to analysis questions (3 questions x 1 point each = 3 points)
    *   Clarity and completeness of the submitted Markdown file (1 point)
