/*
    World Bank Supplier Procurement Analytics
    Script: 03_Create_Staging.sql
    Purpose:
        Create the cleaned staging layer from the raw contract-award data,
        remove exact duplicate source records, convert contract award
        amounts to a numeric data type, and validate the staged results.
*/

USE [WorldBankVBI];
GO

-- Create staging schema if it does not exist
IF SCHEMA_ID('stg') IS NULL
    EXEC('CREATE SCHEMA stg');
GO

-- Create cleaned staging table
-- SELECT DISTINCT removes exact duplicate records identified during
-- raw-data profiling while preserving otherwise distinct contract awards.
WITH CleanedData AS
(
    SELECT DISTINCT
        Award_Date,
        Quarter_and_Fiscal_Year,
        Commodity_Category,
        Contract_Description,
        WBG_Organization,
        Selection_Number,
        Supplier,
        Supplier_Country_Economy,
        Supplier_Country_Economy_Code,

        TRY_CONVERT(
            DECIMAL(19,2),
            NULLIF(TRIM(Contract_Award_Amount_USD), '')
        ) AS Contract_Award_Amount_USD,

        Fund_Source,
        VPU_description,
        Contract_awarded_Calendar_year

    FROM
        [raw].[ContractAwards]
)

SELECT *
INTO [stg].[ContractAwards]
FROM CleanedData;
GO


SELECT
    COUNT(*) AS TotalStagingRecords,
    COUNT(Contract_Award_Amount_USD) AS RecordsWithAwardAmount,
    SUM(Contract_Award_Amount_USD) AS TotalContractAwardsUSD
FROM
    [stg].[ContractAwards];
GO