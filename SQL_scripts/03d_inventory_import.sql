USE Industrial_Distribution;
GO

-- Confirming database connection
SELECT
	@@SERVERNAME AS server_name,
	DB_NAME() AS database_name,
	@@TRANCOUNT AS active_transactions;

-- Confirming parent table availability
SELECT
	'Products' AS table_name,
	COUNT(*) AS record_count
FROM dbo.Products

UNION ALL

SELECT
	'Branches',
	COUNT(*)
FROM dbo.Branches

-- Verifying the inventory destination table
SELECT COUNT(*) AS existing_inventory_records
FROM dbo.Inventory -- its 0 because we haven't imported anything yet but if there's no error then it exists

-- Checking for an existing staging table
SELECT OBJECT_ID(
	'dbo.Staging_Inventory',
	'U'
) AS staging_table_ID;

-- Checking destination table structure
EXEC sp_help 'dbo.Inventory';

-- Checking that all expected columns are present, composite primary, and foreign key reltionships.
SELECT
	kcu.CONSTRAINT_NAME,
	kcu.COLUMN_NAME,
	kcu.ORDINAL_POSITION
FROM INFORMATION_SCHEMA.TABLE_CONSTRAINTS AS tc

INNER JOIN INFORMATION_SCHEMA.KEY_COLUMN_USAGE AS kcu
    ON tc.CONSTRAINT_CATALOG = kcu.CONSTRAINT_CATALOG
   AND tc.CONSTRAINT_SCHEMA = kcu.CONSTRAINT_SCHEMA
   AND tc.CONSTRAINT_NAME = kcu.CONSTRAINT_NAME
   AND tc.TABLE_NAME = kcu.TABLE_NAME

WHERE tc.TABLE_SCHEMA = 'dbo'
  AND tc.TABLE_NAME = 'Inventory'
  AND tc.CONSTRAINT_TYPE = 'PRIMARY KEY'

ORDER BY kcu.ORDINAL_POSITION;

-- foreign key relationships check
SELECT
    fk.name AS foreign_key_name,
    OBJECT_NAME(fkc.parent_object_id)
        AS child_table,

    COL_NAME(
        fkc.parent_object_id,
        fkc.parent_column_id
    ) AS child_column,

    OBJECT_NAME(fkc.referenced_object_id)
        AS parent_table,

    COL_NAME(
        fkc.referenced_object_id,
        fkc.referenced_column_id
    ) AS parent_column,

    fk.is_disabled,
    fk.is_not_trusted

FROM sys.foreign_keys AS fk

INNER JOIN sys.foreign_key_columns AS fkc
    ON fk.object_id = fkc.constraint_object_id

WHERE fk.parent_object_id =
    OBJECT_ID('dbo.Inventory');

-- Creating an inventory staging table
-- Creating the staging table so that we can catch duplicate and invalid records that we can investigate
USE Industrial_Distribution;
GO

IF OBJECT_ID('dbo.Staging_Inventory', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.Staging_Inventory (
        
        product_ID VARCHAR(100) NULL,
        branch_ID VARCHAR(100) NULL,
        quantity_on_hand VARCHAR(100) NULL,
        reorder_point VARCHAR(100) NULL,
        safety_stock VARCHAR(100) NULL,
        last_updated VARCHAR(100) NULL
    );

    PRINT 'Inventory staging table created successfully.';
END
ELSE
BEGIN
    PRINT 'Inventory staging table already exists.';
END;
GO

-- Confirm that the table exists
SELECT OBJECT_ID(
    'dbo.Staging_Inventory', 'U'
) AS staging_table_ID;

-- Verify the column definitions
SELECT
    COLUMN_NAME,
    DATA_TYPE,
    CHARACTER_MAXIMUM_LENGTH,
    IS_NULLABLE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'dbo'
AND TABLE_NAME = 'Staging_Inventory'
ORDER BY ORDINAL_POSITION;

-- Confirm that the staging table is empty
SELECT COUNT(*) AS existing_staging_records
FROM dbo.Staging_Inventory

-- Import the Inventory CSV
USE Industrial_Distribution;
GO

SET XACT_ABORT ON;

BEGIN TRY
    BEGIN TRANSACTION;

    -- Prevent accidental repeated imports
    IF EXISTS (
        SELECT 1
        FROM dbo.Staging_Inventory
    )
        THROW 50030,
            'Inventory staging table is not empty.', 1;
     -- Import raw CSV records
     BULK INSERT dbo.Staging_Inventory

     FROM 'C:\Users\taylo\OneDrive\Desktop\Data_Analyst\Projects\Industrial_distribution_SQL_Analysis\Data\CSV_files\Inventory.csv'

         WITH (
        FORMAT = 'CSV',
        FIRSTROW = 2,
        FIELDTERMINATOR = ',',
        FIELDQUOTE = '"',
        ROWTERMINATOR = '0x0d0a',
        CODEPAGE = '65001',
        TABLOCK,
        MAXERRORS = 0
    );

    -- Verify expected source record count
    IF (
        SELECT COUNT(*)
        FROM dbo.Staging_Inventory
    ) <> 7091
        THROW 50031,
        'Unexpected Inventory staging record count.', 1;

    COMMIT TRANSACTION;

    PRINT 'Inventory staging import completed successfully.';

END TRY

BEGIN CATCH

    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    THROW;

END CATCH;

-- Check for hidden characters
SELECT

    COUNT(*) AS total_records,

    SUM(CASE
        WHEN CHARINDEX(CHAR(13), product_ID) > 0
        THEN 1 ELSE 0
    END) AS affected_product_IDs,

    SUM(CASE
        WHEN CHARINDEX(CHAR(13), branch_ID) > 0
        THEN 1 ELSE 0
    END) AS affected_branch_IDs,

    SUM(CASE
        WHEN CHARINDEX(CHAR(13), quantity_on_hand) > 0
        THEN 1 ELSE 0
    END) AS affected_quantities,

    SUM(CASE
        WHEN CHARINDEX(CHAR(13), reorder_point) > 0
        THEN 1 ELSE 0
    END) AS affected_reorder_points,

    SUM(CASE
        WHEN CHARINDEX(CHAR(13), safety_stock) > 0
        THEN 1 ELSE 0
    END) AS affected_safety_stock,

    SUM(CASE
        WHEN CHARINDEX(CHAR(13), last_updated) > 0
        THEN 1 ELSE 0
    END) AS affected_dates

FROM dbo.Staging_Inventory;

-- Inspecting the final column because of the date data type by byte level
SELECT TOP (10)

    product_ID,
    branch_ID,
    last_updated,

    LEN(last_updated) AS character_length,

    DATALENGTH(last_updated) AS byte_length,

    ASCII(RIGHT(last_updated, 1))
        AS last_character_code,

    CONVERT(VARBINARY(100), last_updated)
        AS hex_value

FROM dbo.Staging_Inventory
ORDER BY product_ID, branch_ID;