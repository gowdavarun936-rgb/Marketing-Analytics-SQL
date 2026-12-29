# Marketing Analytics & Database Analysis using SQL

## Project Overview

This project focuses on analysing digital marketing campaigns, customer acquisition, advertising expenditure, customer behaviour, sales performance and revenue using SQL and PostgreSQL.

The main objective is to understand how different marketing channels and campaigns perform, how customers interact with businesses, and how advertising investments contribute to revenue generation.

The project uses a relational database consisting of five interconnected tables: Campaigns, Customers, Ad Spend, Events and Orders. SQL queries are used to perform data profiling, data cleaning, data transformation, marketing KPI calculations, funnel analysis and customer retention analysis.

## Project Objectives

- Analyse marketing campaign performance.
- Understand customer acquisition across different marketing channels.
- Evaluate advertising expenditure and performance.
- Calculate important marketing KPIs.
- Analyse customer purchasing behaviour.
- Identify revenue trends and growth patterns.
- Perform customer funnel and cohort analysis.
- Maintain data accuracy through data cleaning and validation.
- Understand database relationships using an Entity Relationship Diagram (ERD).

## Database Structure

The project contains five main tables:

| Table Name | Description |
|---|---|
| campaigns | Stores campaign names, channels, dates and budgets. |
| customers | Contains customer information, signup dates, cities and acquisition campaigns. |
| ad_spend | Stores advertising impressions, clicks and spending details. |
| events | Records customer activities such as visits, add to cart, checkout and purchases. |
| orders | Contains order details, product categories, quantities, discounts and revenue. |

## Entity Relationship Diagram (ERD)

The database follows a relational structure with the following relationships:

- Campaigns → Customers (One-to-Many)
- Campaigns → Ad Spend (One-to-Many)
- Customers → Events (One-to-Many)
- Customers → Orders (One-to-Many logical relationship)

The ERD represents the connections between all five tables and helps understand how marketing campaign data is connected with customer activity and transactions.

## Technologies Used

- PostgreSQL
- SQL
- pgAdmin
- Relational Database Management System (RDBMS)

## SQL Concepts & Techniques Used

- SELECT, WHERE, GROUP BY and ORDER BY
- INNER JOIN and LEFT JOIN
- Aggregate Functions (COUNT, SUM, AVG)
- Common Table Expressions (CTEs)
- Subqueries
- CASE Statements
- Window Functions
- ROW_NUMBER()
- LAG()
- COALESCE() and NULLIF()
- Date and Time Functions
- Views
- Primary Keys and Foreign Keys
- Database Constraints

## Project Workflow

### 1. Data Profiling and Data Quality

Performed initial database analysis to understand the structure and quality of the available data.

- Checked total records in each table.
- Identified duplicate order IDs.
- Checked missing revenue and customer city values.
- Identified orders associated with non-existing customers.
- Checked inconsistent product categories and order statuses.
- Identified orders placed before customer signup dates.
- Analysed table grain and unique identifiers.

### 2. Data Cleaning and Reconciliation

Created a cleaned orders view using SQL to improve data consistency and reliability.

- Removed duplicate order records using ROW_NUMBER().
- Standardised product categories and order statuses.
- Handled missing revenue values using COALESCE().
- Recalculated missing revenue using quantity, unit price and discount percentage.
- Excluded orders without valid customer records.
- Removed orders placed before customer signup dates.
- Reconciled raw and cleaned order records.

### 3. Marketing KPI Analysis

Analysed marketing performance across different advertising channels.

Calculated important business metrics:

| KPI | Description |
|---|---|
| CTR | Click-Through Rate |
| CPC | Cost Per Click |
| ROAS | Return on Ad Spend |
| CAC | Customer Acquisition Cost |
| AOV | Average Order Value |
| Total Revenue | Total revenue from delivered orders |

Also analysed:
- Channel-wise advertising expenditure.
- Total impressions and clicks.
- Customer acquisition by marketing channel.
- Delivered orders and revenue.
- Campaign-wise revenue performance.
- Monthly revenue and month-over-month growth.

### 4. Customer Funnel Analysis

Analysed the customer journey across different stages:

1. Visit
2. Add to Cart
3. Checkout
4. Purchase

Calculated conversion percentages between each stage and compared overall conversion performance across marketing channels.

Also performed validation checks to identify inconsistencies between customer events and order records.

### 5. Cohort and Retention Analysis

Performed monthly customer cohort analysis using delivered orders.

- Identified customers based on their first delivered order month.
- Grouped customers into monthly cohorts.
- Tracked customer activity across subsequent months.
- Calculated Month 1, Month 2 and Month 3 retention percentages where data was available.
- Analysed repeat purchasing behaviour.

### 6. Database Relationships and Advanced SQL

Explored database architecture and relationships using SQL.

- Identified primary and foreign keys.
- Analysed one-to-many relationships.
- Examined table structures and column data types.
- Checked data uniqueness and nullability.
- Explored database constraints.
- Used SQL metadata tables to inspect database relationships.

## Key Learning Outcomes

Through this project, I gained practical experience in:

- Writing advanced SQL queries.
- Working with relational databases.
- Performing data cleaning and validation.
- Analysing marketing campaign performance.
- Calculating business and marketing KPIs.
- Using joins, CTEs and window functions.
- Performing customer funnel analysis.
- Understanding customer retention and cohort analysis.
- Converting raw data into meaningful business insights.

## Project Outcome

Successfully developed a SQL-based marketing analytics workflow to examine campaign effectiveness, advertising performance, customer acquisition, purchasing behaviour and revenue trends.

The project demonstrates how PostgreSQL and advanced SQL techniques can be used to manage relational datasets, improve data quality and generate useful insights for marketing and business analysis.

## Project Information

**Project Name:** Marketing Analytics & Database Analysis

**Domain:** Digital Marketing & Business Analytics

**Database:** PostgreSQL

**Language:** SQL

**Project Type:** Data Analytics

**Environment:** pgAdmin / PostgreSQL

---

**If you find this project useful, feel free to explore the repository and share your feedback.**
