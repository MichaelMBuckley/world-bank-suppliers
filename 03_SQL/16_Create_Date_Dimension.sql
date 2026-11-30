USE [WorldBankVBI];
GO

/*
Project: WorldBankVBI
Script: 16_Create_Date_Dimension.sql

Purpose:
Create a comprehensive date dimension for
Power BI vendor spend reporting.

Source:
fact.FactContractAwards

Objectives:
- Support calendar and fiscal reporting.
- Enable monthly, quarterly, and yearly trends.
- Support Power BI time intelligence.
- Establish a consistent date dimension.
*/

-- Profile award date coverage and fiscal periods

SELECT
    MIN(AwardDate) AS EarliestAwardDate,
    MAX(AwardDate) AS LatestAwardDate,
    MIN(ContractAwardedCalendarYear) AS EarliestCalendarYear,
    MAX(ContractAwardedCalendarYear) AS LatestCalendarYear,
    COUNT(*) AS TotalAwards,
    COUNT(DISTINCT QuarterAndFiscalYear) AS UniqueFiscalPeriods
FROM [fact].[FactContractAwards];
GO

-- Review fiscal period values

SELECT
    QuarterAndFiscalYear,
    COUNT(*) AS AwardRecords
FROM [fact].[FactContractAwards]
GROUP BY QuarterAndFiscalYear
ORDER BY QuarterAndFiscalYear;
GO


-- Validate fiscal quarter alignment with award dates

SELECT
    QuarterAndFiscalYear,
    MIN(AwardDate) AS EarliestAwardDate,
    MAX(AwardDate) AS LatestAwardDate,
    COUNT(*) AS AwardRecords
FROM [fact].[FactContractAwards]
GROUP BY QuarterAndFiscalYear
ORDER BY EarliestAwardDate;
GO


-- Identify fiscal-period mismatches
-- Compare source fiscal labels against award dates

WITH FiscalValidation AS
(
    SELECT
        AwardDate,
        QuarterAndFiscalYear,
        AwardAmountUSD,

        -- Fiscal quarter derived from award date
        ((MONTH(AwardDate) + 5) % 12) / 3 + 1
            AS CalculatedFiscalQuarter,

        -- Fiscal year derived from award date
        YEAR(AwardDate)
            + CASE
                WHEN MONTH(AwardDate) >= 7 THEN 1
                ELSE 0
              END AS CalculatedFiscalYear,

        -- Normalize source label formatting
        REPLACE(
            REPLACE(QuarterAndFiscalYear, ' ', ''),
            '-',
            ''
        ) AS NormalizedFiscalPeriod

    FROM [fact].[FactContractAwards]
)
SELECT
    COUNT(*) AS TotalAwards,

    SUM(
        CASE
            WHEN NormalizedFiscalPeriod <>
                 CONCAT(
                     'Q',
                     CalculatedFiscalQuarter,
                     'FY',
                     RIGHT(CAST(CalculatedFiscalYear AS VARCHAR(4)), 2)
                 )
            THEN 1 ELSE 0
        END
    ) AS FiscalPeriodMismatches,

    SUM(
        CASE
            WHEN NormalizedFiscalPeriod <>
                 CONCAT(
                     'Q',
                     CalculatedFiscalQuarter,
                     'FY',
                     RIGHT(CAST(CalculatedFiscalYear AS VARCHAR(4)), 2)
                 )
            THEN AwardAmountUSD
            ELSE 0
        END
    ) AS MismatchedAwardAmountUSD

FROM FiscalValidation;
GO


-- Summarize fiscal-period mismatches by calculated fiscal year

WITH FiscalValidation AS
(
    SELECT
        AwardDate,
        QuarterAndFiscalYear,
        AwardAmountUSD,

        YEAR(AwardDate)
            + CASE
                WHEN MONTH(AwardDate) >= 7 THEN 1
                ELSE 0
              END AS CalculatedFiscalYear,

        CONCAT(
            'Q',
            ((MONTH(AwardDate) + 5) % 12) / 3 + 1,
            'FY',
            RIGHT(
                CAST(
                    YEAR(AwardDate)
                    + CASE
                        WHEN MONTH(AwardDate) >= 7 THEN 1
                        ELSE 0
                      END AS VARCHAR(4)
                ), 2
            )
        ) AS CalculatedFiscalPeriod,

        REPLACE(
            REPLACE(QuarterAndFiscalYear, ' ', ''),
            '-',
            ''
        ) AS SourceFiscalPeriod

    FROM [fact].[FactContractAwards]
)
SELECT
    CalculatedFiscalYear,
    COUNT(*) AS MismatchedAwards,
    SUM(AwardAmountUSD) AS MismatchedAwardAmountUSD
FROM FiscalValidation
WHERE SourceFiscalPeriod <> CalculatedFiscalPeriod
GROUP BY CalculatedFiscalYear
ORDER BY CalculatedFiscalYear;
GO


-- Step 5: Create Date Dimension

CREATE TABLE [dim].[DimDate]
(
    DateKey                 INT NOT NULL PRIMARY KEY,
    FullDate                DATE NOT NULL UNIQUE,

    CalendarYear            INT NOT NULL,
    CalendarQuarter         INT NOT NULL,
    CalendarMonth           INT NOT NULL,
    CalendarMonthName       NVARCHAR(20) NOT NULL,
    CalendarYearMonth       CHAR(7) NOT NULL,

    FiscalYear              INT NOT NULL,
    FiscalQuarter           INT NOT NULL,
    FiscalMonth             INT NOT NULL,
    FiscalYearQuarter       VARCHAR(10) NOT NULL,

    DayOfMonth              INT NOT NULL,
    DayOfWeek               INT NOT NULL
);
GO


