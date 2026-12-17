-- Project: Industrial Distribution Sales Performance Analysis
-- Purpose: Import operational data from CSV files
-- Author: Taylor Swinton

USE Industrial_Distribution;
GO

BULK INSERT dbo.Vendors
FROM 'C:\Users\taylo\OneDrive\Desktop\Data_Analyst\Projects\Industrial_distribution_SQL_Analysis\Data\CSV_files\Vendors.csv'
WITH (
	FORMAT = 'CSV',
	FIRSTROW = 2,
	FIELDTERMINATOR = ',',
	FIELDQUOTE = '"', -- handles quoted csv files
	ROWTERMINATOR = '0X0a', -- identifies the end of a record
	CODEPAGE = '65001',   -- specifies utf-8 encoding 
	CHECK_CONSTRAINTS,
	TABLOCK
);
GO

-- Verify record count
SELECT COUNT(*) AS total_vendors
FROM dbo.Vendors;

-- Preview the first five records
SELECT TOP(5) *
FROM dbo.Vendors
ORDER BY vendor_ID;

-- Check for missing values
SELECT *
FROM dbo.Vendors
WHERE vendor_ID IS NULL
	OR vendor_name IS NULL
	OR standard_lead_time IS NULL;

-- Check for duplicate vendor IDs
SELECT 
	vendor_ID,
	COUNT(*) AS duplicate_count
FROM dbo.Vendors
GROUP BY vendor_ID
HAVING COUNT(*) > 1;

-- Check vendor lead times
SELECT
	MIN(standard_lead_time) AS minimum_lead_time,
	MAX(standard_lead_time) AS maximum_lead_time,
	AVG(CAST(standard_lead_time AS DECIMAL(10,2)))
		AS average_lead_time
FROM dbo.Vendors;

-- Importing Branch data

USE Industrial_Distribution;
GO

BULK INSERT dbo.Branches
FROM 'C:\Users\taylo\OneDrive\Desktop\Data_Analyst\Projects\Industrial_distribution_SQL_Analysis\Data\CSV_files\Branches.csv'
WITH (
	FORMAT = 'CSV',
	FIRSTROW = 2,
	FIELDTERMINATOR = ',',
	FIELDQUOTE = '"',
	ROWTERMINATOR = '0X0a',
	CODEPAGE = '65001',
	CHECK_CONSTRAINTS,
	TABLOCK
);
GO
-- Validating import of the 15 branches
SELECT COUNT(*) AS total_branches
FROM dbo.Branches;

-- Practice query "How many distribution branches operate in each geographic region?"
SELECT
	region,
	COUNT(*) AS branch_count
FROM dbo.Branches
GROUP BY region
ORDER BY branch_count DESC;

-- Importing product data

BULK INSERT dbo.Products
FROM 'C:\Users\taylo\OneDrive\Desktop\Data_Analyst\Projects\Industrial_distribution_SQL_Analysis\Data\CSV_files\Products.csv'
WITH (
	FORMAT = 'CSV',
	FIRSTROW = 2,
	FIELDTERMINATOR = ',',
	FIELDQUOTE = '"',
	ROWTERMINATOR = '0X0a',
	CODEPAGE = '65001',
	CHECK_CONSTRAINTS,
	TABLOCK
);
GO

USE Industrial_Distribution;
GO

SELECT
    vendor_ID,
    vendor_name,
    LEN(vendor_ID) AS character_length,
    DATALENGTH(vendor_ID) AS byte_length
FROM dbo.Vendors
ORDER BY vendor_ID;