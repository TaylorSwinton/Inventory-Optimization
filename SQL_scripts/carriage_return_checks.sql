USE Industrial_Distribution;
GO

SELECT COUNT(*) AS branch_count
FROM dbo.Branches;

SELECT
	branch_ID,
	branch_name,
	region,
	LEN(branch_ID) AS ID_length,
	DATALENGTH(branch_ID) AS ID_bytes,
	ASCII(RIGHT(region,1)) AS region_last_character,
	CONVERT(VARBINARY(100), region) AS region_hex
FROM dbo.Branches
ORDER BY branch_ID;

-- checking to see if the carriage return issue also affected the Branches table
SELECT COUNT(*) AS affected_branch_records
FROM dbo.Branches
WHERE
	CHARINDEX(CHAR(13), branch_ID) > 0
	OR CHARINDEX(CHAR(13), branch_name) > 0
	OR CHARINDEX(CHAR(13), region) > 0;