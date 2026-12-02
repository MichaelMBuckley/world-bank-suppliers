# DAX Measures | World Bank Supplier Procurement Analytics

## Overview

This reference documents all 31 measures in the `_Measures` table of the WorldBankVBI Power BI semantic model. Measures are grouped by analytical function. Names and expressions are preserved from the model export; business-purpose descriptions are explanatory documentation.

Business analysis uses contract awards of $250K or greater for FY2014–FY2026. Data quality analysis retains the broader source scope. Measures generally respect the active filter context; individual expressions may modify it. Contract values represent awarded amounts, not actual expenditures. Supplier lifecycle is based on observed award history, not contractual performance.

## Measure Inventory

| Category | Count |
| --- | ---: |
| Foundational Contract & Supplier Metrics | 6 |
| Supplier Concentration & Frequency | 5 |
| Supplier Lifecycle Analysis | 6 |
| Time Intelligence & Historical Comparisons | 5 |
| Data Quality & Governance | 5 |
| Supporting & Reporting Measures | 4 |
| **Total** | **31** |

## Foundational Contract & Supplier Metrics

### Total Contract Awards

**Business purpose:** Counts contract award records in the current filter context.

```dax
Total Contract Awards =
COUNTROWS ( 'fact FactContractAwards' )
```

### Total Contract Value

**Business purpose:** Sums disclosed contract award amounts in USD.

```dax
Total Contract Value =
SUM ( 'fact FactContractAwards'[AwardAmountUSD] )
```

### Unique Suppliers

**Business purpose:** Counts distinct supplier keys represented in contract awards.

```dax
Unique Suppliers =
DISTINCTCOUNT ( 'fact FactContractAwards'[SupplierKey] )
```

### Avg Contract Value

**Business purpose:** Calculates average value using only awards with disclosed amounts.

```dax
Avg Contract Value =
DIVIDE (
    [Total Contract Value],
    CALCULATE (
        [Total Contract Awards],
        NOT ISBLANK (
            'fact FactContractAwards'[AwardAmountUSD]
        )
    )
)
```

### Median Contract Value

**Business purpose:** Returns the median disclosed contract amount.

```dax
Median Contract Value =
MEDIAN ( 'fact FactContractAwards'[AwardAmountUSD] )
```

### Largest Contract Value

**Business purpose:** Returns the largest contract amount.

```dax
Largest Contract Value =
MAX ( 'fact FactContractAwards'[AwardAmountUSD] )
```

## Supplier Concentration & Frequency

### Top 1 Supplier Value Share %

**Business purpose:** Divides the largest selected supplier value by contract value in the current context.

```dax
Top 1 Supplier Value Share % =
VAR TopSupplierValue =
    MAXX (
        ALLSELECTED ( 'dim DimSupplier'[SupplierKey] ),
        [Total Contract Value]
    )
RETURN
    DIVIDE (
        TopSupplierValue,
        [Total Contract Value]
    )
```

### Top 10 Supplier Value Shr

**Business purpose:** Calculates the share of selected contract value attributable to the highest-value supplier names; ties at the cutoff may include additional names.

```dax
Top 10 Supplier Value Shr =
VAR Top10Value =
    SUMX (
        TOPN (
            10,
            ALLSELECTED ( 'dim DimSupplier'[SupplierName] ),
            [Total Contract Value],
            DESC
        ),
        [Total Contract Value]
    )
RETURN
    DIVIDE (
        Top10Value,
        CALCULATE (
            [Total Contract Value],
            ALLSELECTED ( 'dim DimSupplier'[SupplierName] )
        )
    )
```

### Suppliers with One Award

**Business purpose:** Counts suppliers with exactly one award in the current context.

```dax
Suppliers with One Award =
COUNTROWS (
    FILTER (
        VALUES ( 'dim DimSupplier'[SupplierKey] ),
        CALCULATE (
            COUNTROWS ( 'fact FactContractAwards' )
        ) = 1
    )
)
```

### Suppliers with One Award %

**Business purpose:** Calculates the proportion of suppliers with exactly one award.

```dax
Suppliers with One Award % =
DIVIDE (
    [Suppliers with One Award],
    [Unique Suppliers]
)
```

### Suppliers by Contract Frequency Band

**Business purpose:** Counts suppliers whose award frequency falls within the selected disconnected frequency band.

```dax
Suppliers by Contract Frequency Band =
VAR MinContracts =
    SELECTEDVALUE (
        '_Supplier Contract Frequency Bands'[Min Contract Count]
    )
VAR MaxContracts =
    SELECTEDVALUE (
        '_Supplier Contract Frequency Bands'[Max Contract Count]
    )
RETURN
    COUNTROWS (
        FILTER (
            VALUES ( 'dim DimSupplier'[SupplierKey] ),
            VAR ContractCount =
                CALCULATE (
                    COUNTROWS ( 'fact FactContractAwards' )
                )
            RETURN
                ContractCount >= MinContracts
                    && ContractCount <= MaxContracts
        )
    )
```

