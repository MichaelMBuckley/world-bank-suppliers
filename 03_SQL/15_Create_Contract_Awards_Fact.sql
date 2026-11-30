USE [WorldBankVBI];
GO

/*
Project: WorldBankVBI
Script: 15_Create_Contract_Awards_Fact.sql

Purpose:
Create the contract awards fact table for
Power BI vendor spend and supplier analysis.

Source:
stg.ContractAwards

Dimensions:
dim.DimSupplier
dim.DimCommodity
dim.DimCountry

Notes:
- Preserve all 4,798 contract awards.
- Maintain original award amounts.
- Use surrogate keys for dimension relationships.
- Preserve unresolved country assignments.
*/

-- Inspect existing dimension table structures

SELECT
    TABLE_SCHEMA,
    TABLE_NAME,
    COLUMN_NAME,
    DATA_TYPE,
    CHARACTER_MAXIMUM_LENGTH,
    IS_NULLABLE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE
    TABLE_SCHEMA = 'dim'
    AND TABLE_NAME IN
    (
        'DimSupplier',
        'DimCommodity',
        'DimCountry'
    )
ORDER BY
    TABLE_NAME,
    ORDINAL_POSITION;
GO


-- Validate supplier and commodity dimension uniqueness

SELECT
    'Supplier' AS DimensionName,
    COUNT(*) AS TotalRows,
    COUNT(DISTINCT SupplierName) AS UniqueBusinessKeys
FROM [dim].[DimSupplier]

UNION ALL

SELECT
    'Commodity',
    COUNT(*),
    COUNT(DISTINCT OriginalCommodityCategory)
FROM [dim].[DimCommodity];
GO


-- Validate supplier and commodity dimension coverage

SELECT
    COUNT(*) AS TotalJoinedRecords,

    COUNT(s.SupplierKey) AS MatchedSuppliers,

    COUNT(c.CommodityKey) AS MatchedCommodities,

    SUM(
        CASE WHEN s.SupplierKey IS NULL
            THEN 1 ELSE 0
        END
    ) AS UnmatchedSuppliers,

    SUM(
        CASE WHEN c.CommodityKey IS NULL
            THEN 1 ELSE 0
        END
    ) AS UnmatchedCommodities

FROM [stg].[ContractAwards] AS a

LEFT JOIN [dim].[DimSupplier] AS s
    ON a.Supplier = s.SupplierName

LEFT JOIN [dim].[DimCommodity] AS c
    ON a.Commodity_Category = c.OriginalCommodityCategory;
GO


-- Inspect staging table structure for fact table design

SELECT
    COLUMN_NAME,
    DATA_TYPE,
    CHARACTER_MAXIMUM_LENGTH,
    NUMERIC_PRECISION,
    NUMERIC_SCALE,
    IS_NULLABLE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE
    TABLE_SCHEMA = 'stg'
    AND TABLE_NAME = 'ContractAwards'
ORDER BY ORDINAL_POSITION;
GO


-- Profile contract award identifiers and fact table grain

SELECT
    COUNT(*) AS TotalAwardRecords,
    COUNT(DISTINCT Selection_Number) AS UniqueSelectionNumbers,
    SUM(CASE
        WHEN Selection_Number IS NULL
        THEN 1 ELSE 0
    END) AS NullSelectionNumbers,
    SUM(CASE
        WHEN Award_Date IS NULL
        THEN 1 ELSE 0
    END) AS NullAwardDates,
    SUM(CASE
        WHEN Contract_Award_Amount_USD IS NULL
        THEN 1 ELSE 0
    END) AS NullAwardAmounts
FROM [stg].[ContractAwards];
GO


-- Create fact schema if it does not already exist

IF NOT EXISTS
(
    SELECT 1
    FROM sys.schemas
    WHERE name = 'fact'
)
BEGIN
    EXEC('CREATE SCHEMA fact');
END;
GO

-- Validate fact schema

SELECT
    name AS SchemaName
FROM sys.schemas
WHERE name = 'fact';
GO


-- Create contract awards fact table

