USE Industrial_Distribution;
GO

CREATE TABLE dbo.Staging_Products(
	product_ID VARCHAR(100),
	product_name VARCHAR(255),
	category VARCHAR(150),
	unit_cost VARCHAR(100),
	unit_price VARCHAR(100),
	vendor_ID VARCHAR(100)
);
GO

BULK INSERT dbo.Staging_Products
FROM 'C:\Users\taylo\OneDrive\Desktop\Data_Analyst\Projects\Industrial_distribution_SQL_Analysis\Data\CSV_files\Products.csv'
WITH (
	FORMAT = 'CSV',
	FIRSTROW = 2,
	FIELDTERMINATOR = ',',
	FIELDQUOTE = '"',
	ROWTERMINATOR = '0X0a',
	CODEPAGE = '65001',
	TABLOCK
);
GO

-- Verifying the staging table record count
SELECT COUNT(*) AS staging_product_count
FROM dbo.Staging_Products;

-- Using left join (anti-join) to identify exactly which product records are causing the foreign key error
SELECT 
	p.product_ID,
	p.product_name,
	p.vendor_ID AS product_vendor_ID,
	v.vendor_ID AS matched_vendor_ID
FROM dbo.Staging_Products AS p
LEFT JOIN dbo.Vendors AS v
	ON p.vendor_ID = v.vendor_ID
WHERE v.vendor_ID IS NULL;

-- counting those unmatched records
SELECT
	COUNT(*) AS unmatched_vendor_records
FROM dbo.Staging_Products AS p
LEFT JOIN dbo.Vendors AS v
	ON p.vendor_ID = v.vendor_ID
WHERE v.vendor_ID IS NULL; -- the result is 500 unmatched records, meaning the issue is from formatting or importing

-- finding hidden characters
-- i changed this query to help better identify the hidden character
SELECT TOP (20)
	product_ID,
	vendor_ID,
	LEN(vendor_ID) AS character_length,
	DATALENGTH(vendor_ID) AS byte_length,
	ASCII(RIGHT(vendor_ID, 1)) AS last_character_code,
	CONVERT(VARBINARY(100), vendor_ID) AS hex_value -- that ASCII 13 and hex_value ending of '0D' lets us know that its a carriage return character
FROM dbo.Staging_Products
ORDER BY product_ID;
--this portion helps us out alot! it lets us know that the ROWTERMINATOR = '0x0a' portion of the bulk insert is the likely cause of products not importing (its the last column on that table)

-- grouping the results to tell is whether every record has the same hidden character or multiple formatting issues
SELECT
	LEN(vendor_ID) AS character_length,
	DATALENGTH(vendor_ID) AS byte_length,
	ASCII(RIGHT(vendor_ID,1)) AS last_character_code,
	COUNT(*) AS record_count
FROM dbo.Staging_Products
GROUP BY
	LEN(vendor_ID),
	DATALENGTH(vendor_ID),
	ASCII(RIGHT(vendor_ID, 1))
ORDER BY record_count DESC; -- results show that its all the same issue

-- cleaned the length of the characters from 8 to 7
-- we're previewing the correction instead of making it permenant.
SELECT TOP (20)
	product_ID,
	vendor_ID AS original_vendor_ID,
	REPLACE(vendor_ID, CHAR(13), '') -- char(13) represents the carriage return and removes its with the replace()
		AS cleaned_vendor_ID,
	LEN(vendor_ID) AS original_length,
	LEN(REPLACE(vendor_ID, CHAR(13), '')) -- trim() removes the leading and trailing spaces while len() verifies the corrected length
		AS cleaned_length
FROM dbo.Staging_Products
ORDER BY product_ID;

-- verifing all character lengths to validate the transformation across the entire dataset
SELECT
	LEN(REPLACE(vendor_ID, CHAR(13), ''))
		AS cleaned_character_length,

	DATALENGTH(REPLACE(vendor_ID, CHAR(13), ''))
		AS cleaned_byte_length,

	COUNT(*) AS record_count

