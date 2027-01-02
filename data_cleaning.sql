--data cleaning
CREATE TABLE online_retail_cleaned AS 
TABLE online_retail; // creating first a table as we will preserve the original table

-- Validating the new table
SELECT 
COUNT(*),
(SELECT COUNT(*) FROM online_retail_cleaned)
FROM online_retail

-- separating cancelled transactions
DELETE FROM online_retail_cleaned
WHERE invoice_no ILIKE 'C%'

-- count exact duplicate records again
WITH duplicate_detection AS (
    SELECT
        invoice_no,
        stock_code,
        description,
        quantity,
        invoice_date,
        unit_price,
        customer_id,
        country,
        COUNT(*) AS occurrences
    FROM online_retail_cleaned
    GROUP BY
        invoice_no,
        stock_code,
        description,
        quantity,
        invoice_date,
        unit_price,
        customer_id,
        country
    HAVING COUNT(*) > 1
)

SELECT
    SUM(occurrences) AS total_rows_in_duplicate_groups,
    COUNT(*) AS total_duplicate_groups,
    SUM(occurrences - 1) AS total_extra_duplicate_rows
FROM duplicate_detection;

-- checking again before deleting 
WITH duplicate_detection AS (
    SELECT
        invoice_no,
        stock_code,
        description,
        quantity,
        invoice_date,
        unit_price,
        customer_id,
        country,
        COUNT(*) AS occurrences
    FROM online_retail_cleaned
    GROUP BY
        invoice_no,
        stock_code,
        description,
        quantity,
        invoice_date,
        unit_price,
        customer_id,
        country
    
)
SELECT
    *
FROM duplicate_detection
WHERE occurrences > 1
ORDER BY occurrences DESC

--identifyin duplicates using ROW NUMBER
WITH duplicate_detection AS (
    SELECT
        ROW_NUMBER() OVER 
        (PARTITION BY
        invoice_no,
        stock_code,
        description,
        quantity,
        invoice_date,
        unit_price,
        customer_id,
        country ORDER BY ctid) as row_num,
        *
    FROM online_retail_cleaned
)
SELECT
    *
FROM duplicate_detection
WHERE row_num>1;

--REMOVE EXACT DUPLICATE RECORDS
WITH duplicate_detection AS (

    SELECT
        -- Retrieve the physical row identifier.
        -- Unlike regular columns, ctid is a PostgreSQL
        -- system column that identifies a row's location.
        ctid,

        -- Assign a sequential number to each row
        -- within its duplicate group.
        ROW_NUMBER() OVER (

            -- Group records that have identical values
            -- across all 8 columns.
            PARTITION BY
                invoice_no,
                stock_code,
                description,
                quantity,
                invoice_date,
                unit_price,
                customer_id,
                country

            -- Order physical copies using ctid.
            -- This determines which copy gets row_num = 1.
            ORDER BY ctid

        ) AS row_num

    FROM online_retail_cleaned
)

DELETE FROM online_retail_cleaned
-- Identify the exact physical rows to delete
-- using their ctid values.
WHERE ctid IN (
    SELECT ctid
    FROM duplicate_detection
    WHERE row_num > 1
);

--FOR CHECKING

SELECT COUNT(*) AS total_rows
FROM online_retail_cleaned; 
-- original dataset 541909 
-- after cancellation removal 532621
-- extra duplicate rows were removed 5231
-- total 527390

SELECT
    COUNT(*) AS total_rows,
    COUNT(*) FILTER (
        WHERE invoice_no ILIKE 'C%'
    ) AS remaining_cancellations
FROM online_retail_cleaned;

SELECT
    invoice_no,
    stock_code,
    description,
    quantity,
    invoice_date,
    unit_price,
    customer_id,
    country,
    COUNT(*) AS occurrences
FROM online_retail_cleaned
GROUP BY
    invoice_no,
    stock_code,
    description,
    quantity,
    invoice_date,
    unit_price,
    customer_id,
    country
