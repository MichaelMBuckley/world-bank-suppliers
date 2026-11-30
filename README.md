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

[![Executive Overview](09_Screenshots/executive-overview.png)](https://app.powerbi.com/view?r=eyJrIjoiZGNiYWMxYzctYzVjNy00Mzg0LTliYjEtNzJiOWE3MTczYzRmIiwidCI6IjY1MTA0NDc2LTA4ZDUtNDg1YS1hNDkwLTBlMWE1NmQ3NzI4MiIsImMiOjZ9)

*Click the dashboard image to open the live interactive Power BI report.*
