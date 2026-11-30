USE [WorldBankVBI];
GO

/*
Project: WorldBankVBI
Script: 13_Country_Standardization.sql

Purpose:
Review country-name variations and identify
exceptions before standardization.

Notes:
- Original staging data is preserved.
- No source records are modified.
- Standardized names will be assigned after review.
*/

-- Review remaining country-name variations

SELECT
    CountryCode,
    CountryName,
    ReviewStatus
FROM
    [ref].[CountryReference]
WHERE
    CountryCode IN
    (
        'BF', 'HK', 'LK', 'YF', 'BB',
        'CF', 'BA', 'HR', 'PG', 'LA'
    )
ORDER BY
    CountryCode,
    CountryName;
GO


-- Investigate additional country-code/name conflicts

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
       (Supplier_Country_Economy_Code = 'BB'
        AND Supplier_Country_Economy = 'Belize')

    OR (Supplier_Country_Economy_Code = 'HR'
        AND Supplier_Country_Economy = 'Hong Kong SAR')

    OR (Supplier_Country_Economy_Code = 'LA'
        AND Supplier_Country_Economy = 'USA')

    OR (Supplier_Country_Economy_Code = 'LK'
        AND Supplier_Country_Economy = 'USA')

    OR (Supplier_Country_Economy_Code = 'YF'
        AND Supplier_Country_Economy = 'USA')
ORDER BY
    Supplier_Country_Economy_Code,
    Supplier;
GO


-- Identify country names assigned to multiple codes

SELECT
    CountryName,
    COUNT(DISTINCT CountryCode) AS UniqueCountryCodes,
    STRING_AGG(CountryCode, ', ') AS CountryCodes
FROM
    [ref].[CountryReference]
GROUP BY
    CountryName
HAVING
    COUNT(DISTINCT CountryCode) > 1
ORDER BY
    UniqueCountryCodes DESC,
    CountryName;
GO


-- Investigate nonstandard and potentially conflicting codes

SELECT
    Supplier_Country_Economy_Code AS CountryCode,
    Supplier_Country_Economy AS CountryName,
    Supplier,
    COUNT(*) AS AwardRecords,
    SUM(Contract_Award_Amount_USD) AS TotalAwardAmountUSD
FROM
    [stg].[ContractAwards]
WHERE
    Supplier_Country_Economy_Code IN
    (
        'IR', 'IE',
        'KK', 'KZ',
        'BU', 'MM', 'MX',
        'YF',
        'UK', 'GB'
    )
GROUP BY
    Supplier_Country_Economy_Code,
    Supplier_Country_Economy,
    Supplier
ORDER BY
    CountryCode,
    AwardRecords DESC;
GO


-- Add standardized reporting country code

IF COL_LENGTH(
    'ref.CountryReference',
    'StandardizedCountryCode'
) IS NULL
BEGIN
    ALTER TABLE [ref].[CountryReference]
    ADD StandardizedCountryCode NVARCHAR(2) NULL;
END;
GO

-- Validate the new column

SELECT
    COLUMN_NAME,
    DATA_TYPE,
    CHARACTER_MAXIMUM_LENGTH
FROM
    INFORMATION_SCHEMA.COLUMNS
WHERE
    TABLE_SCHEMA = 'ref'
    AND TABLE_NAME = 'CountryReference'
ORDER BY
    ORDINAL_POSITION;
GO


-- Standardize verified country codes and names

UPDATE [ref].[CountryReference]
SET
    StandardizedCountryCode =
        CASE
            WHEN CountryCode IN ('GB', 'UK') THEN 'GB'
            WHEN CountryCode IN ('BU', 'MM') THEN 'MM'
            WHEN CountryCode IN ('CL', 'CHL') THEN 'CL'
            WHEN CountryCode IN ('CN', 'CHN') THEN 'CN'
            WHEN CountryCode IN ('JP', 'JPN') THEN 'JP'
            WHEN CountryCode IN ('PK', 'PAK') THEN 'PK'
            WHEN CountryCode IN ('PT', 'PRT') THEN 'PT'
            WHEN CountryCode IN ('SN', 'SEN') THEN 'SN'
            ELSE NULL
        END,
    StandardizedCountryName =
        CASE
            WHEN CountryCode IN ('GB', 'UK') THEN 'United Kingdom'
            WHEN CountryCode IN ('BU', 'MM') THEN 'Myanmar'
            WHEN CountryCode IN ('CL', 'CHL') THEN 'Chile'
            WHEN CountryCode IN ('CN', 'CHN') THEN 'China'
            WHEN CountryCode IN ('JP', 'JPN') THEN 'Japan'
            WHEN CountryCode IN ('PK', 'PAK') THEN 'Pakistan'
            WHEN CountryCode IN ('PT', 'PRT') THEN 'Portugal'
            WHEN CountryCode IN ('SN', 'SEN') THEN 'Senegal'
            ELSE NULL
        END,
    ReviewStatus = 'Standardized'
