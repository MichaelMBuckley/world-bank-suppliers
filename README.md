# World Bank Supplier Procurement Analytics

End-to-end supplier procurement analytics using SQL Server, dimensional modeling, DAX, and Power BI with World Bank Group public data.

## Live Interactive Dashboard

**[View the Power BI Dashboard](https://app.powerbi.com/view?r=eyJrIjoiZGNiYWMxYzctYzVjNy00Mzg0LTliYjEtNzJiOWE3MTczYzRmIiwidCI6IjY1MTA0NDc2LTA4ZDUtNDg1YS1hNDkwLTBlMWE1NmQ3NzI4MiIsImMiOjZ9)**
> Independent business intelligence portfolio project. Not affiliated with, sponsored by, or endorsed by the World Bank Group.

## Project Overview

This project analyzes World Bank Group corporate procurement contract awards to evaluate supplier participation, contract value distribution, supplier concentration, geographic patterns, and data quality.

The solution was developed as an end-to-end business intelligence project, using SQL Server for data ingestion, staging, cleansing, transformation, and validation; a dimensional model for analytical reporting; and DAX and Power BI for measures, visualization, and interactive analysis.

The analysis covers 3,584 contract awards of $250K or greater, representing $2.66 billion in contract value across 2,276 suppliers.

## Key Findings

- **Supplier participation is highly fragmented:** 74.8% of suppliers received only one contract, while the top 10 suppliers account for 26.1% of total contract value.
- **Contract values are strongly right-skewed:** Average contract value is $742K compared with a median of $384K, with individual awards reaching $222M.
- **Consulting & Advisory dominates contract value:** The reporting group accounts for 63.3% of total analytical contract value.
- **Contract value is geographically concentrated:** U.S. suppliers account for 41.9% of total contract value.

## Dashboard Preview

[![Executive Summary](09_Screenshots/executive-summary.png)](https://app.powerbi.com/view?r=eyJrIjoiZGNiYWMxYzctYzVjNy00Mzg0LTliYjEtNzJiOWE3MTczYzRmIiwidCI6IjY1MTA0NDc2LTA4ZDUtNDg1YS1hNDkwLTBlMWE1NmQ3NzI4MiIsImMiOjZ9&pageName=c82a4a520e8a4c059245)

*Click the dashboard image to open the live interactive Power BI report.*

## Report Pages

The Power BI report contains six analytical and documentation pages:

1. [Executive Summary](09_Screenshots/executive-summary.png)
2. [Supplier Concentration & Lifecycle](09_Screenshots/supplier-concentration-and-lifecycle.png)
3. [Contract Value & Distribution](09_Screenshots/contract-value-and-distribution.png)
4. [Supplier Geographic Distribution](09_Screenshots/supplier-geographic-distribution.png)
5. [Data Quality & Governance](09_Screenshots/data-quality-and-governance.png)
6. [About | Data Sources & Methodology](09_Screenshots/about.png)

**[Explore the live interactive Power BI report](https://app.powerbi.com/view?r=eyJrIjoiZGNiYWMxYzctYzVjNy00Mzg0LTliYjEtNzJiOWE3MTczYzRmIiwidCI6IjY1MTA0NDc2LTA4ZDUtNDg1YS1hNDkwLTBlMWE1NmQ3NzI4MiIsImMiOjZ9)**

## Technical Architecture

The project follows a layered business intelligence workflow designed to separate raw source data, transformation logic, analytical modeling, and presentation.

**World Bank Public Data**  
↓  
**SQL Server Ingestion & Staging**  
↓  
**Data Cleansing, Standardization & Validation**  
↓  
**Dimensional Model (Fact & Dimension Tables)**  
↓  
**Power BI Semantic Model & DAX Measures**  
↓  
**Interactive Power BI Reporting**

### Power BI Semantic Model

The semantic model implements a star schema consisting of
one contract awards fact table, five supporting dimensions,
a centralized measures table, and a disconnected supplier
contract frequency bands table.

![Power BI Semantic Model - Star Schema](07_Documentation/Star_Schema.png)

#### DAX Measures

The semantic model contains 31 documented DAX measures
supporting financial analysis, supplier concentration,
supplier lifecycle, time intelligence, and data governance.

[View the complete DAX measure documentation](07_Documentation/DAX_Measures.md)

### Technology Stack

- **SQL Server** — data ingestion, staging, cleansing, transformation, and validation
- **Dimensional Modeling** — star schema comprising one contract-award fact table and five supporting dimensions
- **Power Query** — final data preparation and integration within Power BI
- **DAX** — centralized analytical measures and calculated logic
- **Power BI** — semantic modeling, visualization, filtering, and interactive reporting

### Analytical Design

The reporting model supports analysis across:

- Supplier concentration and participation
- Supplier lifecycle behavior
- Contract award value and distribution
- Commodity reporting groups
- Supplier geography
- Fiscal-year trends
- Data quality and source-data governance

## Data Source & Methodology

### Data Source

- **Publisher:** World Bank Group
- **Dataset:** [Corporate Procurement Contract Awards (DS00028)](https://financesone.worldbank.org/corporate-procurement-contract-awards/DS00028)
- **Classification:** Public
- **License:** [Creative Commons Attribution 4.0 International (CC BY 4.0)](https://creativecommons.org/licenses/by/4.0/)
- **Source Dataset:** 4,799 records | 13 fields
- **Data Through:** June 30, 2026
- **Reporting Period:** FY2014–FY2026

The source dataset contains corporate procurement contract awards executed by the World Bank Group under its Corporate Procurement Procedures.

### Analytical Scope

The business analysis uses contract awards of **$250,000 or greater** across FY2014–FY2026.

Beginning in Q3 FY2025, the source reporting threshold changed from $250K to $100K. The analytical model maintains the $250K threshold across the full reporting period to preserve comparability over time.

The complete source dataset is retained separately from the standardized analytical population for reconciliation and data-quality analysis.

Contract values represent awarded contract amounts,
not actual expenditures. Supplier analysis evaluates
participation, concentration, frequency, and lifecycle
rather than contractual performance.

### Data Preparation

Source data was cleansed, standardized, transformed, and modeled for independent analysis. The workflow includes:

- Duplicate identification and removal
- Supplier and country standardization
- Commodity grouping
- Fiscal-year derivation
- Missing-value analysis
- Source-to-model reconciliation
- Fact and dimension table construction

### Data Integrity & Validation

| Validation Metric | Result |
|---|---:|
| Original Source Records | 4,799 |
| Duplicate Records Removed | 1 |
| Validated Source Records | 4,798 |
| Total Disclosed Contract Value | $2,774,081,039.49 |
| Financial Reconciliation Variance | $0.00 |
| Records Missing Contract Amounts | 499 |
| Fiscal-Period Mismatches | 78 (1.63%) |
| Analytical Contract Awards | 3,584 |
| Analytical Contract Value | $2,659,231,785.46 |

## SQL Implementation

The SQL implementation is organized as a 22-script build and validation sequence covering the complete analytical pipeline.

### Pipeline Stages

1. **Raw Data & Profiling** — source validation, missing-value analysis, duplicate detection, and contract-grain investigation
2. **Staging & Data Quality** — cleaned staging data, fiscal-period validation, and reusable data-quality logic
3. **Dimensional Modeling** — supplier, commodity, country, date, and reporting-basis dimensions
4. **Fact Table Construction** — contract-award fact table with surrogate keys and enforced dimensional relationships
5. **Standardization** — supplier-country resolution, commodity reporting groups, and geographic classification
6. **Model Validation** — source-to-model reconciliation, relationship integrity, and Power BI readiness checks
7. **Analytical Validation** — investigation of contract-value concentration and report-level classification issues

**[View the complete SQL implementation](03_SQL/)**
