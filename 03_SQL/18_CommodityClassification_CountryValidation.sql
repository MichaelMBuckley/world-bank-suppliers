USE WorldBankVBI;
GO

SELECT
    OriginalCommodityCategory,
    StandardizedCommodityCategory,
    ReportingGroup
FROM dim.DimCommodity
ORDER BY
    ReportingGroup,
    OriginalCommodityCategory;
GO


SELECT
    OriginalCommodityCategory,
    LEN(OriginalCommodityCategory) AS CategoryLength,
    LEN(LTRIM(RTRIM(OriginalCommodityCategory))) AS TrimmedLength
FROM dim.DimCommodity
WHERE OriginalCommodityCategory
    <> LTRIM(RTRIM(OriginalCommodityCategory));
GO


BEGIN TRANSACTION;

UPDATE dim.DimCommodity
SET ReportingGroup =
    CASE
        WHEN OriginalCommodityCategory IN (
            'CONSULTING',
            'CONTRACT CONSULTANTS',
            'CONTRACT CONSULTING',
            'RESEARCH AND ADVISORY SERVICE'
        ) THEN 'Consulting & Advisory'

        WHEN OriginalCommodityCategory IN (
            'CLOUD SERVICES',
            'INFORMATION TECH',
            'INFORMATION TECH.',
            'IT HARDWARE',
            'IT SERVICES',
            'SOFTWARE'
        ) THEN 'Technology & IT'

        WHEN OriginalCommodityCategory = 'MEDICAL'
        THEN 'Healthcare & Medical'

        WHEN OriginalCommodityCategory IN (
            'FOOD SERVICE',
            'RESIDENCE'
        ) THEN 'Food & Hospitality'

        WHEN OriginalCommodityCategory IN (
            'EXTERNAL EVENT',
            'External Meetings (non-staff)',
            'EXTERNAL/CATERED EVENT',
            'EXTRNL/CATERED EVENT'
        ) THEN 'Events & Meetings'

        WHEN OriginalCommodityCategory IN (
            'FINANCIAL SERVICES',
            'FINANCIAL SYSTEMS'
        ) THEN 'Financial Services'

        WHEN OriginalCommodityCategory IN (
            'DATA ACQUISITION',
            'MKT DATA SUBSCRIPTION',
            'MKT DATA SUBSCRPTION',
            'SUBSCRIPTION'
        ) THEN 'Data & Subscriptions'

        WHEN OriginalCommodityCategory IN (
            'FURNITURE',
            'GENERAL BUILDING',
            'GENERAL OFFICE',
            'PHOTOCOPY'
        ) THEN 'Facilities & Office'

        WHEN OriginalCommodityCategory IN (
            'FREIGHT/MAIL',
            'TRANSPORTATION'
        ) THEN 'Logistics & Transportation'

        WHEN OriginalCommodityCategory IN (
            'AUDIO VISUAL',
            'AUDIO VISUALS',
            'TELECOMMUNICATIONS',
            'PRINTING',
            'PUBLISHING'
        ) THEN 'Communications & Media'

        WHEN OriginalCommodityCategory IN (
            'LABOR',
            'LANGUAGE SERVICES',
            'TRAINING'
        ) THEN 'Workforce & Training'

        WHEN OriginalCommodityCategory IN (
            'CARTOGRAPHIC',
            'MISC',
            'MISCELANEOUS',
            'MISCELLANEOUS',
            'MISCELLANEOUS SERVICES',
            'MISCELLANEOUS SRVCS',
            'OBSOLETE',
            'TAX'
        ) THEN 'Other & Miscellaneous'

        ELSE 'Unclassified'
    END;

SELECT
    ReportingGroup,
    COUNT(*) AS CategoryCount
FROM dim.DimCommodity
GROUP BY ReportingGroup
ORDER BY ReportingGroup;

SELECT
    COUNT(*) AS UnclassifiedCategories
FROM dim.DimCommodity
WHERE ReportingGroup = 'Unclassified';

-- Review results before committing.
-- COMMIT TRANSACTION;
-- ROLLBACK TRANSACTION;


COMMIT TRANSACTION;
GO


SELECT
    c.CountryCode,
    c.CountryName,
    COUNT(*) AS TotalAwards,
    SUM(f.AwardAmountUSD) AS TotalAwardValueUSD
FROM [fact].[FactContractAwards] AS f
INNER JOIN [dim].[DimCountry] AS c
    ON f.CountryKey = c.CountryKey
WHERE c.CountryCode = 'US'
GROUP BY
    c.CountryCode,
    c.CountryName;
GO


SELECT
    f.SourceSupplierCountryCode,
    f.SourceSupplierCountry,
    COUNT(*) AS TotalAwards,
    SUM(f.AwardAmountUSD) AS TotalAwardValueUSD
FROM [fact].[FactContractAwards] AS f
INNER JOIN [dim].[DimCountry] AS c
    ON f.CountryKey = c.CountryKey
WHERE c.CountryCode = 'XX'
GROUP BY
    f.SourceSupplierCountryCode,
    f.SourceSupplierCountry
ORDER BY
    TotalAwardValueUSD DESC;