WHERE
    CountryCode IN
    (
        'GB', 'UK', 'BU', 'MM',
        'CL', 'CHL', 'CN', 'CHN',
        'JP', 'JPN', 'PK', 'PAK',
        'PT', 'PRT', 'SN', 'SEN'
    );
GO

-- Validate standardized mappings

SELECT
    CountryCode,
    CountryName,
    StandardizedCountryCode,
    StandardizedCountryName,
    ReviewStatus
FROM
    [ref].[CountryReference]
WHERE
    ReviewStatus = 'Standardized'
ORDER BY
    StandardizedCountryName,
    CountryCode;
GO


-- Profile remaining unmapped country codes

SELECT
    r.CountryCode,
    STRING_AGG(r.CountryName, ' | ') AS CountryNames,
    COUNT(DISTINCT r.CountryName) AS NameVariations,
    SUM(a.AwardRecords) AS AwardRecords
FROM [ref].[CountryReference] AS r
INNER JOIN
(
    SELECT
        Supplier_Country_Economy_Code AS CountryCode,
        Supplier_Country_Economy AS CountryName,
        COUNT(*) AS AwardRecords
    FROM [stg].[ContractAwards]
    GROUP BY
        Supplier_Country_Economy_Code,
        Supplier_Country_Economy
) AS a
    ON r.CountryCode = a.CountryCode
   AND r.CountryName = a.CountryName
WHERE r.StandardizedCountryCode IS NULL
GROUP BY r.CountryCode
ORDER BY AwardRecords DESC, r.CountryCode;
GO


-- Standardize straightforward country mappings
-- Exclude records with conflicting country names.

UPDATE r
SET
    StandardizedCountryCode = r.CountryCode,
    StandardizedCountryName = r.CountryName,
    ReviewStatus = 'Standardized'
FROM [ref].[CountryReference] AS r
WHERE
    r.StandardizedCountryCode IS NULL
    AND r.CountryCode IN
    (
        'US', 'IN', 'FR', 'NL', 'DE', 'ES',
        'BR', 'KE', 'CA', 'CH', 'IT', 'BE',
        'SG', 'ID', 'AU', 'NG', 'CO', 'NZ',
        'NO', 'BD', 'ET', 'PH', 'MA', 'TZ',
        'SE', 'UA', 'JO', 'TH', 'GH', 'GR',
        'UG', 'EG', 'TN', 'BG', 'MU', 'MW',
        'AF', 'AM', 'AR', 'NP', 'FI', 'LB',
        'RW', 'UZ', 'ML', 'PA', 'PE', 'PL',
        'RO', 'MY', 'SS', 'ZW'
    );
GO

-- Validate results

SELECT
    ReviewStatus,
    COUNT(*) AS CountryMappings
FROM [ref].[CountryReference]
GROUP BY ReviewStatus
ORDER BY ReviewStatus;
GO


-- Standardize verified country-name variations

UPDATE [ref].[CountryReference]
SET
    StandardizedCountryCode =
        CASE
            WHEN CountryCode = 'AE' THEN 'AE'
            WHEN CountryCode = 'BF' THEN 'BF'
            WHEN CountryCode = 'BA' THEN 'BA'
            WHEN CountryCode = 'CF' THEN 'CF'
            WHEN CountryCode = 'PG' THEN 'PG'
        END,
    StandardizedCountryName =
        CASE
            WHEN CountryCode = 'AE'
                THEN 'United Arab Emirates'
            WHEN CountryCode = 'BF'
                THEN 'Burkina Faso'
            WHEN CountryCode = 'BA'
                THEN 'Bosnia and Herzegovina'
            WHEN CountryCode = 'CF'
                THEN 'Central African Republic'
            WHEN CountryCode = 'PG'
                THEN 'Papua New Guinea'
        END,
    ReviewStatus = 'Standardized'
