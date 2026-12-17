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


