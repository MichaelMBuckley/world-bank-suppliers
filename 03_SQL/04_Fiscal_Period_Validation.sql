/*
    World Bank Supplier Procurement Analytics
    Script: 04_Fiscal_Period_Validation.sql
    Purpose:
        Validate reported fiscal periods against award dates
        using a July 1–June 30 fiscal calendar.

    Findings:
        Total staging records:       4,798
        Fiscal-year mismatches:         36
        Fiscal-quarter mismatches:      77
        Both mismatch types:            35
        Total affected records:         78
        Fiscal-period mismatch rate:  1.63%

    Notes:
        - Findings reflect the project data snapshot.
        - Original World Bank fiscal-period values are preserved.
        - Mismatches are not necessarily source-data errors.
        - No staging data is modified by this script.
*/

USE [WorldBankVBI];
GO

SELECT
    Award_Date,
    Contract_awarded_Calendar_year,
    YEAR(Award_Date) AS CalculatedCalendarYear,
    Quarter_and_Fiscal_Year,
    Selection_Number
FROM
    [stg].[ContractAwards]
WHERE
    Contract_awarded_Calendar_year <> YEAR(Award_Date)
ORDER BY
    Award_Date;
GO


SELECT
    Quarter_and_Fiscal_Year,
    COUNT(*) AS RecordCount,
    MIN(Award_Date) AS EarliestAwardDate,
    MAX(Award_Date) AS LatestAwardDate
FROM
    [stg].[ContractAwards]
GROUP BY
    Quarter_and_Fiscal_Year
ORDER BY
    EarliestAwardDate;
GO


WITH FiscalYearValidation AS
(
    SELECT
        Award_Date,
        Quarter_and_Fiscal_Year,
        YEAR(Award_Date)
            + CASE
                WHEN MONTH(Award_Date) >= 7 THEN 1
                ELSE 0
              END AS CalculatedFiscalYear,

        TRY_CONVERT(
            INT,
            RIGHT(TRIM(Quarter_and_Fiscal_Year), 2)
        ) + 2000 AS ReportedFiscalYear

    FROM
        [stg].[ContractAwards]
)

SELECT
    COUNT(*) AS TotalRecords,
    SUM(
        CASE
            WHEN CalculatedFiscalYear <> ReportedFiscalYear
            THEN 1 ELSE 0
        END
    ) AS FiscalYearMismatches

FROM
    FiscalYearValidation;
GO


WITH FiscalYearValidation AS
(
    SELECT
        Award_Date,
        Quarter_and_Fiscal_Year,
        Selection_Number,
        Supplier,
        YEAR(Award_Date)
            + CASE
                WHEN MONTH(Award_Date) >= 7 THEN 1
                ELSE 0
              END AS CalculatedFiscalYear,
        TRY_CONVERT(
            INT,
            RIGHT(TRIM(Quarter_and_Fiscal_Year), 2)
        ) + 2000 AS ReportedFiscalYear
    FROM
        [stg].[ContractAwards]
)

SELECT
    *
FROM
    FiscalYearValidation
WHERE
    CalculatedFiscalYear <> ReportedFiscalYear
ORDER BY
    Award_Date;
GO


SELECT
    Award_Date,
    COUNT(*) AS RecordCount
FROM
    [stg].[ContractAwards]
WHERE
    MONTH(Award_Date) = 7
    AND DAY(Award_Date) = 1
GROUP BY
    Award_Date
ORDER BY
    Award_Date;
GO


SELECT
    Award_Date,
    Quarter_and_Fiscal_Year,
    COUNT(*) AS RecordCount
FROM
    [stg].[ContractAwards]
WHERE
    MONTH(Award_Date) = 7
    AND DAY(Award_Date) = 1
GROUP BY
    Award_Date,
    Quarter_and_Fiscal_Year
ORDER BY
    Award_Date,
    Quarter_and_Fiscal_Year;
GO


