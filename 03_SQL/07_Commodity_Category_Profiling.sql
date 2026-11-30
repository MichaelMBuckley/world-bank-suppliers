/*
Project: WorldBankVBI
Script: 07_Commodity_Category_Profiling.sql

Purpose:
Investigate commodity-category naming inconsistencies,
historical classifications, and reporting-group mappings.

Findings:
- 45 distinct source commodity categories.
- Three consulting classifications can be grouped
  under Consulting Services for analytical reporting.
- CONTRACT CONSULTING appears only in 2014.
- Several category names contain abbreviations or
  alternative spellings requiring standardization.

Notes:
- Original World Bank classifications will be preserved.
- Proposed mappings are analytical classifications,
  not official World Bank category definitions.
- No staging records are modified.
*/

USE [WorldBankVBI];
GO

SELECT
    Commodity_Category,
    COUNT(*) AS AwardRecords,
    COUNT(Contract_Award_Amount_USD) AS RecordsWithAmount,
    SUM(Contract_Award_Amount_USD) AS TotalAwardAmountUSD
FROM
    [stg].[ContractAwards]
WHERE
       Commodity_Category LIKE '%CONSULT%'
    OR Commodity_Category LIKE '%INFORMATION TECH%'
    OR Commodity_Category LIKE '%MISC%'
    OR Commodity_Category LIKE '%CATERED%'
    OR Commodity_Category LIKE '%EXTERNAL EVENT%'
GROUP BY
    Commodity_Category
ORDER BY
    Commodity_Category;
GO


SELECT TOP (10)
    Commodity_Category,
    Contract_Description,
    Supplier,
    Contract_Award_Amount_USD
FROM
    [stg].[ContractAwards]
WHERE
    Commodity_Category IN
    (
        'CONTRACT CONSULTANTS',
        'CONTRACT CONSULTING'
    )
ORDER BY
    Commodity_Category,
    Award_Date DESC;
GO


WITH ConsultingSamples AS
(
    SELECT
        Commodity_Category,
        Award_Date,
        Contract_Description,
        Supplier,
        Contract_Award_Amount_USD,

        ROW_NUMBER() OVER
        (
            PARTITION BY Commodity_Category
            ORDER BY Award_Date DESC, Selection_Number
        ) AS RowNum

    FROM
        [stg].[ContractAwards]

    WHERE
        Commodity_Category IN
        (
            'CONTRACT CONSULTANTS',
            'CONTRACT CONSULTING'
        )
)

SELECT
    Commodity_Category,
    Award_Date,
    Contract_Description,
    Supplier,
    Contract_Award_Amount_USD

FROM
    ConsultingSamples

WHERE
    RowNum <= 5

ORDER BY
    Commodity_Category,
    Award_Date DESC;
GO


SELECT
    YEAR(Award_Date) AS AwardYear,
    Commodity_Category,
    COUNT(*) AS AwardRecords
FROM
    [stg].[ContractAwards]
WHERE
    Commodity_Category IN
    (
        'CONTRACT CONSULTANTS',
        'CONTRACT CONSULTING'
    )
GROUP BY
    YEAR(Award_Date),
    Commodity_Category
ORDER BY
    AwardYear,
    Commodity_Category;
GO


SELECT
    YEAR(Award_Date) AS AwardYear,
    COUNT(*) AS AwardRecords,
    SUM(Contract_Award_Amount_USD) AS TotalAwardAmountUSD
FROM
    [stg].[ContractAwards]
WHERE
    Commodity_Category = 'CONSULTING'
GROUP BY
    YEAR(Award_Date)
ORDER BY
    AwardYear;
GO


SELECT TOP (15)
    Award_Date,
    Commodity_Category,
    Contract_Description,
    Supplier,
    Contract_Award_Amount_USD
FROM
    [stg].[ContractAwards]
WHERE
    Commodity_Category = 'CONSULTING'
ORDER BY
    Award_Date DESC;
GO