## Supplier Lifecycle Analysis

### Repeat Suppliers

**Business purpose:** Counts suppliers present in both the current and prior-year date contexts.

```dax
Repeat Suppliers =
VAR CurrentSuppliers =
    VALUES ( 'fact FactContractAwards'[SupplierKey] )

VAR PriorYearSuppliers =
    CALCULATETABLE (
        VALUES ( 'fact FactContractAwards'[SupplierKey] ),
        DATEADD ( 'dim DimDate'[FullDate], -1, YEAR )
    )

RETURN
    COUNTROWS (
        INTERSECT (
            CurrentSuppliers,
            PriorYearSuppliers
        )
    )
```

### Continuing Suppliers

**Business purpose:** References the repeat supplier count for lifecycle reporting.

```dax
Continuing Suppliers =
[Repeat Suppliers]
```

### Repeat Supplier Rate

**Business purpose:** Calculates the proportion of current suppliers also present in the prior-year date context.

```dax
Repeat Supplier Rate =
VAR CurrentSuppliers =
    VALUES ( 'fact FactContractAwards'[SupplierKey] )

VAR PriorYearSuppliers =
    CALCULATETABLE (
        VALUES ( 'fact FactContractAwards'[SupplierKey] ),
        DATEADD ( 'dim DimDate'[FullDate], -1, YEAR )
    )

VAR RepeatSuppliers =
    COUNTROWS (
        INTERSECT (
            CurrentSuppliers,
            PriorYearSuppliers
        )
    )

RETURN
    DIVIDE (
        RepeatSuppliers,
        COUNTROWS ( CurrentSuppliers )
    )
```

### First-Time Suppliers

**Business purpose:** Counts suppliers in the selected fiscal year with no awards in earlier fiscal years under the remaining filters. Returns blank without a single fiscal year.

```dax
First-Time Suppliers =
VAR CurrentFY =
    SELECTEDVALUE ( 'dim DimDate'[FiscalYear] )

VAR CurrentSuppliers =
    VALUES ( 'fact FactContractAwards'[SupplierKey] )

VAR PriorSuppliers =
    CALCULATETABLE (
        VALUES ( 'fact FactContractAwards'[SupplierKey] ),
        REMOVEFILTERS ( 'dim DimDate' ),
        'dim DimDate'[FiscalYear] < CurrentFY
    )

RETURN
    IF (
        NOT ISBLANK ( CurrentFY ),
        COUNTROWS (
            EXCEPT (
                CurrentSuppliers,
                PriorSuppliers
            )
        )
    )
```

### New Suppliers

**Business purpose:** Counts current suppliers not present in the prior-year context, including potentially reactivated suppliers.

```dax
New Suppliers =
VAR CurrentSuppliers =
    DISTINCTCOUNT (
        'fact FactContractAwards'[SupplierKey]
    )
RETURN
    CurrentSuppliers - [Repeat Suppliers]
```

### Reactivated Suppliers

**Business purpose:** Calculates suppliers that are neither first-time nor continuing suppliers in a single fiscal year.

```dax
Reactivated Suppliers =
VAR CurrentSuppliers =
    [Unique Suppliers]

VAR FirstTimeSuppliers =
    [First-Time Suppliers]

VAR ContinuingSuppliers =
    [Continuing Suppliers]

RETURN
    IF (
        HASONEVALUE ( 'dim DimDate'[FiscalYear] ),
        CurrentSuppliers
            - FirstTimeSuppliers
            - ContinuingSuppliers
    )
```

## Time Intelligence & Historical Comparisons

### Award Value PY

**Business purpose:** Returns contract value for the prior-year date context.

```dax
Award Value PY =
CALCULATE (
    [Total Contract Value],
    DATEADD (
        'dim DimDate'[FullDate],
        -1,
        YEAR
    )
)
```

### Award Value YoY %

**Business purpose:** Calculates year-over-year change in contract value.

```dax
Award Value YoY % =
DIVIDE (
    [Total Contract Value] - [Award Value PY],
    [Award Value PY]
)
```

### All Reported Awards YoY %

**Business purpose:** Calculates year-over-year change in award counts subject to existing filters.

```dax
All Reported Awards YoY % =
VAR CurrentAwards =
    [Total Contract Awards]

VAR PriorAwards =
    CALCULATE (
        [Total Contract Awards],
        DATEADD ( 'dim DimDate'[FullDate], -1, YEAR )
    )

RETURN
    DIVIDE (
        CurrentAwards - PriorAwards,
        PriorAwards
    )
```

