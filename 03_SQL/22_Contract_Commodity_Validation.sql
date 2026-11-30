
/*
    WorldBankVBI
    Script: 22_Contract_Commodity_Validation.sql

    Purpose:
    Validate commodity classification for an individual
    contract award against the SQL dimensional model.

    Issue:
    Power BI tooltip displayed AUDIO VISUAL instead of
    MEDICAL for the $222M Cigna contract award.

    Finding:
    SQL confirmed correct commodity classification.
    ContractAwardKey: 788
    CommodityKey: 31
    StandardizedCommodityCategory: MEDICAL
    ReportingGroup: Healthcare & Medical

    Root Cause:
    Power BI filter context under single-direction
    dimension-to-fact relationships.

    Resolution:
    Created a DAX tooltip measure using CALCULATE,
    SELECTEDVALUE and CROSSFILTER (BOTH), preserving
    the existing star schema relationships.

    Validation:
    Power BI tooltip subsequently displayed MEDICAL.
*/

USE WorldBankVBI;
GO

SELECT
    f.*,
    c.*
FROM fact.FactContractAwards AS f
LEFT JOIN dim.DimCommodity AS c
    ON f.CommodityKey = c.CommodityKey
WHERE f.ContractAwardKey = 788;