WHERE
    CountryCode IN ('AE', 'BF', 'BA', 'CF', 'PG')
    AND CountryName NOT IN ('USA');
GO

-- Validate updated mappings

SELECT
    CountryCode,
    CountryName,
    StandardizedCountryCode,
    StandardizedCountryName,
    ReviewStatus
FROM [ref].[CountryReference]
WHERE CountryCode IN ('AE', 'BF', 'BA', 'CF', 'PG')
ORDER BY CountryCode, CountryName;
GO


-- Standardize additional country-name variations

UPDATE [ref].[CountryReference]
SET
    StandardizedCountryCode =
        CASE
            WHEN CountryCode = 'HK' THEN 'HK'
            WHEN CountryCode = 'KR' THEN 'KR'
            WHEN CountryCode = 'TR' THEN 'TR'
            WHEN CountryCode = 'VN' THEN 'VN'
        END,
    StandardizedCountryName =
        CASE
            WHEN CountryCode = 'HK' THEN 'Hong Kong SAR'
            WHEN CountryCode = 'KR' THEN 'South Korea'
            WHEN CountryCode = 'TR' THEN 'Türkiye'
            WHEN CountryCode = 'VN' THEN 'Vietnam'
        END,
    ReviewStatus = 'Standardized'
WHERE
       (CountryCode = 'HK'
        AND CountryName IN ('Hong Kong', 'Hong Kong SAR'))

    OR (CountryCode = 'KR'
        AND CountryName IN
            ('Korea', 'Republic of Korea', 'South Korea'))

    OR (CountryCode = 'TR'
        AND CountryName IN ('Turkey', 'Turkiye'))

    OR (CountryCode = 'VN'
        AND CountryName IN ('Vietnam', 'Viet Nam'));
GO

-- Validate updated mappings

SELECT
    CountryCode,
    CountryName,
    StandardizedCountryCode,
    StandardizedCountryName,
    ReviewStatus
FROM [ref].[CountryReference]
WHERE CountryCode IN ('HK', 'KR', 'TR', 'VN')
ORDER BY CountryCode, CountryName;
GO


-- Standardize additional three-letter country codes

UPDATE [ref].[CountryReference]
SET
    StandardizedCountryCode =
        CASE CountryCode
            WHEN 'MOZ' THEN 'MZ'
            WHEN 'MDG' THEN 'MG'
            WHEN 'TCD' THEN 'TD'
            WHEN 'COM' THEN 'KM'
            WHEN 'KOR' THEN 'KR'
            WHEN 'JAM' THEN 'JM'
            WHEN 'CPV' THEN 'CV'
        END,
    StandardizedCountryName =
        CASE CountryCode
            WHEN 'MOZ' THEN 'Mozambique'
            WHEN 'MDG' THEN 'Madagascar'
            WHEN 'TCD' THEN 'Chad'
            WHEN 'COM' THEN 'Comoros'
            WHEN 'KOR' THEN 'South Korea'
            WHEN 'JAM' THEN 'Jamaica'
            WHEN 'CPV' THEN 'Cabo Verde'
        END,
    ReviewStatus = 'Standardized'
WHERE
    CountryCode IN
    (
        'MOZ', 'MDG', 'TCD', 'COM',
        'KOR', 'JAM', 'CPV'
    )
    AND StandardizedCountryCode IS NULL;
GO

-- Validate mappings

SELECT
    CountryCode,
    CountryName,
    StandardizedCountryCode,
    StandardizedCountryName,
    ReviewStatus
FROM [ref].[CountryReference]
WHERE CountryCode IN
(
    'MOZ', 'MDG', 'TCD', 'COM',
    'KOR', 'JAM', 'CPV'
)
ORDER BY CountryCode;
GO


-- Review remaining unambiguous country-code candidates

SELECT
    r.CountryCode,
    MAX(r.CountryName) AS CountryName,
    COUNT(*) AS ReferenceCombinations
FROM [ref].[CountryReference] AS r
WHERE
    r.StandardizedCountryCode IS NULL
    AND LEN(r.CountryCode) = 2
    AND NOT EXISTS
    (
        SELECT 1
        FROM [ref].[CountryReference] AS x
        WHERE x.CountryCode = r.CountryCode
          AND x.CountryName <> r.CountryName
    )