-- Step 6: Populate Date Dimension

DECLARE @StartDate DATE = '20130101';
DECLARE @EndDate   DATE = '20261231';

;WITH DateSeries AS
(
    SELECT @StartDate AS FullDate

    UNION ALL

    SELECT DATEADD(DAY, 1, FullDate)
    FROM DateSeries
    WHERE FullDate < @EndDate
)
INSERT INTO [dim].[DimDate]
(
    DateKey,
    FullDate,
    CalendarYear,
    CalendarQuarter,
    CalendarMonth,
    CalendarMonthName,
    CalendarYearMonth,
    FiscalYear,
    FiscalQuarter,
    FiscalMonth,
    FiscalYearQuarter,
    DayOfMonth,
    DayOfWeek
)
SELECT
    YEAR(FullDate) * 10000
        + MONTH(FullDate) * 100
        + DAY(FullDate),

    FullDate,
    YEAR(FullDate),
    DATEPART(QUARTER, FullDate),
    MONTH(FullDate),
    DATENAME(MONTH, FullDate),
    CONVERT(CHAR(7), FullDate, 120),

    YEAR(FullDate)
        + CASE WHEN MONTH(FullDate) >= 7
               THEN 1 ELSE 0 END,

    ((MONTH(FullDate) + 5) % 12) / 3 + 1,

    ((MONTH(FullDate) + 5) % 12) + 1,

    CONCAT(
        'Q',
        ((MONTH(FullDate) + 5) % 12) / 3 + 1,
        ' FY',
        RIGHT(
            CAST(
                YEAR(FullDate)
                + CASE WHEN MONTH(FullDate) >= 7
                       THEN 1 ELSE 0 END
                AS VARCHAR(4)
            ), 2
        )
    ),

    DAY(FullDate),

    (DATEDIFF(DAY, '19000101', FullDate) % 7) + 1

FROM DateSeries
OPTION (MAXRECURSION 0);
GO


-- Step 7: Validate Date Dimension

SELECT
    COUNT(*) AS TotalDates,
    MIN(FullDate) AS EarliestDate,
    MAX(FullDate) AS LatestDate,
    COUNT(DISTINCT DateKey) AS UniqueDateKeys,
    COUNT(DISTINCT FullDate) AS UniqueDates
FROM [dim].[DimDate];

-- Verify fiscal year boundaries

SELECT
    FullDate,
    CalendarYear,
    CalendarQuarter,
    FiscalYear,
    FiscalQuarter,
    FiscalMonth,
    FiscalYearQuarter
FROM [dim].[DimDate]
WHERE FullDate IN
(
    '20250630',
    '20250701',
    '20250930',
    '20251001',
    '20251231',
    '20260101',
    '20260331',
    '20260401',
    '20260630',
    '20260701'
)
ORDER BY FullDate;
GO


-- Step 8: Add DateKey to FactContractAwards

ALTER TABLE [fact].[FactContractAwards]
ADD DateKey INT NULL;
GO


-- Step 9: Populate DateKey in FactContractAwards

UPDATE f
SET f.DateKey = d.DateKey
FROM [fact].[FactContractAwards] AS f
INNER JOIN [dim].[DimDate] AS d
    ON f.AwardDate = d.FullDate;
GO


-- Step 10: Validate DateKey relationships

SELECT
    COUNT(*) AS TotalAwards,

    SUM(CASE
        WHEN f.DateKey IS NULL
        THEN 1 ELSE 0
    END) AS NullDateKeys,

    SUM(CASE
        WHEN d.DateKey IS NULL
        THEN 1 ELSE 0
    END) AS InvalidDateKeys,

    SUM(CASE
        WHEN f.AwardDate <> d.FullDate
        THEN 1 ELSE 0
    END) AS DateMismatches

FROM [fact].[FactContractAwards] AS f

LEFT JOIN [dim].[DimDate] AS d
    ON f.DateKey = d.DateKey;
GO


-- Step 11: Enforce DateKey integrity

-- Make DateKey mandatory
ALTER TABLE [fact].[FactContractAwards]
ALTER COLUMN DateKey INT NOT NULL;
GO

-- Establish foreign key relationship
ALTER TABLE [fact].[FactContractAwards]
ADD CONSTRAINT FK_FactContractAwards_DimDate
FOREIGN KEY (DateKey)
REFERENCES [dim].[DimDate] (DateKey);
GO


-- Step 12: Verify all fact table foreign keys

SELECT
    fk.name AS ForeignKeyName,
    OBJECT_SCHEMA_NAME(fk.referenced_object_id)
        AS ReferencedSchema,
    OBJECT_NAME(fk.referenced_object_id)
        AS ReferencedTable,
    fk.is_disabled AS IsDisabled,
    fk.is_not_trusted AS IsNotTrusted

FROM sys.foreign_keys AS fk

WHERE fk.parent_object_id =
    OBJECT_ID('fact.FactContractAwards')

ORDER BY ReferencedTable;