HAVING COUNT(*) > 1;

SELECT * FROM online_retail_cleaned

--check revenue for cancellation
SELECT 
SUM(quantity * unit_price),
SUM(quantity * unit_price) FILTER (WHERE invoice_no ILIKE 'C%') as cancellation_revenue,
SUM(quantity * unit_price) FILTER (WHERE invoice_no NOT ILIKE 'C%') as non_cancellation_revenue
FROM online_retail;

-- to check the number of negative_quantity records per category
SELECT
    COUNT(*) FILTER (
        WHERE quantity < 0
        AND invoice_no ILIKE 'C%'
    ) AS cancellation_negative,

    COUNT(*) FILTER (
        WHERE quantity < 0
        AND invoice_no NOT ILIKE 'C%'
    ) AS non_cancellation_negative
FROM online_retail;

-- we concluded that all 1,336 non-cancellation records with negative quantities 
-- have a unit_price of zero.
SELECT
    COUNT(*) AS total_records,
    COUNT(*) FILTER (WHERE unit_price = 0) AS zero_price,
    COUNT(*) FILTER (WHERE unit_price < 0) AS negative_price,
    COUNT(*) FILTER (WHERE unit_price > 0) AS positive_price,
    MIN(unit_price) AS min_price,
    MAX(unit_price) AS max_price
FROM online_retail
WHERE quantity < 0
AND invoice_no NOT ILIKE 'C%';

-- we then check all the descriptions listed in the dataset
SELECT
    description,
    COUNT(*) AS occurrences
FROM online_retail
WHERE quantity < 0
AND invoice_no NOT ILIKE 'C%'
GROUP BY description
ORDER BY occurrences DESC;


SELECT
    invoice_no,
    stock_code,
    quantity,
    invoice_date,
    unit_price,
    customer_id,
    country
FROM online_retail
WHERE quantity < 0
AND invoice_no NOT ILIKE 'C%'
AND (description IS NULL OR TRIM(description) = '')
LIMIT 20;

SELECT 
COUNT(*) FILTER (WHERE unit_price = 0 and quantity <0) as neg_qty,
-- 1,336 negative quantities, suggesting stock adjustments, damages, missing items, and corrections.
COUNT(*) FILTER (WHERE unit_price = 0 and quantity =0) as zero_qty,
COUNT(*) FILTER (WHERE unit_price = 0 and quantity >0) as pos_qty
-- 1,183 positive quantities, represent promotional items, samples, free products, or other transactions
FROM online_retail;


-- we notice - 592 out of 1,183 records (50.0%) have empty descriptions.
-- Some descriptions suggest recovered inventory or stock adjustments.
-- Some records contain recognizable product names, despite having zero unit prices.;

SELECT
description,
count(*) as occurrences
FROM online_retail
WHERE unit_price = 0 and quantity > 0 
group by description
ORDER BY occurrences DESC; 

-- 44 non-null customer id
-- 2475 null customer id
SELECT 
COUNT(*) FILTER (WHERE customer_id IS NULL),
COUNT(*) FILTER (WHERE customer_id IS NOT NULL)
FROM online_retail
WHERE unit_price = 0;

-- an anomaly invoice no. with 12540 units with zero qty was found
SELECT *
FROM online_retail
WHERE unit_price = 0 and customer_id iS NOT NULL
ORDER BY quantity DESC
LIMIT 10;


-- all of the items from invoice no 564651 have zero qty 
-- it maybe are complimentary goods or promotional transactions or special customer arrangements
-- will check customer 14646 whether this customer has regular purchases
SELECT *
FROM online_retail
WHERE invoice_no = '564651'
ORDER BY quantity DESC;


-- customer 14646 is an established customer
-- invoice 564651 appears to be a promotional or isolated event in their purchasing history
SELECT 
*
FROM online_retail
WHERE customer_id = 14646 and unit_price = 0