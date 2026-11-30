USE [WorldBankVBI];
GO

/*
Project: WorldBankVBI
Script: 10_Create_DimSupplier.sql

Purpose:
Create and populate the supplier dimension.

Design:
- One row per distinct source supplier name.
- Preserve original supplier names.
- Use a surrogate primary key.
- Model supplier country separately.
- Do not modify staging records.
*/

IF OBJECT_ID('dim.DimSupplier', 'U') IS NULL
BEGIN
    CREATE TABLE [dim].[DimSupplier]
    (
        SupplierKey INT IDENTITY(1,1) PRIMARY KEY,

        SupplierName NVARCHAR(450) NOT NULL,

        CONSTRAINT UQ_DimSupplier_SupplierName
            UNIQUE (SupplierName)
    );
END;
GO


INSERT INTO [dim].[DimSupplier]
(
    SupplierName
)
SELECT DISTINCT
    s.Supplier
FROM
    [stg].[ContractAwards] AS s
WHERE
    s.Supplier IS NOT NULL
    AND TRIM(s.Supplier) <> ''
    AND NOT EXISTS
    (
        SELECT 1
        FROM [dim].[DimSupplier] AS d
        WHERE d.SupplierName = s.Supplier
    );
GO


SELECT
    COUNT(*) AS TotalSuppliers
FROM
    [dim].[DimSupplier];
GO

SELECT
    COUNT(*) AS TotalStagingRecords,
    COUNT(d.SupplierKey) AS MatchedRecords,
    COUNT(*) - COUNT(d.SupplierKey) AS UnmatchedRecords
FROM
    [stg].[ContractAwards] AS s
LEFT JOIN
    [dim].[DimSupplier] AS d
    ON s.Supplier = d.SupplierName;