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