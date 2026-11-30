/*
Project: WorldBankVBI
Script: 09_Supplier_Profiling.sql

Purpose:
Investigate supplier uniqueness, country assignments,
and data quality before creating DimSupplier.

Findings:
- Total award records: 4,798
- Distinct supplier names: 3,021
- Missing supplier names: 0
- Missing country codes: 0
- Some suppliers appear under multiple country codes.
- Country names have inconsistent spellings.

Design Decisions:
- Preserve original supplier names.
- Model supplier and country as separate dimensions.
- Do not automatically consolidate supplier identities.
- No staging records are modified.
*/

USE [WorldBankVBI];
GO

-- Identify suppliers associated with multiple country codes

SELECT
    Supplier,
    COUNT(*) AS AwardRecords,
    COUNT(DISTINCT Supplier_Country_Economy_Code)
        AS UniqueCountryCodes,
    COUNT(DISTINCT Supplier_Country_Economy)
        AS UniqueCountryNames,
    SUM(Contract_Award_Amount_USD)
        AS TotalAwardAmountUSD

FROM
    [stg].[ContractAwards]

WHERE
    Supplier IS NOT NULL

GROUP BY
    Supplier

HAVING
    COUNT(DISTINCT Supplier_Country_Economy_Code) > 1
    OR COUNT(DISTINCT Supplier_Country_Economy) > 1

ORDER BY
    UniqueCountryCodes DESC,
    AwardRecords DESC;
GO


SELECT
    Supplier,
    Supplier_Country_Economy,
    Supplier_Country_Economy_Code,
    COUNT(*) AS AwardRecords
FROM
    [stg].[ContractAwards]
WHERE
    Supplier IN
    (
        'Ernst & Young LLP',
        'PricewaterhouseCoopers LLP',
        'Castalia Ltd',
        'Salience Consulting DMCC',
        'COWI AS',
        'COWI A/S'
    )
GROUP BY
    Supplier,
    Supplier_Country_Economy,
    Supplier_Country_Economy_Code
ORDER BY
    Supplier,
    AwardRecords DESC;
GO


SELECT
    COUNT(*) AS TotalRecords,

    SUM(
        CASE
            WHEN Supplier IS NULL
              OR TRIM(Supplier) = ''
            THEN 1 ELSE 0
        END
    ) AS MissingSupplierNames,

    COUNT(DISTINCT Supplier)
        AS UniqueSupplierNames,

    SUM(
        CASE
            WHEN Supplier_Country_Economy_Code IS NULL
              OR TRIM(Supplier_Country_Economy_Code) = ''
            THEN 1 ELSE 0
        END
    ) AS MissingCountryCodes

FROM
    [stg].[ContractAwards];
GO