USE [WorldBankVBI];
GO

/*
Project: WorldBankVBI
Script: 08_Create_DimCommodity.sql

Purpose:
Create the commodity dimension for the Power BI
analytical star schema.

Notes:
- Preserve original World Bank commodity categories.
- Apply preliminary standardized category mappings.
- Assign provisional analytical reporting groups.
- Do not modify staging data.
*/

IF SCHEMA_ID('dim') IS NULL
    EXEC('CREATE SCHEMA dim');
GO

IF OBJECT_ID('dim.DimCommodity', 'U') IS NULL
BEGIN
    CREATE TABLE [dim].[DimCommodity]
    (
        CommodityKey INT IDENTITY(1,1) PRIMARY KEY,

        OriginalCommodityCategory NVARCHAR(255) NOT NULL,

        StandardizedCommodityCategory NVARCHAR(255) NOT NULL,

        ReportingGroup NVARCHAR(100) NOT NULL,

        CONSTRAINT UQ_DimCommodity_OriginalCategory
            UNIQUE (OriginalCommodityCategory)
    );
END;
GO


INSERT INTO [dim].[DimCommodity]
(
    OriginalCommodityCategory,
    StandardizedCommodityCategory,
    ReportingGroup
)

SELECT
    Commodity_Category,

    CASE
        WHEN Commodity_Category IN
            ('INFORMATION TECH', 'INFORMATION TECH.')
            THEN 'INFORMATION TECHNOLOGY'

        WHEN Commodity_Category IN
            ('EXTERNAL/CATERED EVENT', 'EXTRNL/CATERED EVENT')
            THEN 'EXTERNAL/CATERED EVENT'

        WHEN Commodity_Category IN
            ('MISCELLANEOUS SERVICES', 'MISCELLANEOUS SRVCS')
            THEN 'MISCELLANEOUS SERVICES'

        ELSE Commodity_Category
    END AS StandardizedCommodityCategory,

    CASE
        WHEN Commodity_Category IN
            (
                'CONSULTING',
                'CONTRACT CONSULTANTS',
                'CONTRACT CONSULTING'
            )
            THEN 'Consulting Services'

        WHEN Commodity_Category IN
            ('INFORMATION TECH', 'INFORMATION TECH.')
            THEN 'Technology'

        WHEN Commodity_Category IN
            ('EXTERNAL/CATERED EVENT', 'EXTRNL/CATERED EVENT')
            THEN 'Events & Services'

        ELSE 'Unclassified'
    END AS ReportingGroup

FROM
(
    SELECT DISTINCT
        Commodity_Category
    FROM
        [stg].[ContractAwards]
    WHERE
        Commodity_Category IS NOT NULL
) AS SourceCategories

WHERE NOT EXISTS
(
    SELECT 1
    FROM [dim].[DimCommodity] AS d
    WHERE d.OriginalCommodityCategory =
          SourceCategories.Commodity_Category
);
GO


SELECT
    COUNT(*) AS TotalCommodityCategories,
    COUNT(DISTINCT StandardizedCommodityCategory)
        AS StandardizedCategories,
    COUNT(DISTINCT ReportingGroup)
        AS ReportingGroups
FROM
    [dim].[DimCommodity];
GO


-- Validate commodity dimension coverage

SELECT
    COUNT(*) AS TotalStagingRecords,
    COUNT(d.CommodityKey) AS MatchedRecords,
    COUNT(*) - COUNT(d.CommodityKey) AS UnmatchedRecords
FROM
    [stg].[ContractAwards] AS s
LEFT JOIN
    [dim].[DimCommodity] AS d
    ON s.Commodity_Category = d.OriginalCommodityCategory;
GO