FROM dbo.Staging_Products
GROUP BY
	LEN(REPLACE(vendor_ID, CHAR(13), '')),
	DATALENGTH(REPLACE(vendor_ID, CHAR(13), ''));

-- Testing that removing the carriage return resolves the product foreign key issue
SELECT
	COUNT(*) AS remaining_unmatched_records
FROM dbo.Staging_Products AS p
LEFT JOIN dbo.Staging_Products AS v
	ON REPLACE(p.vendor_ID, CHAR(13), '') = v.vendor_ID
WHERE v.vendor_ID IS NULL;
-- there is still 500 unmatched records, so now i have to inspect my vendors table

-- Inspecting parent table vendor IDs
SELECT
    vendor_ID,
    vendor_name,
    LEN(vendor_ID) AS character_length,
    DATALENGTH(vendor_ID) AS byte_length,
    ASCII(LEFT(vendor_ID, 1)) AS first_character_code,
    ASCII(RIGHT(vendor_ID, 1)) AS last_character_code,
    CONVERT(VARBINARY(100), vendor_ID) AS hex_value
FROM dbo.Vendors
ORDER BY vendor_ID;

-- Grouping vendor ID formatting patterns
SELECT
    LEN(vendor_ID) AS character_length,
    DATALENGTH(vendor_ID) AS byte_length,
    ASCII(LEFT(vendor_ID, 1)) AS first_character_code,
    ASCII(RIGHT(vendor_ID, 1)) AS last_character_code,
    COUNT(*) AS record_count
FROM dbo.Vendors
GROUP BY
    LEN(vendor_ID),
    DATALENGTH(vendor_ID),
    ASCII(LEFT(vendor_ID, 1)),
    ASCII(RIGHT(vendor_ID, 1))
ORDER BY record_count DESC;

-- search a specific vendor
SELECT
    vendor_ID,
    vendor_name,
    CONVERT(VARBINARY(100), vendor_ID) AS hex_value
FROM dbo.Vendors
WHERE vendor_ID = 'VND-017';

-- verifying the cleaned product ID independently
SELECT
    product_ID,
    REPLACE(vendor_ID, CHAR(13), '')
        AS cleaned_vendor_ID,
    CONVERT(
        VARBINARY(100),
        REPLACE(vendor_ID, CHAR(13), '')
    ) AS cleaned_hex_value,
    CASE
        WHEN REPLACE(vendor_ID, CHAR(13), '') = 'VND-017'
            THEN 'Match'
        ELSE 'No Match'
    END AS validation_result
FROM dbo.Staging_Products
WHERE product_ID = 'PRD-0001';

-- FINAL PRODUCT DATA VALIDATION STEPS
-- doin this to make sure there are no ther requirements issues before importing the data into our products table

-- 7.1 - validate monetary values
SELECT
    product_ID,
    unit_cost,
    unit_price
FROM dbo.Staging_Products
WHERE
    TRY_CONVERT(DECIMAL(10,2), unit_cost) IS NULL
    OR TRY_CONVERT(DECIMAL(10,2), unit_price) IS NULL
    OR NULLIF(TRIM(unit_cost), '') IS NULL
    OR NULLIF(TRIM(unit_price), '') IS NULL
    OR TRY_CONVERT(DECIMAL(10,2), unit_cost) < 0
    OR TRY_CONVERT(DECIMAL(10,2), unit_price) < 0;

-- 7.2 - checking for duplicate primary keys
SELECT
    product_ID,
    COUNT(*) AS duplicate_count
FROM dbo.Staging_Products
GROUP BY product_ID
HAVING COUNT(*) > 1;