### Comparable Awards YoY %

**Business purpose:** Calculates year-over-year change in awards of $250K or greater.

```dax
Comparable Awards YoY % =
VAR CurrentAwards =
    [Contract Awards $250K+]

VAR PriorAwards =
    CALCULATE (
        [Contract Awards $250K+],
        DATEADD ( 'dim DimDate'[FullDate], -1, YEAR )
    )

RETURN
    DIVIDE (
        CurrentAwards - PriorAwards,
        PriorAwards
    )
```

### Normalized ($250K+) Awards YoY %

**Business purpose:** Calculates the same normalized year-over-year award count change as Comparable Awards YoY %.

```dax
Normalized ($250K+) Awards YoY % =
VAR CurrentAwards =
    [Contract Awards $250K+]

VAR PriorAwards =
    CALCULATE (
        [Contract Awards $250K+],
        DATEADD ( 'dim DimDate'[FullDate], -1, YEAR )
    )

RETURN
    DIVIDE (
        CurrentAwards - PriorAwards,
        PriorAwards
    )
```

## Data Quality & Governance

### Country Conflict Awards

**Business purpose:** Counts award records associated with country code XX.

```dax
Country Conflict Awards =
CALCULATE (
    COUNTROWS ( 'fact FactContractAwards' ),
    'dim DimCountry'[CountryCode] = "XX"
)
```

### Country Conflict Award Value

**Business purpose:** Returns disclosed contract value associated with country code XX.

```dax
Country Conflict Award Value =
CALCULATE (
    [Total Contract Value],
    'dim DimCountry'[CountryCode] = "XX"
)
```

### Country Conflict Award Value %

**Business purpose:** Divides country-conflict award value by total contract value, returning zero when division is undefined.

```dax
Country Conflict Award Value % =
DIVIDE (
    [Country Conflict Award Value],
    [Total Contract Value],
0
)
```

### Missing Award Amounts

**Business purpose:** Counts contract awards with blank award amounts.

```dax
Missing Award Amounts =
CALCULATE (
    COUNTROWS ( 'fact FactContractAwards' ),
    ISBLANK ( 'fact FactContractAwards'[AwardAmountUSD] )
)
```

### Missing Award Amount %

**Business purpose:** Calculates the proportion of awards with missing amounts.

```dax
Missing Award Amount % =
DIVIDE (
    [Missing Award Amounts],
    [Total Contract Awards],
0
)
```

## Supporting & Reporting Measures

### Contract Awards $250K+

**Business purpose:** Counts awards of $250K or greater while retaining existing filters.

```dax
Contract Awards $250K+ =
CALCULATE (
    [Total Contract Awards],
    KEEPFILTERS (
        'fact FactContractAwards'[AwardAmountUSD] >= 250000
    )
)
```

### Contract Commodity Category

**Business purpose:** Returns the single standardized commodity category in context using bidirectional filtering for this calculation.

```dax
Contract Commodity Category =
CALCULATE (
    SELECTEDVALUE (
        'dim DimCommodity'[StandardizedCommodityCategory]
    ),
    CROSSFILTER (
        'dim DimCommodity'[CommodityKey],
        'fact FactContractAwards'[CommodityKey],
        BOTH
    )
)
```

### Latest Award Date

**Business purpose:** Returns the latest award date after removing filters.

```dax
Latest Award Date =
CALCULATE (
    MAX ( 'fact FactContractAwards'[AwardDate] ),
    REMOVEFILTERS ()
)
```

### Supplier Countries

**Business purpose:** Counts distinct supplier country keys, excluding XX and blank country names while retaining existing filters.

```dax
Supplier Countries =
CALCULATE (
    DISTINCTCOUNT ( 'fact FactContractAwards'[CountryKey] ),
    KEEPFILTERS ( 'dim DimCountry'[CountryCode] <> "XX" ),
    KEEPFILTERS ( NOT ISBLANK ( 'dim DimCountry'[CountryName] ) )
)
```

## Implementation Notes

- `Comparable Awards YoY %` and `Normalized ($250K+) Awards YoY %` are equivalent expressions retained as implemented.
- `Continuing Suppliers` references `Repeat Suppliers`.
- `New Suppliers` is not synonymous with `First-Time Suppliers`: the former can include reactivated suppliers.
- First-time status is relative to available award history and applicable filters.
- Country code `XX` represents Unknown / Country Conflict in the country dimension.
- Format strings and display labels are not documented here; the supplied export contained measure names and expressions.

[Return to project README](../README.md)
