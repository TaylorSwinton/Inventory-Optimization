-- Project: Industrial Distribution Sales Performance Analysis
-- Purpose: Create the project database

USE master;
GO

CREATE DATABASE	Industrial_Distribution;
GO

Select name
FROM sys.databases
WHERE name = 'Industrial_Distribution';