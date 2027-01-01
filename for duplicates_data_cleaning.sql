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