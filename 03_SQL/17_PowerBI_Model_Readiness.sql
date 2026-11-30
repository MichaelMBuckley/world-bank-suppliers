USE [WorldBankVBI];
GO

/*
Project: WorldBankVBI
Script: 17_PowerBI_Model_Readiness.sql

Purpose:
Prepare the dimensional model for Power BI reporting.

Objectives:
- Audit existing indexes.
- Identify potential performance improvements.
- Avoid redundant indexes.
- Validate reporting readiness.
*/

-- Step 1: Audit existing indexes

SELECT
    SCHEMA_NAME(t.schema_id) AS SchemaName,
    t.name AS TableName,
    i.name AS IndexName,
    i.type_desc AS IndexType,
    i.is_primary_key AS IsPrimaryKey,
    i.is_unique AS IsUnique,
    STRING_AGG(
        CAST(c.name AS NVARCHAR(MAX)),
        ', '
    ) WITHIN GROUP (
        ORDER BY ic.key_ordinal
    ) AS IndexedColumns

FROM sys.tables AS t

INNER JOIN sys.indexes AS i
    ON t.object_id = i.object_id

INNER JOIN sys.index_columns AS ic
    ON i.object_id = ic.object_id
    AND i.index_id = ic.index_id

INNER JOIN sys.columns AS c
    ON ic.object_id = c.object_id
    AND ic.column_id = c.column_id

WHERE
    SCHEMA_NAME(t.schema_id) IN ('fact', 'dim')
    AND i.index_id > 0
    AND ic.key_ordinal > 0

GROUP BY
    t.schema_id,
    t.name,
    i.name,
    i.type_desc,
    i.is_primary_key,
    i.is_unique

ORDER BY
    SchemaName,
    TableName,
    IndexName;
GO


-- Step 2: Examine fact table storage

SELECT
    t.name AS TableName,
    SUM(p.rows) AS [RowCount],

    CAST(
        SUM(a.total_pages) * 8.0 / 1024
        AS DECIMAL(18,2)
    ) AS TotalSizeMB,

    CAST(
        SUM(a.used_pages) * 8.0 / 1024
        AS DECIMAL(18,2)
    ) AS UsedSizeMB,

    CAST(
        SUM(a.data_pages) * 8.0 / 1024
        AS DECIMAL(18,2)
    ) AS DataSizeMB

FROM sys.tables AS t

INNER JOIN sys.indexes AS i
    ON t.object_id = i.object_id

INNER JOIN sys.partitions AS p
    ON i.object_id = p.object_id
    AND i.index_id = p.index_id

INNER JOIN sys.allocation_units AS a
    ON p.partition_id = a.container_id
    OR (
        p.hobt_id = a.container_id
        AND a.type IN (1, 3)
    )

WHERE
    SCHEMA_NAME(t.schema_id) = 'fact'
    AND t.name = 'FactContractAwards'

GROUP BY
    t.name;
GO


-- Step 3: Verify actual fact table storage

EXEC sp_spaceused
    @objname = N'fact.FactContractAwards',
    @updateusage = N'TRUE';
GO


-- Step 4: Validate Power BI star schema joins

SELECT
    COUNT(*) AS TotalAwards,
    COUNT(DISTINCT f.SupplierKey) AS UniqueSuppliers,
    COUNT(DISTINCT f.CommodityKey) AS UniqueCommodities,
    COUNT(DISTINCT f.CountryKey) AS UniqueCountries,
    COUNT(DISTINCT f.DateKey) AS UniqueAwardDates,

    SUM(f.AwardAmountUSD) AS TotalAwardAmountUSD,

    SUM(CASE
        WHEN f.AwardAmountUSD IS NULL
        THEN 1 ELSE 0
    END) AS NullAwardAmounts

FROM [fact].[FactContractAwards] AS f

INNER JOIN [dim].[DimSupplier] AS s
    ON f.SupplierKey = s.SupplierKey

INNER JOIN [dim].[DimCommodity] AS c
    ON f.CommodityKey = c.CommodityKey

INNER JOIN [dim].[DimCountry] AS co
    ON f.CountryKey = co.CountryKey

INNER JOIN [dim].[DimDate] AS d
    ON f.DateKey = d.DateKey;
GO