USE WorldBankVBI;
GO

ALTER TABLE [dim].[DimCountry]
ADD Continent NVARCHAR(50);
GO

UPDATE [dim].[DimCountry]
SET Continent =
    CASE
        WHEN CountryCode IN (
            'DZ','AO','BJ','BW','BF','BI','CV','CM',
            'CF','TD','KM','CG','CI','CD','EG','ET',
            'GA','GH','GN','KE','LS','LR','MG','MW',
            'ML','MU','MA','MZ','NA','NE','NG','RW',
            'SN','SL','SO','ZA','SS','SD','TZ','TG',
            'TN','UG','ZM','ZW'
        ) THEN 'Africa'

        WHEN CountryCode IN (
            'AF','AM','BH','BD','KH','CN','GE','HK',
            'IN','ID','IL','JP','JO','KZ','KG','LA',
            'LB','MY','MN','MM','NP','OM','PK','PH',
            'SA','SG','KR','LK','TW','TJ','TH','TL',
            'TR','AE','UZ','VN','PS','YE'
        ) THEN 'Asia'

        WHEN CountryCode IN (
            'AL','AT','BY','BE','BA','BG','HR','CZ',
            'DK','EE','FI','FR','DE','GI','GR','HU',
            'IS','IE','IT','XK','LV','LT','LU','MD',
            'ME','NL','MK','NO','PL','PT','RO','RU',
            'RS','SK','SI','ES','SE','CH','UA','GB'
        ) THEN 'Europe'

        WHEN CountryCode IN (
            'BB','BM','CA','KY','CR','DO','SV','GT',
            'HT','HN','JM','MX','NI','PA','TT','US'
        ) THEN 'North America'

        WHEN CountryCode IN (
            'AR','BO','BR','CL','CO','EC','PE','UY'
        ) THEN 'South America'

        WHEN CountryCode IN (
            'AU','FJ','PF','FM','NC','NZ','PG','SB','VU'
        ) THEN 'Oceania'

        WHEN CountryCode = 'XX'
            THEN 'Unknown / Country Conflict'

        ELSE 'Unclassified'
    END;
GO

SELECT
    Continent,
    COUNT(*) AS CountryCount
FROM [dim].[DimCountry]
GROUP BY Continent
ORDER BY Continent;