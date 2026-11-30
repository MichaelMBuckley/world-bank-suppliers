USE [WorldBankVBI];
GO

/*
Project: WorldBankVBI
Script: 14_Create_Country_Dimension.sql

Purpose:
Create a standardized country dimension
for Power BI reporting.

Source:
ref.CountryReference

Notes:
- One row per standardized country code.
- Original source mappings are preserved.
- Unresolved country conflicts remain excluded
  from the standardized country dimension.
*/

-- Profile distinct standardized countries

SELECT
    StandardizedCountryCode,
    COUNT(*) AS SourceMappings,
    COUNT(DISTINCT StandardizedCountryName) AS NameVariations
FROM [ref].[CountryReference]
WHERE
    ReviewStatus = 'Standardized'
    AND StandardizedCountryCode IS NOT NULL
GROUP BY
    StandardizedCountryCode
ORDER BY
    StandardizedCountryCode;
GO


-- Investigate inconsistent US standardized country names

SELECT
    CountryCode,
    CountryName,
    StandardizedCountryCode,
    StandardizedCountryName,
    ReviewStatus
FROM [ref].[CountryReference]
WHERE StandardizedCountryCode = 'US'
ORDER BY CountryCode, CountryName;
GO


-- Normalize US standardized country names
-- Preserve original source country names

UPDATE [ref].[CountryReference]
SET
    StandardizedCountryName = 'United States'
WHERE
    StandardizedCountryCode = 'US'
    AND StandardizedCountryName <> 'United States';
GO

-- Validate corrected US mappings

SELECT
    CountryCode,
    CountryName,
    StandardizedCountryCode,
    StandardizedCountryName,
    ReviewStatus
FROM [ref].[CountryReference]
WHERE StandardizedCountryCode = 'US'
ORDER BY CountryName;
GO


-- Create standardized country dimension
-- One row per standardized reporting country

IF OBJECT_ID('dim.DimCountry', 'U') IS NULL
BEGIN
    CREATE TABLE [dim].[DimCountry]
    (
        CountryKey INT IDENTITY(1,1) NOT NULL
            PRIMARY KEY,

        CountryCode NVARCHAR(2) NOT NULL
            UNIQUE,

        CountryName NVARCHAR(200) NOT NULL
    );
END;
GO

-- Validate table structure

SELECT
    COLUMN_NAME,
    DATA_TYPE,
    CHARACTER_MAXIMUM_LENGTH,
    IS_NULLABLE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE
    TABLE_SCHEMA = 'dim'
    AND TABLE_NAME = 'DimCountry'
ORDER BY ORDINAL_POSITION;
GO


-- Populate standardized country dimension
-- One record per unique standardized country code

INSERT INTO [dim].[DimCountry]
(
    CountryCode,
    CountryName
)
SELECT
    StandardizedCountryCode,
    MAX(StandardizedCountryName)
FROM [ref].[CountryReference]
WHERE
    ReviewStatus = 'Standardized'
    AND StandardizedCountryCode IS NOT NULL
GROUP BY
    StandardizedCountryCode
HAVING
    COUNT(DISTINCT StandardizedCountryName) = 1;
GO

-- Validate country dimension

SELECT
    COUNT(*) AS TotalCountries,
    COUNT(DISTINCT CountryCode) AS UniqueCountryCodes,
    COUNT(DISTINCT CountryName) AS UniqueCountryNames
FROM [dim].[DimCountry];
GO


-- Validate country dimension coverage
-- Identify awards with unresolved country mappings

SELECT
    CASE
        WHEN d.CountryKey IS NOT NULL
            THEN 'Mapped'
        ELSE 'Unmapped'
    END AS MappingStatus,

    COUNT(*) AS AwardRecords,

    SUM(a.Contract_Award_Amount_USD)
        AS TotalAwardAmountUSD

FROM [stg].[ContractAwards] AS a

LEFT JOIN [ref].[CountryReference] AS r
    ON a.Supplier_Country_Economy_Code = r.CountryCode
   AND a.Supplier_Country_Economy = r.CountryName

LEFT JOIN [dim].[DimCountry] AS d
    ON r.StandardizedCountryCode = d.CountryCode

GROUP BY
    CASE
        WHEN d.CountryKey IS NOT NULL
            THEN 'Mapped'
        ELSE 'Unmapped'
    END;
GO


-- Add Unknown country member for unresolved mappings

IF NOT EXISTS
(
    SELECT 1
    FROM [dim].[DimCountry]
    WHERE CountryCode = 'XX'
)
BEGIN
    INSERT INTO [dim].[DimCountry]
    (
        CountryCode,
        CountryName
    )
    VALUES
    (
        'XX',
        'Unknown / Country Conflict'
    );
END;
GO

-- Validate Unknown country member

SELECT
    CountryKey,
    CountryCode,
    CountryName
FROM [dim].[DimCountry]
WHERE CountryCode = 'XX';
GO


-- Validate complete country-key mapping
-- Assign unresolved countries to Unknown member (156)

SELECT
    COALESCE(d.CountryKey, 156) AS CountryKey,
    COUNT(*) AS AwardRecords,
    SUM(a.Contract_Award_Amount_USD) AS TotalAwardAmountUSD
FROM [stg].[ContractAwards] AS a
LEFT JOIN [ref].[CountryReference] AS r
    ON a.Supplier_Country_Economy_Code = r.CountryCode
   AND a.Supplier_Country_Economy = r.CountryName
LEFT JOIN [dim].[DimCountry] AS d
    ON r.StandardizedCountryCode = d.CountryCode
GROUP BY
    COALESCE(d.CountryKey, 156)
ORDER BY
    AwardRecords DESC;
GO


-- Reconcile country dimension against staging data

SELECT
    COUNT(*) AS TotalAwardRecords,
    SUM(a.Contract_Award_Amount_USD) AS TotalAwardAmountUSD,
    COUNT(DISTINCT COALESCE(d.CountryKey, u.CountryKey))
        AS CountriesRepresented
FROM [stg].[ContractAwards] AS a

LEFT JOIN [ref].[CountryReference] AS r
    ON a.Supplier_Country_Economy_Code = r.CountryCode
   AND a.Supplier_Country_Economy = r.CountryName

LEFT JOIN [dim].[DimCountry] AS d
    ON r.StandardizedCountryCode = d.CountryCode

CROSS JOIN
(
    SELECT CountryKey
    FROM [dim].[DimCountry]
    WHERE CountryCode = 'XX'
) AS u;
GO