-- 7.3 - checking for missing required values
SELECT *
FROM dbo.Staging_Products
WHERE
    NULLIF(TRIM(product_ID), '') IS NULL
    OR NULLIF(TRIM(product_name), '') IS NULL
    OR NULLIF(TRIM(category), '') IS NULL
    OR NULLIF(TRIM(unit_cost), '') IS NULL
    OR NULLIF(TRIM(unit_price), '') IS NULL
    OR NULLIF(
        TRIM(REPLACE(vendor_ID, CHAR(13), '')), ''
    ) IS NULL;

-- 7.4 - validating column lengths
SELECT
    product_ID,
    product_name,
    category,
    vendor_ID
FROM dbo.Staging_Products
WHERE
    DATALENGTH(product_ID) > 10
    OR DATALENGTH(product_name) > 150
    OR DATALENGTH(category) > 100
    OR DATALENGTH(
        REPLACE(vendor_ID, CHAR(13), '')
    ) > 10;

-- 7.5 - reviewing product pricing and profitability
-- this does not HAVE to return zero records because this is could mean clearence sales, incorrect product pricing, etc..
SELECT
    product_ID,
    product_name,
    TRY_CONVERT(DECIMAL(10,2), unit_cost)
        AS unit_cost,
    TRY_CONVERT(DECIMAL(10,2), unit_price)
        AS unit_price,

    TRY_CONVERT(DECIMAL(10,2), unit_price)
        - TRY_CONVERT(DECIMAL(10,2), unit_cost)
        AS unit_profit

FROM dbo.Staging_Products

WHERE
    TRY_CONVERT(DECIMAL(10,2), unit_price)
    < TRY_CONVERT(DECIMAL(10,2), unit_cost)

ORDER BY unit_profit ASC;

-- 7.6 - verifying the destination table is empty
SELECT COUNT(*) AS existing_products
FROM dbo.Products;


-- Inserting the validated data using a database transaction
-- a transaction allos you to treat multiple operations as a single unit of work and reverse the insertion if an error occurs.
SET XACT_ABORT ON;

BEGIN TRY

    BEGIN TRANSACTION;

    IF EXISTS (SELECT 1 FROM dbo.Products)
        THROW 50001, 'Products table is not empty.', 1;

    INSERT INTO dbo.Products (
        product_ID,
        product_name,
        category,
        unit_cost,
        unit_price,
        vendor_ID
    )
    SELECT
        product_ID,
        product_name,
        category,
        CONVERT(DECIMAL(10,2), unit_cost),
        CONVERT(DECIMAL(10,2), unit_price),
        REPLACE(vendor_ID, CHAR(13), '')
    FROM dbo.Staging_Products;

    IF (SELECT COUNT(*) FROM dbo.Products) <> 500
        THROW 50002, 'Unexpected product count.', 1;

    COMMIT TRANSACTION;

    PRINT 'Products import completed successfully.';

END TRY

BEGIN CATCH

    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    THROW;

END CATCH;

-- Post import validating
-- reconciling record counts
SELECT
    (SELECT COUNT(*)
     FROM dbo.Staging_Products) AS staging_count,

    (SELECT COUNT(*)
     FROM dbo.Products) AS destination_count,

    (SELECT COUNT(*)
     FROM dbo.Staging_Products)
    -
    (SELECT COUNT(*)
     FROM dbo.Products) AS record_difference;

-- verifying final foreign key relationships
SELECT
    COUNT(*) AS total_products,
    COUNT(v.vendor_ID) AS matched_products,
    COUNT(*) - COUNT(v.vendor_ID)
        AS unmatched_products

FROM dbo.Products AS p

LEFT JOIN dbo.Vendors AS v
    ON p.vendor_ID = v.vendor_ID;

-- verifying that no more carriage returns remain
SELECT COUNT(*) AS remaining_carriage_returns
FROM dbo.Products
WHERE CHARINDEX(CHAR(13), vendor_ID) > 0;

USE Industrial_Distribution;
GO

-- Step 8.2: Import validated product records

