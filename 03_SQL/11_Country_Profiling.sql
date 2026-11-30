USE [WorldBankVBI];
GO

/*
Project: WorldBankVBI
Script: 11_Country_Profiling.sql

Purpose:
Investigate country-code and country-name consistency
before creating DimCountry.

Notes:
- Country codes are candidate business keys.
- Country names may contain spelling variations.
- No staging data is modified.
*/

SELECT
    Supplier_Country_Economy_Code AS CountryCode,
    COUNT(DISTINCT Supplier_Country_Economy)
        AS UniqueCountryNames,
    COUNT(*) AS AwardRecords,
    SUM(Contract_Award_Amount_USD)
        AS TotalAwardAmountUSD
FROM
    [stg].[ContractAwards]
GROUP BY
    Supplier_Country_Economy_Code
HAVING
    COUNT(DISTINCT Supplier_Country_Economy) > 1
ORDER BY
    UniqueCountryNames DESC,
    AwardRecords DESC;
GO


SELECT
    Supplier_Country_Economy_Code AS CountryCode,
    Supplier_Country_Economy AS CountryName,
    COUNT(*) AS AwardRecords
FROM
    [stg].[ContractAwards]
WHERE
    Supplier_Country_Economy_Code IN
    (
        'AE', 'VN', 'KR', 'ZR', 'US',
        'ZA', 'DK', 'TR', 'AT', 'MX'
    )
GROUP BY
    Supplier_Country_Economy_Code,
    Supplier_Country_Economy
ORDER BY
    CountryCode,
    AwardRecords DESC;
GO


SELECT
    Award_Date,
    Supplier,
    Supplier_Country_Economy,
    Supplier_Country_Economy_Code,
    Selection_Number,
    Contract_Description,
    Contract_Award_Amount_USD
FROM
    [stg].[ContractAwards]
WHERE
       (Supplier_Country_Economy_Code = 'AT'
        AND Supplier_Country_Economy = 'USA')

    OR (Supplier_Country_Economy_Code = 'DK'
        AND Supplier_Country_Economy = 'USA')

    OR (Supplier_Country_Economy_Code = 'MX'
        AND Supplier_Country_Economy = 'Myanmar')

    OR (Supplier_Country_Economy_Code = 'VN'
        AND Supplier_Country_Economy = 'USA')

    OR (Supplier_Country_Economy_Code = 'ZA'
        AND Supplier_Country_Economy = 'USA')
ORDER BY
    Supplier_Country_Economy_Code,
    Supplier;