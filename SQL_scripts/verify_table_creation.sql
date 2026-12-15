USE Industrial_Distribution;
GO

-- Verifying all tables needed exist
SELECT
	TABLE_SCHEMA,
	TABLE_NAME
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_TYPE = 'BASE TABLE'
ORDER BY TABLE_NAME;

-- Verifying all primary keys
SELECT
	TABLE_NAME,
	CONSTRAINT_NAME,
	CONSTRAINT_TYPE
FROM INFORMATION_SCHEMA.TABLE_CONSTRAINTS
WHERE CONSTRAINT_TYPE = 'PRIMARY KEY'
ORDER BY TABLE_NAME;

-- Verifying all foreign keys
SELECT
	OBJECT_NAME(parent_object_id) AS child_table,
	name AS foreign_key_name,
	OBJECT_NAME(referenced_object_id) AS parent_table

FROM sys.foreign_keys
ORDER BY child_table;