GROUP BY
    r.CountryCode
ORDER BY
    r.CountryCode;
GO


-- Standardize remaining straightforward country codes
-- Exclude nonstandard, historical, and conflicting codes

UPDATE [ref].[CountryReference]
SET
    StandardizedCountryCode = CountryCode,
    StandardizedCountryName =
        CASE CountryCode
            WHEN 'CI' THEN 'Côte d’Ivoire'
            WHEN 'CZ' THEN 'Czechia'
            WHEN 'KG' THEN 'Kyrgyzstan'
            WHEN 'MK' THEN 'North Macedonia'
            WHEN 'RU' THEN 'Russia'
            WHEN 'SK' THEN 'Slovakia'
            WHEN 'TT' THEN 'Trinidad and Tobago'
            ELSE CountryName
        END,
    ReviewStatus = 'Standardized'
WHERE
    StandardizedCountryCode IS NULL
    AND CountryCode IN
    (
        'AL', 'AO', 'BH', 'BI', 'BJ', 'BM',
        'BO', 'BW', 'BY', 'CG', 'CI', 'CM',
        'CR', 'CZ', 'DO', 'DZ', 'EC', 'EE',
        'FJ', 'FM', 'GA', 'GE', 'GI', 'GN',
        'GT', 'HN', 'HT', 'HU', 'IE', 'IL',
        'IS', 'JM', 'KG', 'KH', 'KM', 'KY',
        'KZ', 'LR', 'LS', 'LT', 'LU', 'LV',
        'MD', 'ME', 'MG', 'MK', 'MN', 'MZ',
        'NA', 'NC', 'NE', 'NI', 'OM', 'PF',
        'RU', 'SA', 'SB', 'SD', 'SI', 'SK',
        'SL', 'SO', 'SV', 'TD', 'TG', 'TJ',
        'TT', 'UY', 'VU', 'ZM'
    );
GO

-- Validate overall standardization progress

SELECT
    ReviewStatus,
    COUNT(*) AS CountryMappings
FROM [ref].[CountryReference]
GROUP BY ReviewStatus
ORDER BY ReviewStatus;
GO


-- Review remaining country standardization exceptions

SELECT
    CountryCode,
    CountryName,
    StandardizedCountryCode,
    StandardizedCountryName,
    ReviewStatus
FROM [ref].[CountryReference]
WHERE StandardizedCountryCode IS NULL
ORDER BY CountryCode, CountryName;
GO


-- Standardize verified country mappings
-- Preserve conflicting country-code/name combinations

UPDATE [ref].[CountryReference]
SET
    StandardizedCountryCode = CountryCode,
    StandardizedCountryName =
        CASE CountryCode
            WHEN 'LA' THEN 'Laos'
            ELSE CountryName
        END,
    ReviewStatus = 'Standardized'
WHERE
    StandardizedCountryCode IS NULL
    AND
    (
           (CountryCode = 'AT' AND CountryName = 'Austria')
        OR (CountryCode = 'BB' AND CountryName = 'Barbados')
        OR (CountryCode = 'DK' AND CountryName = 'Denmark')
        OR (CountryCode = 'HR' AND CountryName = 'Croatia')
        OR (CountryCode = 'LA' AND CountryName = 'Laos')
        OR (CountryCode = 'LK' AND CountryName = 'Sri Lanka')
        OR (CountryCode = 'MX' AND CountryName = 'Mexico')
        OR (CountryCode = 'ZA' AND CountryName = 'South Africa')
    );
GO


-- Profile remaining historical and special country codes

SELECT
    Supplier_Country_Economy_Code AS CountryCode,
    Supplier_Country_Economy AS CountryName,
    COUNT(*) AS AwardRecords,
    SUM(Contract_Award_Amount_USD) AS TotalAwardAmountUSD
FROM [stg].[ContractAwards]
WHERE Supplier_Country_Economy_Code IN
(
    'RY', 'TP', 'ZR', 'KK',
    'YF', 'GZ', 'XK', 'TW'
)
GROUP BY
    Supplier_Country_Economy_Code,
    Supplier_Country_Economy
ORDER BY
    CountryCode,
    CountryName;
