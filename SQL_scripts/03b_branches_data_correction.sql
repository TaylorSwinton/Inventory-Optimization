USE Industrial_Distribution;
GO

-- Getting rid of carrier returns on the branch table

-- Isolate the affected columns 
SELECT
	COUNT(*) AS total_branches,

	SUM(CASE
		WHEN CHARINDEX(CHAR(13), branch_ID) > 0
		THEN 1 ELSE 0
		END) AS affected_branch_IDs,

	SUM(CASE
		WHEN CHARINDEX(CHAR(13), branch_name) > 0
		THEN 1 ELSE 0
		END) AS affected_branch_names,

	SUM(CASE
		WHEN CHARINDEX(CHAR(13), region) > 0
		THEN 1 ELSE 0
		END) AS affected_regions

FROM dbo.Branches;

-- Preview the correction of the data (non permanent removal of carriage returns)
SELECT
	branch_ID,
	branch_name,
	region AS orginal_region,

	REPLACE(region, CHAR(13), '')
		AS cleaned_region,

	DATALENGTH(region)
		AS original_bytes,

	DATALENGTH(REPLACE(region, CHAR(13), ''))
		AS cleaned_bytes,

	CONVERT(
		VARBINARY(100),
		REPLACE(region, CHAR(13), '')
	) AS cleaned_hex_value

FROM dbo.Branches
ORDER BY branch_ID;

-- Creating a backup of the existing records
SELECT *
INTO dbo.Backup_Branches_PreCorrection -- creates a new table and copies the selected records into it
FROM dbo.Branches;

-- Verify the back up exists
SELECT COUNT(*) AS backup_record_count
FROM dbo.Backup_Branches_PreCorrection;

-- Correcting the issue
SET XACT_ABORT ON;

BEGIN TRY

    BEGIN TRANSACTION;

    IF (SELECT COUNT(*) FROM dbo.Branches) <> 15
        THROW 50010, 'Unexpected branch count.', 1;

    IF (
        SELECT COUNT(*)
        FROM dbo.Branches
        WHERE CHARINDEX(CHAR(13), region) > 0
    ) <> 15
        THROW 50011, 'Unexpected affected branch count.', 1;

    UPDATE dbo.Branches
    SET region = REPLACE(region, CHAR(13), '')
    WHERE CHARINDEX(CHAR(13), region) > 0;

    IF EXISTS (
        SELECT 1
        FROM dbo.Branches
        WHERE CHARINDEX(CHAR(13), region) > 0
           OR NULLIF(TRIM(region), '') IS NULL
    )
        THROW 50012, 'Region correction failed.', 1;

    COMMIT TRANSACTION;

    PRINT 'Branches correction completed successfully.';

END TRY

BEGIN CATCH

    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    THROW;

END CATCH;

-- Validating the corrected Branches table
SELECT 
	COUNT(*) AS total_branches,
	SUM(CASE
		WHEN CHARINDEX(CHAR(13), branch_ID) > 0
			OR CHARINDEX(CHAR(13), branch_name) > 0
			OR CHARINDEX(CHAR(13), region) > 0
		THEN 1 ELSE 0
	END) AS affected_records
FROM dbo.Branches;

-- Compare to our previously backed up data
SELECT
	branch_ID,
	branch_name,
	REPLACE(region, CHAR(13), '')
FROM dbo.Backup_Branches_PreCorrection

EXCEPT
	
SELECT
	branch_ID,
	branch_name,
	region
FROM dbo.Branches

-- review the distribution of branches by region
SELECT
	region,
	COUNT(*) AS total_branches
FROM dbo.Branches
GROUP BY region
ORDER BY total_branches DESC;


-- Final testing

-- Providing a direct before and after comparision of the correction
SELECT
    b.branch_ID,
    b.branch_name,

    b.region AS original_region,
    c.region AS corrected_region,

    DATALENGTH(b.region) AS original_bytes,
    DATALENGTH(c.region) AS corrected_bytes,

    DATALENGTH(b.region)
        - DATALENGTH(c.region) AS bytes_removed,

    CASE
        WHEN CONVERT(VARBINARY(100), c.region) =
             CONVERT(VARBINARY(100),
                 REPLACE(b.region, CHAR(13), ''))
        THEN 'Passed'
        ELSE 'Failed'
    END AS correction_status

FROM dbo.Backup_Branches_PreCorrection AS b

INNER JOIN dbo.Branches AS c
    ON b.branch_ID = c.branch_ID

ORDER BY b.branch_ID;

-- Checking that no meaning data was lost or unintentionally changed during the correction

SELECT
    'Forward reconciliation' AS validation_metric,
    COUNT(*) AS record_differences
FROM (
    SELECT
        branch_ID,
        branch_name,
        REPLACE(region, CHAR(13), '') AS region
    FROM dbo.Backup_Branches_PreCorrection

    EXCEPT

    SELECT
        branch_ID,
        branch_name,
        region
    FROM dbo.Branches
) AS forward_comparison

UNION ALL

SELECT
    'Reverse reconciliation',
    COUNT(*)
FROM (
    SELECT
        branch_ID,
        branch_name,
        region
    FROM dbo.Branches

    EXCEPT

    SELECT
        branch_ID,
        branch_name,
        REPLACE(region, CHAR(13), '')
    FROM dbo.Backup_Branches_PreCorrection
) AS reverse_comparison;

-- Establishing that the correction did not introduce new data quality issues

SELECT
    'Original record count' AS validation_metric,
    COUNT(*) AS actual_result,
    15 AS expected_result
FROM dbo.Backup_Branches_PreCorrection

UNION ALL

SELECT
    'Corrected record count',
    COUNT(*),
    15
FROM dbo.Branches

UNION ALL

SELECT
    'Original affected records',
    COUNT(*),
    15
FROM dbo.Backup_Branches_PreCorrection
WHERE CHARINDEX(CHAR(13), region) > 0

UNION ALL

SELECT
    'Remaining carriage returns',
    COUNT(*),
    0
FROM dbo.Branches
WHERE CHARINDEX(CHAR(13), branch_ID) > 0
   OR CHARINDEX(CHAR(13), branch_name) > 0
   OR CHARINDEX(CHAR(13), region) > 0

UNION ALL

SELECT
    'Duplicate branch IDs',
    COUNT(*),
    0
FROM (
    SELECT branch_ID
    FROM dbo.Branches
    GROUP BY branch_ID
    HAVING COUNT(*) > 1
) AS duplicates

UNION ALL

SELECT
    'Missing required values',
    COUNT(*),
    0
FROM dbo.Branches
WHERE NULLIF(TRIM(branch_ID), '') IS NULL
   OR NULLIF(TRIM(branch_name), '') IS NULL
   OR NULLIF(TRIM(region), '') IS NULL

UNION ALL

SELECT
    'Invalid branch ID lengths',
    COUNT(*),
    0
FROM dbo.Branches
WHERE DATALENGTH(branch_ID) <> 7;