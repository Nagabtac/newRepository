1.
EXPLAIN ANALYZE
SELECT id, title
FROM posts
WHERE author_id = 1
ORDER BY date DESC;
Before:
SELECT id, title
FROM posts
WHERE author_id = 1
ORDER BY date DESC;

Sort (cost=630.38..630.42 rows=18 width=56) (actual time=1.209..1.211 rows=23 loops=1)
  Sort Key: date DESC
  Sort Method: quicksort  Memory: 26kB
  -> Seq Scan on posts  (cost=0.00..630.00 rows=18 width=56) (actual time=0.065..1.193 rows=23 loops=1)
       Filter: (author_id = 1)
       Rows Removed by Filter: 9977



--run explain analyze on the new indexed column
EXPLAIN ANALYZE
SELECT id, title
FROM posts
WHERE author_id = 1
ORDER BY date DESC;
After:
SELECT id, title
FROM posts
WHERE author_id = 1
ORDER BY date DESC;
Sort (cost=66.83..66.87 rows=18 width=56) (actual time=0.145..0.146 rows=23 loops=1)
  Sort Key: date DESC
  Sort Method: quicksort  Memory: 26kB
  -> Bitmap Heap Scan on posts  (cost=4.42..66.45 rows=18 width=56) (actual time=0.072..0.124 rows=23 loops=1)
       Recheck Cond: (author_id = 1)
       Heap Blocks: exact=23
       -> Bitmap Index Scan on idx_posts_author_date  (cost=0.00..4.42 rows=18 width=0) (actual time=0.045..0.046 rows=23 loops=1)
            Index Cond: (author_id = 1)
            Index Searches: 1




Analysis Questions:

What is the primary node causing the slowness in the initial execution plan?
the seq scan with sort slows down the proccess extending the time it takes to search for the author

How can you optimize both the WHERE clause filtering and the ORDER BY operation with a single change?
by making an index on the column which will fasten the time it takes to search by making an index table

Implement your fix and record the new plan. How much faster is the query now?
--make an indexed column or table

CREATE INDEX idx_posts_author_date ON posts(author_id, date DESC);

non-sargable=1.253ms
sargable= 0.191
difference=1.062
meaning the indexed one is twice as fast compared to non-indexed one
### Scenario 2: The Unsearchable Blog

The website needs a feature to search for posts by a keyword in the title using a "contains" search (e.g., `'%database%'`).

**Query:**
```sql
EXPLAIN ANALYZE
SELECT id, title
FROM posts
WHERE title ILIKE '%database%';
```
Before:
![alt text](image-3.png)

**Analysis Questions:**
*   First, try adding a standard B-Tree index on the `title` column. Run `EXPLAIN ANALYZE` again. Did the planner use your index? Why or why not?
Running ILIKE '%database%' does not use the B-Tree index because the leading % prevents PostgreSQL from using the index, so it performs a sequential scan of every row.
- CREATE INDEX idx_posts_title_trgm ON posts USING GIN (title gin_trgm_ops);

*   The business team agrees that searching by a *prefix* is acceptable for the first version. Rewrite the query to use a prefix search (e.g., `database%`).
    - 
    act6=# EXPLAIN ANALYZE