GO


-- Standardize verified historical country codes

UPDATE [ref].[CountryReference]
SET
    StandardizedCountryCode =
        CASE CountryCode
            WHEN 'KK' THEN 'KZ'
            WHEN 'RY' THEN 'YE'
            WHEN 'TP' THEN 'TL'
            WHEN 'TW' THEN 'TW'
            WHEN 'ZR' THEN 'CD'
        END,
    StandardizedCountryName =
        CASE CountryCode
            WHEN 'KK' THEN 'Kazakhstan'
            WHEN 'RY' THEN 'Yemen'
            WHEN 'TP' THEN 'Timor-Leste'
            WHEN 'TW' THEN 'Taiwan, China'
            WHEN 'ZR' THEN 'Democratic Republic of the Congo'
        END,
    ReviewStatus = 'Standardized'
WHERE
    StandardizedCountryCode IS NULL
    AND CountryCode IN
    (
        'KK', 'RY', 'TP', 'TW', 'ZR'
    );
GO


-- Review remaining unresolved country mappings

SELECT
    CountryCode,
    CountryName,
    ReviewStatus
FROM [ref].[CountryReference]
WHERE StandardizedCountryCode IS NULL
ORDER BY CountryCode, CountryName;
GO


-- Standardize special geographic reporting entities

UPDATE [ref].[CountryReference]
SET
    StandardizedCountryCode =
        CASE CountryCode
            WHEN 'GZ' THEN 'PS'
            WHEN 'XK' THEN 'XK'
        END,
    StandardizedCountryName =
        CASE CountryCode
            WHEN 'GZ' THEN 'West Bank and Gaza'
            WHEN 'XK' THEN 'Kosovo'
        END,
    ReviewStatus = 'Standardized'
WHERE
    StandardizedCountryCode IS NULL
    AND CountryCode IN ('GZ', 'XK');
GO


-- Investigate suppliers associated with YF / Serbia

SELECT
    Supplier,
    Supplier_Country_Economy_Code AS CountryCode,
    Supplier_Country_Economy AS CountryName,
    COUNT(*) AS AwardRecords,
    SUM(Contract_Award_Amount_USD) AS TotalAwardAmountUSD
FROM [stg].[ContractAwards]
WHERE Supplier IN
(
    SELECT DISTINCT Supplier
    FROM [stg].[ContractAwards]
    WHERE Supplier_Country_Economy_Code = 'YF'
      AND Supplier_Country_Economy = 'Serbia'
)
GROUP BY
    Supplier,
    Supplier_Country_Economy_Code,
    Supplier_Country_Economy
ORDER BY
    Supplier,
    CountryCode;
GO


-- Standardize verified Serbia mapping
-- Preserve conflicting YF / USA record

UPDATE [ref].[CountryReference]
SET
    StandardizedCountryCode = 'RS',
    StandardizedCountryName = 'Serbia',
    ReviewStatus = 'Standardized'
WHERE
    CountryCode = 'YF'
    AND CountryName = 'Serbia'
    AND StandardizedCountryCode IS NULL;
GO


-- Quantify unresolved country mapping exceptions

SELECT
    r.CountryCode,
    r.CountryName,
    COUNT(a.Supplier) AS AwardRecords,
    SUM(a.Contract_Award_Amount_USD) AS TotalAwardAmountUSD
FROM [ref].[CountryReference] AS r
LEFT JOIN [stg].[ContractAwards] AS a
    ON r.CountryCode = a.Supplier_Country_Economy_Code
   AND r.CountryName = a.Supplier_Country_Economy
WHERE r.StandardizedCountryCode IS NULL
GROUP BY
    r.CountryCode,
    r.CountryName
ORDER BY
    AwardRecords DESC,
    r.CountryCode;
GO


-- Classify unresolved country-code/name conflicts
-- Preserve original source values and unresolved mappings

UPDATE [ref].[CountryReference]
SET
    ReviewStatus = 'Country Conflict'
WHERE
    StandardizedCountryCode IS NULL
    AND ReviewStatus = 'Pending Review';
GO

-- Validate final country mapping status

SELECT
    ReviewStatus,
    COUNT(*) AS CountryMappings
FROM [ref].[CountryReference]
GROUP BY ReviewStatus
ORDER BY ReviewStatus;
GO