USE Industrial_Distribution;
GO

SELECT
	@@SERVERNAME AS server_name,
	DB_NAME() AS database_name,
	@@TRANCOUNT AS active_transactions;


-- Verifying the current regional classifications
SELECT
	region,
	COUNT(*) AS total_branches
FROM dbo.Branches
GROUP BY region
ORDER BY region;

-- Isolating the affected classifications
SELECT
	branch_ID,
	branch_name,
	region,
	LEN(region) AS character_length,
	DATALENGTH(region) AS byte_length,
	CONVERT(VARBINARY(100), region) AS hex_value
FROM dbo.Branches
WHERE region IN ('Southeast', 'South East')
ORDER BY branch_ID;

-- Previewing the standardization
SELECT
	branch_ID,
	branch_name,
	region AS original_region,

	CASE
		WHEN branch_ID = 'BRN-011'
		AND region = 'South East'
		THEN 'Southeast'
		ELSE region
	END AS standardized_region,

	CASE
		WHEN branch_ID = 'BRN-011'
		AND region = 'South East'
		THEN 'Change required'
		ELSE 'N0 change required'
	END AS transformation_status

FROM dbo.Branches
ORDER BY branch_ID;

-- Preview the resulting regional distribution
WITH Standardized_Branches AS (
	
	SELECT
		branch_ID,
		branch_name,

		CASE
			WHEN branch_ID = 'BRN-011'
			AND region = 'South East'
			THEN 'Southeast'
			ELSE region
		END AS region

		FROM dbo.Branches
)

SELECT
	region,
	COUNT(*) AS total_branches
FROM Standardized_Branches
GROUP BY region
ORDER BY region;

-- Preserving the current data
SELECT OBJECT_ID(
	'dbo.Backup_Branches_PreStandardization',
	'U'
) AS backup_table_ID;

SELECT *
INTO dbo.Backup_Branches_PreStandardization
FROM dbo.Branches;

SELECT
    COUNT(*) AS backup_record_count,
    COUNT(DISTINCT region) AS distinct_regions,

    SUM(
        CASE
            WHEN CHARINDEX(CHAR(13), region) > 0
            THEN 1
            ELSE 0
        END
    ) AS records_with_carriage_returns

FROM dbo.Backup_Branches_PreStandardization;

-- Executing the controlled standardization
SET XACT_ABORT ON;

BEGIN TRY

    BEGIN TRANSACTION;

    -- Verify total branch count
    IF (SELECT COUNT(*) FROM dbo.Branches) <> 15
        THROW 50020, 'Unexpected branch count.', 1;

    -- Verify the expected backup exists
    IF OBJECT_ID(
        'dbo.Backup_Branches_PreStandardization', 'U'
    ) IS NULL
        THROW 50021, 'Required backup is missing.', 1;

    -- Verify exactly one record requires correction
    IF (
        SELECT COUNT(*)
        FROM dbo.Branches
        WHERE region = 'South East'
    ) <> 1
        THROW 50022, 'Unexpected affected record count.', 1;

    -- Standardize the intended record
    UPDATE dbo.Branches
    SET region = 'Southeast'
    WHERE branch_ID = 'BRN-011'
      AND region = 'South East';

    -- Confirm exactly one record was updated
    IF @@ROWCOUNT <> 1
        THROW 50023, 'Unexpected number of updated records.', 1;

    -- Verify no original inconsistent values remain
    IF EXISTS (
        SELECT 1
        FROM dbo.Branches
        WHERE region = 'South East'
    )
        THROW 50024, 'Regional standardization failed.', 1;

    -- Verify total record count
    IF (SELECT COUNT(*) FROM dbo.Branches) <> 15
        THROW 50025, 'Record count reconciliation failed.', 1;

    -- Verify distinct regional classifications
    IF (
        SELECT COUNT(DISTINCT region)
        FROM dbo.Branches
    ) <> 5
        THROW 50026, 'Unexpected number of regions.', 1;

    COMMIT TRANSACTION;

    PRINT 'Regional standardization completed successfully.';

END TRY

BEGIN CATCH

    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    THROW;

END CATCH;

-- overall final data quality validation
SELECT
    'Original record count' AS validation_metric,
    COUNT(*) AS actual_result,
    15 AS expected_result
FROM dbo.Backup_Branches_PreStandardization

UNION ALL

SELECT
    'Standardized record count',
    COUNT(*),
    15
FROM dbo.Branches

UNION ALL

SELECT
    'Remaining inconsistent regions',
    COUNT(*),
    0
FROM dbo.Branches
WHERE region = 'South East'

UNION ALL

SELECT
    'Southeast branch count',
    COUNT(*),
    3
FROM dbo.Branches
WHERE region = 'Southeast'

UNION ALL

SELECT
    'Distinct regional classifications',
    COUNT(DISTINCT region),
    5
FROM dbo.Branches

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
   OR NULLIF(TRIM(region), '') IS NULL;

-- trying to establish that the standardization changed only the intended value
-- before and after comparison
SELECT
    b.branch_ID,
    b.branch_name,
    b.region AS original_region,
    c.region AS standardized_region,

    CASE
        WHEN CONVERT(VARBINARY(100), b.region) <>
             CONVERT(VARBINARY(100), c.region)
        THEN 'Modified'
        ELSE 'Unchanged'
    END AS record_status

FROM dbo.Backup_Branches_PreStandardization AS b

INNER JOIN dbo.Branches AS c
    ON b.branch_ID = c.branch_ID

ORDER BY b.branch_ID;

-- forward and reverse reconciliation
;WITH Expected_Branches AS (

    SELECT
        branch_ID,
        branch_name,

        CASE
            WHEN branch_ID = 'BRN-011'
             AND region = 'South East'
            THEN 'Southeast'
            ELSE region
        END AS region

    FROM dbo.Backup_Branches_PreStandardization

)

SELECT
    'Forward reconciliation' AS validation_metric,
    COUNT(*) AS record_differences
FROM (

    SELECT branch_ID, branch_name, region
    FROM Expected_Branches

    EXCEPT

    SELECT branch_ID, branch_name, region
    FROM dbo.Branches

) AS forward_comparison

UNION ALL

SELECT
    'Reverse reconciliation',
    COUNT(*)
FROM (

    SELECT branch_ID, branch_name, region
    FROM dbo.Branches

    EXCEPT

    SELECT branch_ID, branch_name, region
    FROM Expected_Branches

) AS reverse_comparison;

-- Final full validation
SELECT
    region,
    COUNT(*) AS total_branches,

    CAST(
        COUNT(*) * 100.0 /
        (SELECT COUNT(*) FROM dbo.Branches)
        AS DECIMAL(5,2)
    ) AS percentage_of_branches

FROM dbo.Branches
GROUP BY region
ORDER BY region;