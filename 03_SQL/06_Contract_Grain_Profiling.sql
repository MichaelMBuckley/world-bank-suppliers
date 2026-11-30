/*
Project: WorldBankVBI
Script: 06_Contract_Grain_Profiling.sql

Purpose:
Investigate contract-award granularity, repeated selection
numbers, supplier diversity, and missing award amounts.

Findings:
Total award entries:            4,798
Distinct selection numbers:     4,330
Repeated selection identifiers:   183
Distinct supplier names:        3,021
Distinct supplier country codes:  171
Missing award amounts:            499

Notes:
- Selection_Number is not a unique contract identifier.
- Multiple suppliers may share one procurement selection.
- Missing award amounts must not be interpreted as zero.
- Commodity category labels require further assessment.
- No source or staging data is modified.
*/

USE [WorldBankVBI];
GO

SELECT
    COUNT(*) AS TotalRecords,
    COUNT(DISTINCT Selection_Number) AS UniqueSelectionNumbers,
    COUNT(*) - COUNT(DISTINCT Selection_Number)
        AS AdditionalRecordsBeyondUniqueSelections,
    COUNT(DISTINCT Supplier) AS UniqueSuppliers,
    COUNT(DISTINCT Supplier_Country_Economy_Code)
        AS UniqueSupplierCountries
FROM
    [stg].[ContractAwards];
GO


WITH SelectionCounts AS
(
    SELECT
        Selection_Number,
        COUNT(*) AS RecordCount
    FROM
        [stg].[ContractAwards]
    GROUP BY
        Selection_Number
)

SELECT
    RecordCount,
    COUNT(*) AS NumberOfSelections,
    SUM(RecordCount) AS TotalAwardRecords
FROM
    SelectionCounts
GROUP BY
    RecordCount
ORDER BY
    RecordCount;
GO


SELECT TOP (15)
    Selection_Number,
    COUNT(*) AS RecordCount,
    COUNT(DISTINCT Supplier) AS UniqueSuppliers,
    COUNT(DISTINCT Award_Date) AS UniqueAwardDates,
    COUNT(DISTINCT Contract_Description) AS UniqueDescriptions,
    SUM(Contract_Award_Amount_USD) AS TotalAwardAmountUSD
FROM
    [stg].[ContractAwards]
GROUP BY
    Selection_Number
ORDER BY
    RecordCount DESC,
    Selection_Number;
GO


SELECT
    Award_Date,
    Selection_Number,
    Supplier,
    Contract_Description,
    Commodity_Category,
    Contract_Award_Amount_USD,
    WBG_Organization
FROM
    [stg].[ContractAwards]
WHERE
    Selection_Number = '18-0048'
ORDER BY
    Supplier;
GO


SELECT
    Commodity_Category,
    COUNT(*) AS TotalRecords,
    COUNT(Contract_Award_Amount_USD) AS RecordsWithAmount,
    COUNT(*) - COUNT(Contract_Award_Amount_USD)
        AS RecordsMissingAmount,
    CAST(
        100.0 *
        (COUNT(*) - COUNT(Contract_Award_Amount_USD))
        / NULLIF(COUNT(*), 0)
        AS DECIMAL(5,2)
    ) AS MissingAmountPct
FROM
    [stg].[ContractAwards]
GROUP BY
    Commodity_Category
ORDER BY
    RecordsMissingAmount DESC;
GO