/*
    World Bank Supplier Procurement Analytics
    Script: 01_Raw_Setup.sql
    Purpose:
        Establish the raw-data schema and verify that the
        source ContractAwards table has been loaded.
*/

USE [WorldBankVBI];
GO

IF SCHEMA_ID('raw') IS NULL
    EXEC('CREATE SCHEMA raw');
GO

SELECT
    COUNT(*) AS TotalRecords
FROM [raw].[ContractAwards];
GO