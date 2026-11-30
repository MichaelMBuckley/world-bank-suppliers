USE [WorldBankVBI];
GO

/*
Project: WorldBankVBI
Script: 12_Create_Country_Reference.sql

Purpose:
Create a reference table containing distinct supplier
country codes and their associated country names.

Notes:
- Original staging data is preserved.
- No source records are modified.
- Country-name variations are retained for review.
*/

-- Create the reference schema if needed

IF SCHEMA_ID('ref') IS NULL
    EXEC('CREATE SCHEMA ref');
GO

-- Create country reference table
IF OBJECT_ID('ref.CountryReference', 'U') IS NULL
BEGIN
    CREATE TABLE [ref].[CountryReference]
    (
        CountryCode NVARCHAR(10) NOT NULL,
        CountryName NVARCHAR(200) NOT NULL,
        StandardizedCountryName NVARCHAR(200) NULL,
        ReviewStatus NVARCHAR(30) NOT NULL
            DEFAULT 'Pending Review',

        CONSTRAINT PK_CountryReference
            PRIMARY KEY (CountryCode, CountryName)
    );
END;
GO

-- Populate distinct country code/name combinations
INSERT INTO [ref].[CountryReference]
(
    CountryCode,
    CountryName
)
SELECT DISTINCT
    TRIM(Supplier_Country_Economy_Code),
    TRIM(Supplier_Country_Economy)
FROM
    [stg].[ContractAwards]
WHERE
    Supplier_Country_Economy_Code IS NOT NULL
    AND Supplier_Country_Economy IS NOT NULL
    AND TRIM(Supplier_Country_Economy_Code) <> ''
    AND TRIM(Supplier_Country_Economy) <> ''
    AND NOT EXISTS
    (
        SELECT 1
        FROM [ref].[CountryReference] AS R
        WHERE R.CountryCode =
            TRIM([stg].[ContractAwards].Supplier_Country_Economy_Code)
          AND R.CountryName =
            TRIM([stg].[ContractAwards].Supplier_Country_Economy)
    );
GO

-- Validate the reference table
SELECT
    COUNT(*) AS CountryCodeNameCombinations,
    COUNT(DISTINCT CountryCode) AS UniqueCountryCodes,
    COUNT(DISTINCT CountryName) AS UniqueCountryNames
FROM
    [ref].[CountryReference];
GO


-- Validate country reference coverage

SELECT
    COUNT(*) AS TotalStagingRecords,
    COUNT(r.CountryCode) AS MatchedRecords,
    COUNT(*) - COUNT(r.CountryCode) AS UnmatchedRecords
FROM
    [stg].[ContractAwards] AS s
LEFT JOIN
    [ref].[CountryReference] AS r
    ON TRIM(s.Supplier_Country_Economy_Code) = r.CountryCode
   AND TRIM(s.Supplier_Country_Economy) = r.CountryName;