act6-# SELECT id, title
act6-# FROM posts
act6-# WHERE title ILIKE '%database%';
'''txt
                                             QUERY PLAN
-----------------------------------------------------------------------------------------------------
 Seq Scan on posts  (cost=0.00..630.00 rows=1 width=52) (actual time=9.561..9.562 rows=0.00 loops=1)
   Filter: ((title)::text ~~* '%database%'::text)
   Rows Removed by Filter: 10000
   Buffers: shared hit=505
 Planning:
   Buffers: shared hit=17 read=1
 Planning Time: 2.525 ms
 Execution Time: 9.588 ms
(8 rows)
'''
*   Does the index work for the prefix-style query? Explain the difference in the execution plan.
the first one uses a prefix which will do a seq scan extending the time to search for the desired item while the last will do an index scan which is faster
```txt
act6=# explain analyze
act6-# SELECT id, title
act6-# FROM posts
act6-# WHERE title ILIKE 'Impedit minus corrupti sit nemo architecto minima possimus%';
                                             QUERY PLAN
-----------------------------------------------------------------------------------------------------
 Seq Scan on posts  (cost=0.00..630.00 rows=1 width=52) (actual time=0.053..8.202 rows=1.00 loops=1)
   Filter: ((title)::text ~~* 'Impedit minus corrupti sit nemo architecto minima possimus%'::text)
   Rows Removed by Filter: 9999
   Buffers: shared hit=505
 Planning Time: 0.281 ms
 Execution Time: 8.219 ms
```
*   (Bonus) What feature in PostgreSQL is designed to handle "full-text search" like the original `'%keyword%'` requirement more efficiently?
```
tsvector and tsquery types.
```



### Scenario 3: The Monthly Performance Report
SELECT *
FROM posts
WHERE EXTRACT(YEAR FROM date) = 2015
  AND EXTRACT(MONTH FROM date) = 1;

act6=# \x
Expanded display is on.
act6=# SELECT *
act6-# FROM posts
act6-# WHERE EXTRACT(YEAR FROM date) = 2015
act6-#   AND EXTRACT(MONTH FROM date) = 1;
-[ RECORD 1 ]---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
id          | 273
author_id   | 286
title       | Ducimus voluptatem deserunt temporibus nostrum quae non.
description | Itaque alias est aut architecto cupiditate alias. Porro eos voluptates voluptas cum qui enim. Quam quibusdam quos mollitia consectetur nihil odio minus in.
content     | Pariatur voluptatum voluptatem sint ullam. Facere sequi beatae sunt fugit expedita non. Enim dolorem illo sunt quia.
date        | 2015-01-15
-[ RECORD 2 ]---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
id          | 347
author_id   | 69
title       | Soluta libero cumque rerum aut veritatis corrupti.
description | Dignissimos voluptas fugiat nesciunt velit. Veritatis tempora qui et fugiat corporis sit. Corporis dolore enim delectus libero est ut. Consequuntur enim enim autem.
content     | Unde doloremque soluta quia quam dolorem aut doloremque. Dolorum omnis nam vero distinctio assumenda. Voluptatibus ipsum aliquam autem voluptas necessitatibus quis nisi.
date        | 2015-01-05
-[ RECORD 3 ]---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
id          | 744
author_id   | 350
title       | At ad ex officia repudiandae tempora.
description | Culpa atque illo animi debitis culpa vitae explicabo. Ipsum rerum natus doloribus nihil. Aut voluptatem quas accusamus qui. Itaque et ipsam autem velit.
content     | Sunt aut dolorem ea impedit quo eius quibusdam eos. Illo eaque adipisci sed et enim ex. Et autem et aliquam fugit qui repellat expedita eaque. Animi reiciendis deserunt dolores deserunt est at.
date        | 2015-01-03
-[ RECORD 4 ]---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
id          | 1330
author_id   | 24
title       | Sed nobis doloribus labore in blanditiis soluta.
description | Facere fugit hic est mollitia. Qui quas voluptatem autem est quos. Velit ut magni non itaque. Ut est aut repudiandae quia.
content     | Iusto et natus vero placeat. Saepe sunt aut illo ab. Qui doloremque sit quo.
date        | 2015-01-08
-[ RECORD 5 ]---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- More  --

**Analysis Questions:**
*   This query is not S-ARGable. What does that mean in the context of this query? Why can't the query planner use a simple index on the `date` column effectively?
    - By using a Function on the query this will force to not use the index of the column and forcing the query to seq scan the whole table

*   Rewrite the query to use a direct date range comparison, making it S-ARGable.
SELECT *
FROM posts
WHERE date >= '2015-01-01'
  AND date < '2015-02-01';

*   Create an appropriate index to support your rewritten query.
CREATE INDEX idx_posts_date ON posts(date);