SET XACT_ABORT ON;

BEGIN TRY

    BEGIN TRANSACTION;

    -- Ensure destination table is empty
    IF EXISTS (SELECT 1 FROM dbo.Products)
        THROW 50001, 'Products table is not empty.', 1;

    -- Ensure staging record count is correct
    IF (SELECT COUNT(*) FROM dbo.Staging_Products) <> 500
        THROW 50002, 'Unexpected staging record count.', 1;

    -- Insert cleaned and validated records
    INSERT INTO dbo.Products (
        product_ID,
        product_name,
        category,
        unit_cost,
        unit_price,
        vendor_ID
    )
    SELECT
        product_ID,
        product_name,
        category,
        CONVERT(DECIMAL(10,2), unit_cost),
        CONVERT(DECIMAL(10,2), unit_price),
        REPLACE(vendor_ID, CHAR(13), '')
    FROM dbo.Staging_Products;

    -- Verify destination record count
    IF (SELECT COUNT(*) FROM dbo.Products) <> 500
        THROW 50003, 'Unexpected destination record count.', 1;

    -- Save the changes
    COMMIT TRANSACTION;

    PRINT 'Products import completed successfully.';

END TRY

BEGIN CATCH

    -- Reverse changes if an error occurs
    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    THROW;

END CATCH;

USE Industrial_Distribution;
GO

SELECT
    @@SERVERNAME AS server_name,
    DB_NAME() AS database_name,
    @@TRANCOUNT AS active_transactions;

--

SELECT
    (SELECT COUNT(*)
     FROM dbo.Staging_Products) AS staging_count,

    (SELECT COUNT(*)
     FROM dbo.Products) AS destination_count;

--

SELECT TOP (10)
    product_ID,
    product_name,
    category,
    unit_cost,
    unit_price,
    vendor_ID,
    LEN(vendor_ID) AS vendor_ID_length,
    DATALENGTH(vendor_ID) AS vendor_ID_bytes
FROM dbo.Products
ORDER BY product_ID;

--

SELECT
    COUNT(*) AS total_products,
    COUNT(v.vendor_ID) AS matched_products,
    COUNT(*) - COUNT(v.vendor_ID)
        AS unmatched_products
FROM dbo.Products AS p
LEFT JOIN dbo.Vendors AS v
    ON p.vendor_ID = v.vendor_ID;

--

SELECT COUNT(*) AS remaining_carriage_returns
FROM dbo.Products
WHERE CHARINDEX(CHAR(13), vendor_ID) > 0;

--

SELECT
    product_ID,
    product_name,
    category,
    CONVERT(DECIMAL(10,2), unit_cost),
    CONVERT(DECIMAL(10,2), unit_price),
    REPLACE(vendor_ID, CHAR(13), '')
FROM dbo.Staging_Products

EXCEPT

SELECT
    product_ID,
    product_name,
    category,
    unit_cost,
    unit_price,
    vendor_ID
FROM dbo.Products;

--

SELECT
    product_ID,
    product_name,
    category,
    unit_cost,
    unit_price,
    vendor_ID
FROM dbo.Products

EXCEPT

SELECT
    product_ID,
    product_name,
    category,
    CONVERT(DECIMAL(10,2), unit_cost),
    CONVERT(DECIMAL(10,2), unit_price),
    REPLACE(vendor_ID, CHAR(13), '')
FROM dbo.Staging_Products;

--

-- Final monetary reconciliation

SELECT
    'Staging' AS data_source,
    COUNT(*) AS product_count,
    SUM(CONVERT(DECIMAL(10,2), unit_cost))
        AS total_unit_cost,
    SUM(CONVERT(DECIMAL(10,2), unit_price))
        AS total_unit_price
FROM dbo.Staging_Products

UNION ALL

SELECT
    'Destination',
    COUNT(*),
    SUM(unit_cost),
    SUM(unit_price)
FROM dbo.Products;