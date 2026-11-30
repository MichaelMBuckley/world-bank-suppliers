/*
    World Bank Supplier Procurement Analytics
    Script: 05_Create_DataQuality_View.sql
    Purpose:
        Create a reusable data-quality view that compares reported
        fiscal periods with fiscal periods calculated from award dates
        using a July 1–June 30 fiscal calendar.

    Notes:
        - Original staging data is preserved.
        - No source records are modified.
        - CREATE OR ALTER allows the view definition to be updated.
*/

USE [WorldBankVBI];
GO

CREATE OR ALTER VIEW [stg].[vw_ContractAwards_DataQuality]
AS

WITH FiscalCalculations AS
(
    SELECT
        *,

        YEAR(Award_Date)
            + CASE
                WHEN MONTH(Award_Date) >= 7 THEN 1
                ELSE 0
              END AS CalculatedFiscalYear,

        CASE
            WHEN MONTH(Award_Date) BETWEEN 7 AND 9 THEN 1
            WHEN MONTH(Award_Date) BETWEEN 10 AND 12 THEN 2
            WHEN MONTH(Award_Date) BETWEEN 1 AND 3 THEN 3
            WHEN MONTH(Award_Date) BETWEEN 4 AND 6 THEN 4
        END AS CalculatedFiscalQuarter,

        TRY_CONVERT(
            INT,
            RIGHT(TRIM(Quarter_and_Fiscal_Year), 2)
        ) + 2000 AS ReportedFiscalYear,

        TRY_CONVERT(
            INT,
            SUBSTRING(TRIM(Quarter_and_Fiscal_Year), 2, 1)
        ) AS ReportedFiscalQuarter

    FROM
        [stg].[ContractAwards]
),

FiscalValidation AS
(
    SELECT
        *,

        CASE
            WHEN Award_Date IS NULL
              OR ReportedFiscalYear IS NULL
              OR CalculatedFiscalYear IS NULL
            THEN NULL
            WHEN CalculatedFiscalYear <> ReportedFiscalYear
            THEN 1
            ELSE 0
        END AS FiscalYearMismatchFlag,

        CASE
            WHEN Award_Date IS NULL
              OR ReportedFiscalQuarter NOT BETWEEN 1 AND 4
              OR ReportedFiscalQuarter IS NULL
            THEN NULL
            WHEN CalculatedFiscalQuarter <> ReportedFiscalQuarter
            THEN 1
            ELSE 0
        END AS FiscalQuarterMismatchFlag

    FROM
        FiscalCalculations
)

SELECT
    *,

    CASE
        WHEN FiscalYearMismatchFlag = 1
          OR FiscalQuarterMismatchFlag = 1
        THEN 1
        WHEN FiscalYearMismatchFlag IS NULL
          OR FiscalQuarterMismatchFlag IS NULL
        THEN NULL
        ELSE 0
    END AS FiscalPeriodMismatchFlag

FROM
    FiscalValidation;
GO


SELECT
    COUNT(*) AS TotalRecords,
    SUM(FiscalYearMismatchFlag) AS FiscalYearMismatches,
    SUM(FiscalQuarterMismatchFlag) AS FiscalQuarterMismatches,
    SUM(FiscalPeriodMismatchFlag) AS TotalAffectedRecords
FROM
    [stg].[vw_ContractAwards_DataQuality];
GO