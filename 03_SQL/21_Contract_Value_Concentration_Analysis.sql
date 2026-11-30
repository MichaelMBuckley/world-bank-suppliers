USE WorldBankVBI;
GO

SELECT
    d.FiscalYear,
    COUNT(*) AS TotalContractAwards,
    SUM(f.AwardAmountUSD) AS TotalContractValue,

    SUM(CASE
        WHEN f.AwardAmountUSD >= 10000000
        THEN 1 ELSE 0
    END) AS Contracts10MPlus,

    SUM(CASE
        WHEN f.AwardAmountUSD >= 10000000
        THEN f.AwardAmountUSD ELSE 0
    END) AS ContractValue10MPlus,

    CAST(
        100.0 * SUM(CASE
            WHEN f.AwardAmountUSD >= 10000000
            THEN f.AwardAmountUSD ELSE 0
        END)
        / NULLIF(SUM(f.AwardAmountUSD), 0)
        AS DECIMAL(10,2)
    ) AS ContractValue10MPlusPct

FROM fact.FactContractAwards AS f
INNER JOIN dim.DimDate AS d
    ON f.DateKey = d.DateKey

WHERE d.FiscalYear IN (2019, 2020)
    AND f.AwardAmountUSD >= 250000

GROUP BY d.FiscalYear
ORDER BY d.FiscalYear;


SELECT
    d.FiscalYear,
    s.SupplierName,
    f.AwardDate,
    f.AwardAmountUSD
FROM fact.FactContractAwards AS f
INNER JOIN dim.DimDate AS d
    ON f.DateKey = d.DateKey
INNER JOIN dim.DimSupplier AS s
    ON f.SupplierKey = s.SupplierKey
WHERE d.FiscalYear IN (2019, 2020)
    AND f.AwardAmountUSD >= 10000000
ORDER BY
    d.FiscalYear,
    f.AwardAmountUSD DESC;


SELECT
    Award_Date,
    Quarter_and_Fiscal_Year,
    Supplier,
    Commodity_Category,
    Contract_Description,
    Selection_Number,
    Contract_Award_Amount_USD
FROM raw.ContractAwards
WHERE TRY_CONVERT(
    DECIMAL(19,2),
    Contract_Award_Amount_USD
) >= 10000000
ORDER BY TRY_CONVERT(
    DECIMAL(19,2),
    Contract_Award_Amount_USD
) DESC;