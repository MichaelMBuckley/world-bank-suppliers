/*
    World Bank Supplier Procurement Analytics
    Script: 02_Raw_Data_Profiling.sql
    Purpose:
        Profile raw contract-award data for completeness,
        numeric validity, disclosed value, record grain,
        and duplicate records.
*/

USE [WorldBankVBI];
GO

SELECT
    COUNT(*) AS TotalRecords,
    COUNT(NULLIF(TRIM(Contract_Award_Amount_USD), ''))
        AS RecordsWithAwardAmount,
    COUNT(*) -
    COUNT(NULLIF(TRIM(Contract_Award_Amount_USD), ''))
        AS RecordsMissingAwardAmount
FROM
    [raw].[ContractAwards];
GO


SELECT
    COUNT(*) AS InvalidAwardAmounts
FROM
    [raw].[ContractAwards]
WHERE
    NULLIF(TRIM(Contract_Award_Amount_USD), '') IS NOT NULL
    AND TRY_CONVERT(
        DECIMAL(19,2),
        TRIM(Contract_Award_Amount_USD)
    ) IS NULL;
GO


SELECT
    SUM(
        TRY_CONVERT(
            DECIMAL(19,2),
            NULLIF(TRIM(Contract_Award_Amount_USD), '')
        )
    ) AS TotalContractAwardsUSD
FROM
    [raw].[ContractAwards];
GO


WITH DuplicateCheck AS
(
    SELECT
        *,
        ROW_NUMBER() OVER (
            PARTITION BY
                Award_Date,
                Selection_Number,
                Supplier,
                Contract_Description,
                Contract_Award_Amount_USD
            ORDER BY (SELECT NULL)
        ) AS DuplicateRank
    FROM [raw].[ContractAwards]
)
SELECT *
FROM DuplicateCheck
WHERE DuplicateRank > 1;
GO


-- Investigate a specific selection number identified during duplicate profiling.
-- Used to distinguish legitimate repeated selection numbers from exact duplicates.

SELECT *
FROM [raw].[ContractAwards]
WHERE Selection_Number = '1263308'
ORDER BY Award_Date;
GO


WITH DuplicateCheck AS
(
    SELECT
        *,
        COUNT(*) OVER (
            PARTITION BY
                Award_Date,
                Selection_Number,
                Supplier
        ) AS DuplicateCount
    FROM [raw].[ContractAwards]
)
SELECT *
FROM DuplicateCheck
WHERE DuplicateCount > 1
ORDER BY
    Award_Date,
    Selection_Number,
    Supplier;
GO


-- Identify exact duplicate records across all 13 source columns

WITH DuplicateCheck AS
(
    SELECT
        *,
        COUNT(*) OVER (
            PARTITION BY
                Award_Date,
                Quarter_and_Fiscal_Year,
                Commodity_Category,
                Contract_Description,
                WBG_Organization,
                Selection_Number,
                Supplier,
                Supplier_Country_Economy,
                Supplier_Country_Economy_Code,
                Contract_Award_Amount_USD,
                Fund_Source,
                VPU_description,
                Contract_awarded_Calendar_year
        ) AS DuplicateCount
    FROM
        [raw].[ContractAwards]
)

SELECT
    *
FROM
    DuplicateCheck
WHERE
    DuplicateCount > 1
ORDER BY
    Award_Date,
    Selection_Number,
    Supplier;
GO