WITH QuarterValidation AS
(
    SELECT
        Award_Date,
        Quarter_and_Fiscal_Year,

        CASE
            WHEN MONTH(Award_Date) BETWEEN 7 AND 9 THEN 1
            WHEN MONTH(Award_Date) BETWEEN 10 AND 12 THEN 2
            WHEN MONTH(Award_Date) BETWEEN 1 AND 3 THEN 3
            ELSE 4
        END AS CalculatedFiscalQuarter,

        TRY_CONVERT(
            INT,
            SUBSTRING(TRIM(Quarter_and_Fiscal_Year), 2, 1)
        ) AS ReportedFiscalQuarter

    FROM
        [stg].[ContractAwards]
)

SELECT
    COUNT(*) AS TotalRecords,
    SUM(
        CASE
            WHEN CalculatedFiscalQuarter <> ReportedFiscalQuarter
            THEN 1 ELSE 0
        END
    ) AS FiscalQuarterMismatches
FROM
    QuarterValidation;
GO


WITH FiscalValidation AS
(
    SELECT
        Award_Date,
        Quarter_and_Fiscal_Year,

        YEAR(Award_Date)
            + CASE
                WHEN MONTH(Award_Date) >= 7 THEN 1
                ELSE 0
              END AS CalculatedFiscalYear,

        TRY_CONVERT(
            INT,
            RIGHT(TRIM(Quarter_and_Fiscal_Year), 2)
        ) + 2000 AS ReportedFiscalYear,

        CASE
            WHEN MONTH(Award_Date) BETWEEN 7 AND 9 THEN 1
            WHEN MONTH(Award_Date) BETWEEN 10 AND 12 THEN 2
            WHEN MONTH(Award_Date) BETWEEN 1 AND 3 THEN 3
            ELSE 4
        END AS CalculatedFiscalQuarter,

        TRY_CONVERT(
            INT,
            SUBSTRING(TRIM(Quarter_and_Fiscal_Year), 2, 1)
        ) AS ReportedFiscalQuarter

    FROM
        [stg].[ContractAwards]
)

SELECT
    COUNT(*) AS TotalRecords,

    SUM(CASE
        WHEN CalculatedFiscalYear <> ReportedFiscalYear
        THEN 1 ELSE 0
    END) AS FiscalYearMismatches,

    SUM(CASE
        WHEN CalculatedFiscalQuarter <> ReportedFiscalQuarter
        THEN 1 ELSE 0
    END) AS FiscalQuarterMismatches,

    SUM(CASE
        WHEN CalculatedFiscalYear <> ReportedFiscalYear
         AND CalculatedFiscalQuarter <> ReportedFiscalQuarter
        THEN 1 ELSE 0
    END) AS BothMismatchTypes,

    SUM(CASE
        WHEN CalculatedFiscalYear <> ReportedFiscalYear
          OR CalculatedFiscalQuarter <> ReportedFiscalQuarter
        THEN 1 ELSE 0
    END) AS TotalAffectedRecords

FROM
    FiscalValidation;
GO


SELECT
    COUNT(*) AS TotalRecords,
    SUM(CASE
        WHEN Award_Date IS NULL THEN 1 ELSE 0
    END) AS MissingAwardDates,
    SUM(CASE
        WHEN Quarter_and_Fiscal_Year IS NULL
          OR TRIM(Quarter_and_Fiscal_Year) = ''
        THEN 1 ELSE 0
    END) AS MissingFiscalPeriods,
    SUM(CASE
        WHEN Quarter_and_Fiscal_Year IS NOT NULL
         AND (
             TRY_CONVERT(INT,
                 SUBSTRING(TRIM(Quarter_and_Fiscal_Year), 2, 1)
             ) NOT BETWEEN 1 AND 4
             OR TRY_CONVERT(INT,
                 RIGHT(TRIM(Quarter_and_Fiscal_Year), 2)
             ) IS NULL
         )
        THEN 1 ELSE 0
    END) AS InvalidFiscalPeriodLabels
FROM
    [stg].[ContractAwards];
GO