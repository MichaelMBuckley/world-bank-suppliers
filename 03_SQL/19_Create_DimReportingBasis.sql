USE WorldBankVBI;
GO

CREATE TABLE [dim].[DimReportingBasis]
(
    ReportingBasisKey INT NOT NULL,
    ReportingBasis VARCHAR(50) NOT NULL,
    SortOrder INT NOT NULL,

    CONSTRAINT PK_DimReportingBasis
        PRIMARY KEY (ReportingBasisKey)
);
GO

INSERT INTO [dim].[DimReportingBasis]
(
    ReportingBasisKey,
    ReportingBasis,
    SortOrder
)
VALUES
    (1, '$250K+',      1),
    (2, 'Below $250K', 2),
    (3, 'Undisclosed', 3);
GO

-- Validate dimension records
SELECT *
FROM [dim].[DimReportingBasis]
ORDER BY SortOrder;
GO


ALTER TABLE [fact].[FactContractAwards]
ADD ReportingBasisKey INT NULL;
GO

UPDATE [fact].[FactContractAwards]
SET ReportingBasisKey =
    CASE
        WHEN AwardAmountUSD IS NULL THEN 3
        WHEN AwardAmountUSD < 250000 THEN 2
        ELSE 1
    END;
GO


SELECT
    d.ReportingBasisKey,
    d.ReportingBasis,
    COUNT(f.ContractAwardKey) AS ContractAwards,
    SUM(f.AwardAmountUSD) AS TotalAwardValue
FROM [dim].[DimReportingBasis] AS d
LEFT JOIN [fact].[FactContractAwards] AS f
    ON d.ReportingBasisKey = f.ReportingBasisKey
GROUP BY
    d.ReportingBasisKey,
    d.ReportingBasis
ORDER BY
    d.ReportingBasisKey;
GO


ALTER TABLE [fact].[FactContractAwards]
ALTER COLUMN ReportingBasisKey INT NOT NULL;
GO

ALTER TABLE [fact].[FactContractAwards]
WITH CHECK ADD CONSTRAINT FK_FactContractAwards_DimReportingBasis
    FOREIGN KEY (ReportingBasisKey)
    REFERENCES [dim].[DimReportingBasis] (ReportingBasisKey);
GO