IF OBJECT_ID('fact.FactContractAwards', 'U') IS NULL
BEGIN
    CREATE TABLE [fact].[FactContractAwards]
    (
        ContractAwardKey INT IDENTITY(1,1) NOT NULL
            PRIMARY KEY,

        SupplierKey INT NOT NULL,
        CommodityKey INT NOT NULL,
        CountryKey INT NOT NULL,

        AwardDate DATE NOT NULL,
        AwardAmountUSD DECIMAL(19,2) NULL,

        SelectionNumber NVARCHAR(MAX) NULL,
        ContractDescription NVARCHAR(MAX) NULL,

        QuarterAndFiscalYear NVARCHAR(50) NULL,
        WBGOrganization NVARCHAR(50) NULL,
        FundSource NVARCHAR(50) NULL,
        VPUDescription NVARCHAR(MAX) NULL,
        ContractAwardedCalendarYear INT NULL,

        SourceSupplierCountry NVARCHAR(100) NULL,
        SourceSupplierCountryCode NVARCHAR(50) NULL,

        CONSTRAINT FK_FactAwards_Supplier
            FOREIGN KEY (SupplierKey)
            REFERENCES [dim].[DimSupplier](SupplierKey),

        CONSTRAINT FK_FactAwards_Commodity
            FOREIGN KEY (CommodityKey)
            REFERENCES [dim].[DimCommodity](CommodityKey),

        CONSTRAINT FK_FactAwards_Country
            FOREIGN KEY (CountryKey)
            REFERENCES [dim].[DimCountry](CountryKey)
    );
END;
GO

-- Validate fact table structure

SELECT
    COLUMN_NAME,
    DATA_TYPE,
    CHARACTER_MAXIMUM_LENGTH,
    IS_NULLABLE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE
    TABLE_SCHEMA = 'fact'
    AND TABLE_NAME = 'FactContractAwards'
ORDER BY ORDINAL_POSITION;
GO


-- Populate contract awards fact table
-- Preserve original award records and amounts

INSERT INTO [fact].[FactContractAwards]
(
    SupplierKey,
    CommodityKey,
    CountryKey,
    AwardDate,
    AwardAmountUSD,
    SelectionNumber,
    ContractDescription,
    QuarterAndFiscalYear,
    WBGOrganization,
    FundSource,
    VPUDescription,
    ContractAwardedCalendarYear,
    SourceSupplierCountry,
    SourceSupplierCountryCode
)
SELECT
    s.SupplierKey,
    c.CommodityKey,
    COALESCE(d.CountryKey, u.CountryKey),

    a.Award_Date,
    a.Contract_Award_Amount_USD,
    a.Selection_Number,
    a.Contract_Description,
    a.Quarter_and_Fiscal_Year,
    a.WBG_Organization,
    a.Fund_Source,
    a.VPU_description,
    a.Contract_awarded_Calendar_year,
    a.Supplier_Country_Economy,
    a.Supplier_Country_Economy_Code

FROM [stg].[ContractAwards] AS a

INNER JOIN [dim].[DimSupplier] AS s
    ON a.Supplier = s.SupplierName

INNER JOIN [dim].[DimCommodity] AS c
    ON a.Commodity_Category =
       c.OriginalCommodityCategory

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
) AS u

WHERE NOT EXISTS
(
    SELECT 1
    FROM [fact].[FactContractAwards]
);
GO


-- Reconcile fact table against staging data

SELECT
    'Staging' AS DataSource,
    COUNT(*) AS AwardRecords,
    SUM(Contract_Award_Amount_USD) AS TotalAwardAmountUSD,
    SUM(CASE WHEN Contract_Award_Amount_USD IS NULL
        THEN 1 ELSE 0 END) AS NullAwardAmounts
FROM [stg].[ContractAwards]

UNION ALL

SELECT
    'Fact Table',
    COUNT(*),
    SUM(AwardAmountUSD),
    SUM(CASE WHEN AwardAmountUSD IS NULL
        THEN 1 ELSE 0 END)
FROM [fact].[FactContractAwards];
GO


-- Validate fact table dimension relationships

SELECT
    COUNT(*) AS TotalAwards,

    SUM(CASE WHEN s.SupplierKey IS NULL
        THEN 1 ELSE 0 END) AS InvalidSupplierKeys,

    SUM(CASE WHEN c.CommodityKey IS NULL
        THEN 1 ELSE 0 END) AS InvalidCommodityKeys,

    SUM(CASE WHEN d.CountryKey IS NULL
        THEN 1 ELSE 0 END) AS InvalidCountryKeys,

    SUM(CASE WHEN d.CountryCode = 'XX'
        THEN 1 ELSE 0 END) AS CountryConflictAwards

FROM [fact].[FactContractAwards] AS f

LEFT JOIN [dim].[DimSupplier] AS s
    ON f.SupplierKey = s.SupplierKey

LEFT JOIN [dim].[DimCommodity] AS c
    ON f.CommodityKey = c.CommodityKey

LEFT JOIN [dim].[DimCountry] AS d
    ON f.CountryKey = d.CountryKey;