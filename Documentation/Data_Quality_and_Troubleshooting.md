# Data Quality and Troubleshooting Log

## Issue 001: Product Import Foreign Key Violation
Date: 12/16/2026
Status: Resolved
Error: SQL Server Msg 547 - Foreign Key constraint violation.

### Problem:
The original Products import failed because the imported vendor identifiers did not match the corresponding primary keys in the Vendors table.

### Root Cause:
All 500 product vendor identifiers in the staging table contained a trailing carriage return (ASCII 13, hexadecimal 0D), increasing their length from seven to eight bytes.

The likely cause was a mismatch between the CSV line endings and the configured BULK INSERT row terminator.

### Resolution:
- Created a staging table to preserve the original imported data.
- Examined character lengths, ASCII codes, and hexadecimal representations.
- Verified the formatting of the 30 parent vendor identifiers.
- Removed carriage returns using REPLACE(vandor_ID, CHAR(13),").
- Validated corrected relationships using LEFT JOIN, CTES, and NOT EXISTS.
- Validated monetary values, primary key uniqueness, required fields, and column lengths.
= Verified that the destination table contained all 500 transformed records.

## Issue 002: Attempted Repeated Product Import
Date: 12/16/2026
Status: Resolved
Error: SQL Server Msg 50001 - Products table is not empty.

### Problem:
A subsequent execution of the Products import transaction was stopped because the destination table already contained records.

### Root Cause:
The import script included a defensive IF EXISTS condition designed to prevent repeated imports into a populated destination table.

### Resolution:
- Investigated the existing destination records without deleting or modifying any data.
- Confirmed that all 500 records were already present and matched the transformed staging dataset through bidirectional EXCEPT comparisons.
- No additional insertion or data modification was necessary.

## Issue 003: Hidden Carriage Returns in Branch Region Values
Date: 12/16/2026
Status: Resolved
Affected table: dbo.Branches
Affected column: region

### Problem: 
While preparing and validating the Inventory table import process, the Branches table was inspected to determine where the carriage return issue previously identified in the Products table had affected additional datasets.

Although all 15 branch records were successfully imported, validation tests found that all records contained unwanted carriage returns in the region coloumn. This occurance do not trigger an error because the region column is not a primary or foreign key and did not violate the columns defined data type.

### Root Cause:
The likely cause was the original import procedure, BULK INSERT, used ROWTERMINATOR = '0x0a', which recognizes the line feed character but may leave the preceding carriage return attached to the final column.

### Resolution:
- Investigated the affected columns within the Branches table
- Previewed corrected region values using REPLACE(region, CHAR(13), "")
- Kept the original branch records in a backup branch database
- Removed unwanted carriage returns from the region values
- Performed comprehensive post-correction data quality validation
- Compared corrected records against the transformed backup.
- Reviewed all 15 individual before and after transformations
- Evaluated regional branch distributions for future use and any other consistency issues

## Issue 004: Inconsistent Region Classifications
Date: 12/16/2026
Status: Resolved
Affected table: dbo.Branches
Affected column: region

### Problem:
SQL Server treated two regional classifications as seperate categories when using GROUP BY operations when they were supposed to be the same geographic region.

### Root Cause:
The inconsiststency originated in the exisiting data set and was present before the carriage return correction. The two branches used South East and Southeast, the inconsistent naming resulted in six regional classifications instead of the intended five. In order to match the existing naming of regions the region Southeast was choosen to represent these branches.

### Resolution:
- Investigated the existing regional classifications using GROUP BY and COUNT().
- Identified BRN-011 as the affected record.
- Developed a conditional transformation using a CASE expression.
- Preserved the pre-standardization dataset in dbo.Backup_Branches_PreStandardization.
- Established a controlled UPDATE procedure with transaction management and defensive validation.
- Verified that BRN-011 contained the standardized value Southeast.
- Compared the standardized dataset against the pre-standardization backup.
- Completed comprehensive data quality validation
- Verified the final regional distribution.