*   Compare the performance of the original query and your optimized version.
- original

act6=# EXPLAIN ANALYZE
act6-# SELECT *
act6-# FROM posts
act6-# WHERE EXTRACT(YEAR FROM date) = 2015
act6-#   AND EXTRACT(MONTH FROM date) = 1;
                                              QUERY PLAN
-------------------------------------------------------------------------------------------------------
 Seq Scan on posts  (cost=0.00..705.00 rows=1 width=370) (actual time=0.107..2.653 rows=22.00 loops=1)
   Filter: ((EXTRACT(year FROM date) = '2015'::numeric) AND (EXTRACT(month FROM date) = '1'::numeric))
   Rows Removed by Filter: 9978
   Buffers: shared hit=505
 Planning Time: 0.110 ms
 Execution Time: 2.666 ms
(6 rows)


### Scenario 4: The Author Email Lookup

The system frequently needs to look up an author's details using their unique email address. 

**Query:**
```sql
EXPLAIN ANALYZE
SELECT *
FROM authors
WHERE email = 'joey18@example.com';
```
```
act6=# EXPLAIN ANALYZE
act6-# SELECT *
act6-# FROM authors
act6-# WHERE email = 'joey18@example.com';
-[ RECORD 1 ]-----------------------------------------------------------------------------------------------------------------------------
QUERY PLAN | Index Scan using authors_email_key on authors  (cost=0.27..8.29 rows=1 width=57) (actual time=0.042..0.043 rows=1.00 loops=1)
-[ RECORD 2 ]-----------------------------------------------------------------------------------------------------------------------------
QUERY PLAN |   Index Cond: ((email)::text = 'joey18@example.com'::text)
-[ RECORD 3 ]-----------------------------------------------------------------------------------------------------------------------------
QUERY PLAN |   Index Searches: 1
-[ RECORD 4 ]-----------------------------------------------------------------------------------------------------------------------------
QUERY PLAN |   Buffers: shared hit=3
-[ RECORD 5 ]-----------------------------------------------------------------------------------------------------------------------------
QUERY PLAN | Planning Time: 0.134 ms
-[ RECORD 6 ]-----------------------------------------------------------------------------------------------------------------------------
QUERY PLAN | Execution Time: 0.062 ms
```

**Analysis Questions:**
*   When you migrated the schema, did you include a `UNIQUE` constraint on the `email` column in the `authors` table?
yes:
CREATE TABLE authors (
    id BIGINT GENERATED BY DEFAULT AS IDENTITY PRIMARY KEY,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    email VARCHAR(100) NOT NULL UNIQUE,
    birthdate DATE NOT NULL,
    added TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

*   Run `\d authors` in `psql` to inspect the table's structure. Does an index on the `email` column already exist? If so, where did it come from?
act6=# \d authors
                                       Table "public.authors"
   Column   |            Type             | Collation | Nullable |             Default
------------+-----------------------------+-----------+----------+----------------------------------
 id         | bigint                      |           | not null | generated by default as identity
 first_name | character varying(50)       |           | not null |
 last_name  | character varying(50)       |           | not null |
 email      | character varying(100)      |           | not null |
 birthdate  | date                        |           | not null |
 added      | timestamp without time zone |           | not null | CURRENT_TIMESTAMP
Indexes:
    "authors_pkey" PRIMARY KEY, btree (id)
    "authors_email_key" UNIQUE CONSTRAINT, btree (email)
Referenced by:
    TABLE "posts" CONSTRAINT "posts_author_id_fkey" FOREIGN KEY (author_id) REFERENCES authors(id) ON DELETE CASCADE
  - authors_email_key is a unique index automatically created for the UNIQUE constraint. 

*   If an index does not exist, what is the performance of the lookup query? What would you do to fix it?
    - without the automatically created index the query would perform a seq scan on the whole table causing longer scanning or searching time
    - CREATE UNIQUE INDEX idx_authors_email ON authors(email);

