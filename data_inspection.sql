--Understanding the dataset
SELECT COUNT(*) FROM online_retail;

--Inspect column data types
SELECT column_name, is_nullable, data_type
FROM information_schema.columns
WHERE table_name = 'online_retail'
ORDER BY ordinal_position;

-- missing values profiling
SELECT COUNT(*)
FROM online_retail
WHERE customer_id IS NULL;


--- Count NULLs in all 8 columns
SELECT 
COUNT(*) FILTER(WHERE invoice_no IS NULL) as missinginvoice_no,
COUNT(*) FILTER(WHERE stock_code IS NULL) as missingstock_code,
COUNT(*) FILTER(WHERE description IS NULL) as missingdescription,
COUNT(*) FILTER(WHERE quantity IS NULL) as missingquantity,
COUNT(*) FILTER(WHERE invoice_date IS NULL) as missinginvoice_date,
COUNT(*) FILTER(WHERE unit_price IS NULL) as missingunit_price,
COUNT(*) FILTER(WHERE customer_id IS NULL) as missingcustomer_id,
COUNT(*) FILTER(WHERE country IS NULL) as missingcountry

FROM online_retail

---- detecting duplicates
SELECT 
invoice_no, stock_code, quantity, COUNT(*) as occurences
FROM online_retail
GROUP BY invoice_no, stock_code, quantity
HAVING COUNT(*) >1 --Appears at least twice


--calculating duplicate statistics 
WITH duplicate_detection AS (
    SELECT 
        invoice_no,
        stock_code,
        quantity,
        COUNT(*) AS occurrences
    FROM online_retail
    GROUP BY invoice_no, stock_code, quantity
    HAVING COUNT(*) > 1
)

SELECT
    SUM(occurrences) AS total_rows_in_duplicate_groups,
    COUNT(*) AS total_duplicate_groups,
    SUM(occurrences - 1) AS total_extra_duplicate_rows
FROM duplicate_detection;


-- investigating data validity
SELECT 
COUNT(*) FILTER (WHERE quantity <0) as negative_quantities,
COUNT(*) FILTER (WHERE quantity =0) as zero_quantity,
COUNT(*) FILTER (WHERE quantity >0) as positive_quantities
FROM online_retail

-- investigating negative quantities
SELECT 
    COUNT(*) FILTER (
        WHERE quantity < 0 AND invoice_no ILIKE 'C%'
    ) AS negative_cancelled,

    COUNT(*) FILTER (
        WHERE quantity < 0 AND invoice_no NOT ILIKE 'C%'
    ) AS negative_not_cancelled

FROM online_retail;

-- in depth
SELECT 
COUNT(*) FILTER (WHERE invoice_no ILIKE 'C%') as cancellation_invoices,
COUNT(*) FILTER (WHERE invoice_no NOT ILIKE 'C%') as non_cancellation_invoices,
COUNT(*) FILTER (WHERE quantity <0 AND invoice_no ILIKE 'C%') as negative_cancelled,
COUNT(*) FILTER (WHERE quantity <0 AND  invoice_no NOT ILIKE 'C%') as negative_not_cancelled
FROM online_retail


-- Investigate the relationship
WITH categorized AS (
    SELECT 
    CASE
        WHEN invoice_no ILIKE 'C%' THEN 'Cancellation'
        ELSE 'Non-Cancellation'  
    END as category,
    quantity
    FROM online_retail

)

SELECT 
COUNT(*) as total_records,
COUNT(*) FILTER (WHERE quantity <0) as negative_quantities,
COUNT(*) FILTER (WHERE quantity =0) as zero_quantity,
COUNT(*) FILTER (WHERE quantity >0) as positive_quantities

FROM categorized
GROUP BY category