# E-Commerce Company SQL Case Study

## Overview
An entry-level MySQL data analysis project exploring e-commerce sales, customer activity, product performance, monthly trends, and unit demand across four business verticals: **Customer Insights**, **Product Analysis**, **Sales Optimization**, and **Inventory Management**.

## Problem Statement
The case study provides an open-ended e-commerce business scenario rather than fixed query prompts, requiring independent data exploration, data quality verification, and analytical SQL queries to support decisions across marketing, product, sales, and inventory/supply operations.

## Dataset & Schema
The analysis uses four tables covering orders from **2023-03-06** to **2024-02-24**:
- `customers` (100 rows): `customer_id`, `name`, `location` (10 cities)
- `products` (8 rows): `product_id`, `name`, `category` (3 categories: `Electronics`, `Photography`, `Wearable Tech`), `price`
- `orders` (200 rows): `order_id`, `order_date`, `customer_id`, `total_amount`
- `order_details` / `orderdetails` (519 rows): `order_id`, `product_id`, `quantity`, `price_per_unit`

Derived working tables created in the script: `stg_orders` (adds `order_month`) and `stg_orderdetails` (adds `line_revenue = quantity * price_per_unit`).

## Data Quality & Integrity Checks
- **Nulls & Non-Positive Values:** Verified `0` NULLs across all columns and `0` rows with `<= 0` prices, quantities, or totals.
- **Referential Integrity & Reconciliation:** Verified `0` duplicate `order_id`s in `orders`, `0` orphaned foreign keys, and `0` mismatches between `orders.total_amount` and `SUM(quantity * price_per_unit)` across all 200 orders (`19,783,000` total revenue).
- **Duplicate Line Items:** Identified `24` identical line-item combinations (`48` rows) and `131` rows sharing `order_id` + `product_id`. Because all 200 order totals reconcile cleanly with `0` discrepancies, raw rows are left untouched rather than deleted without business confirmation.

## Key Findings
- **Overall Performance:** `19,783,000` total revenue across `200` orders (`1,033` total units) and `98,915.00` average order value.
- **Customer Activity:** `84` of `100` registered customers placed orders (`58` repeat buyers with more than one order, `26` single-order buyers), while `16` customers have `0` orders. `Chennai` generated the highest city revenue (`3,890,000`) and `Mumbai` the lowest (`1,164,000`).
- **Products & Categories:** `Electronics` generated the highest category revenue (`12,758,000` across `5` products and `633` units), led individually by `Laptop 15" Pro` (`7,560,000` revenue, `126` units) and `Digital SLR Camera` (`6,040,000` revenue, `151` units). Lower-priced items like `Wireless Earbuds` (`130` units, `390,000` revenue) show high unit volume relative to revenue.
- **Monthly Trends:** Monthly revenue peaked in `2023-09` (`2,927,000` across `24` orders) and was lowest in `2024-02` (`396,000` across `9` orders).

## SQL Concepts Demonstrated
- `SELECT`, `DISTINCT`, `WHERE`, `GROUP BY`, `HAVING`, `ORDER BY`, `LIMIT`
- `INNER JOIN` and `LEFT JOIN`
- Aggregate functions (`COUNT`, `COUNT(DISTINCT ...)`, `SUM`, `AVG`, `MIN`, `MAX`, `ROUND`)
- Conditional aggregation (`SUM(CASE WHEN ... THEN 1 ELSE 0 END)`), `CASE` tiers, `COALESCE`, `DATE_FORMAT`, and `UNION ALL`

## Repository Structure
```text
ecommerce-sql-case-study/
├── README.md
├── sql/
│   └── ecommerce_case_study_analysis.sql
└── data/
    ├── customers.csv
    ├── products.csv
    ├── orders.csv
    └── order_details.csv
