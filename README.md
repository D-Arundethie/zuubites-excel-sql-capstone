<div align="center">

# ZuuBites · Excel + SQL Capstone

**Turning three messy system exports from a Sri Lankan cloud-kitchen brand into answers managers can act on.**

![Excel](https://img.shields.io/badge/Excel-Power%20Query-217346?logo=microsoftexcel&logoColor=white)
![SQL Server](https://img.shields.io/badge/SQL%20Server-T--SQL-CC2927?logo=microsoftsqlserver&logoColor=white)
![Analysis](https://img.shields.io/badge/Analysis-Q2%E2%80%93Q10%20complete-16a34a)
![Period](https://img.shields.io/badge/Data-Jan%202024%20%E2%80%93%20Dec%202025-2563eb)

</div>

---

## Contents

1. [Overview](#overview)
2. [Project Status](#project-status)
3. [Data Pipeline](#data-pipeline)
4. [Data Model](#data-model)
5. [Data Quality Profile](#data-quality-profile)
6. [Cleaning Method](#cleaning-method)
7. [Business Context](#business-context)
8. [Business Questions and Findings](#business-questions-and-findings)
9. [Business Rules](#business-rules)
10. [Project Timeline](#project-timeline)
11. [Repository Structure](#repository-structure)
12. [Branching Strategy](#branching-strategy)
13. [Reproducing the Analysis](#reproducing-the-analysis)
14. [Data Handling](#data-handling)

---

## Overview

ZuuBites cooks kottu, rice & curry, fried rice, burgers, short eats, desserts and drinks in **8 delivery-only kitchens**. It sells through **4 channels**: App, Web, Phone, and two aggregator platforms (TukEats and DashLK).

Until now, every report has been built by hand from system exports, and nobody trusts the numbers. This project takes every order from **1 Jan 2024 to 18 Dec 2025** and:

1. **Cleans** the raw exports in Excel and Power Query
2. **Loads** them into a SQL Server database, then validates them
3. **Answers** nine managers' questions with SQL and Excel
4. **Recommends** a decision in a short memo

### Headline results

| Measure | Result |
|---------|--------|
| Clean data set | 32,411 orders · 72,313 order lines · 5,600 customers |
| 2025 delivered orders | 18,305 |
| 2025 net revenue | Rs 59,928,441 (63% above 2024) |
| 2025 on-time delivery | 69.1% |
| Aggregator recommendation | Not yet (see Q10) |

| Tool | Used for |
|------|----------|
| Excel and Power Query | Profiling, cleaning, pivots, charts and the operations dashboard |
| SQL Server (T-SQL) | Database load, validation and the Q2 to Q7 and Q10 analysis |
| Word and PDF | Q10 memo to the Head of Growth |

---

## Project Status

| Stage | Status | What's done |
|-------|:------:|-------------|
| Data profiling | Done | 24 quality checks on the 3 raw files |
| Excel cleaning | Done | customers, orders and order_items cleaned; all three row checkpoints matched |
| Scorecard & Cleaning_Log | Done | 3 scorecard sheets and a 60-row cleaning log |
| SQL Server load | Done | all 5 tables loaded into the **ZuuBites** database |
| Validation script (Q01) | In progress | row counts and 2025 checkpoint queries written and column names fixed; the leftover-records section is still empty |
| SQL analysis (Q2 – Q7) | Done | one script per question in `SQL/`, one workbook per question in `Excel/` |
| Excel analysis & dashboard (Q8 – Q9) | Done | Q8 Kottu Tuesday workbook with recommendation; Q9 dashboard with slicers |
| Memo (Q10) | Done | 266-word memo (Word and PDF) plus `Q10_supporting.sql` |
| Answers sheet | Done | one finding per question in `Documentation/Answers.xlsx` |
| Combined submission workbook | To do | one `ZuuBites.xlsx` with the Scorecard, Cleaning_Log, Q2 – Q9 and Answers sheets |

---

## Data Pipeline

```mermaid
flowchart LR
    A[("Raw CSV exports<br/>orders · order_items · customers")] --> B["Excel + Power Query<br/>clean, dedupe, standardise"]
    R[("Reference files<br/>kitchens · menu_items")] --> C
    B --> C[("SQL Server<br/>ZuuBites database")]
    C --> D["Validate<br/>row counts + checkpoints"]
    D --> E["SQL analysis<br/>Q2 – Q7"]
    D --> F["Excel pivots & dashboard<br/>Q8 – Q9"]
    E --> G["Memo to Head of Growth<br/>Q10"]
    F --> G

    classDef done fill:#dcfce7,stroke:#16a34a,color:#000
    classDef active fill:#fff4d6,stroke:#d68910,color:#000
    class A,R,B,C,E,F,G done
    class D active
```

<sub>Green: complete · Amber: in progress (the Q01 validation script)</sub>

---

## Data Model

Five tables go into the `dbo` schema of the **ZuuBites** database.

```mermaid
erDiagram
    CUSTOMERS ||--o{ ORDERS : places
    KITCHENS  ||--o{ ORDERS : cooks
    ORDERS    ||--|{ ORDER_ITEMS : contains
    MENU_ITEMS ||--o{ ORDER_ITEMS : "sold as"

    CUSTOMERS {
        string customer_id PK
        string first_name
        string last_name
        string email
        string mobile
        string city
        date   signup_date
        string nic
    }
    KITCHENS {
        string kitchen_id PK
        string kitchen_name
        string district
        string province
        date   opened_date
    }
    ORDERS {
        string   order_id PK
        string   customer_id FK
        string   kitchen FK
        string   channel
        string   aggregator
        datetime order_placed
        int      promised_mins
        datetime delivered_at
        string   status
        string   payment_method
        string   promo_code
        decimal  discount
        decimal  delivery_fee
    }
    ORDER_ITEMS {
        string  order_id FK
        int     line_no
        string  item_code FK
        string  item_name
        int     qty
        decimal unit_price
    }
    MENU_ITEMS {
        string  item_code PK
        string  item_name
        string  category
        decimal current_price
        decimal unit_cost
    }
```

> [!NOTE]
> _Aggregator orders (TukEats, DashLK) have **no Customer ID** and **no delivery fee**, because the platforms don't share customer details._

**What was loaded into SQL Server:**

| Table | Rows | Loaded as |
|-------|-----:|-----------|
| kitchens | 8 | `opened_date` as DATE |
| menu_items | 42 | price and cost as DECIMAL |
| customers | 5,600 | mobile and NIC as text, signup date as DATE, N/A → NULL |
| orders | 32,411 | date-times as DATETIME2, N/A → NULL, blank delivery time → NULL |
| order_items | 72,313 | free items stored as price 0, with an `Is_Free_Item` flag |

**Two foreign keys don't hold, on purpose:**
- **orders → customers:** 330 orders use 59 Customer IDs that aren't in the customers table.
- **order_items → menu_items:** items M090 (263 lines) and M091 (302 lines) aren't on the menu.

The rows are kept, and no costs are invented. Both are logged in the Cleaning_Log.

---

## Data Quality Profile

The three raw files were profiled with **24 checks across 21 columns and 5 quality dimensions**. These are the biggest problems, as **% of rows affected**:

```mermaid
---
config:
  themeVariables:
    xyChart:
      plotColorPalette: "#e67e22"
---
xychart-beta horizontal
    title "Raw data issues (% of rows affected)"
    x-axis ["Mobile format", "Order status", "Signup date", "Channel", "Order date", "Delivery fee", "Kitchen name", "Unit price", "Promo code", "Discount"]
    y-axis "% of rows" 0 --> 70
    bar [60.78, 51.76, 50.65, 45.88, 45.43, 44.70, 43.06, 42.61, 38.41, 13.01]
```

<details>
<summary><b>See all 24 checks</b></summary>

| # | File | Column | Check | Dimension | Rows | % rows |
|--:|------|--------|-------|-----------|-----:|------:|
| 1 | orders | (whole row) | Exact duplicate rows | Uniqueness | 320 | 0.98% |
| 2 | orders | Kitchen | Not one of the 8 official kitchen names | Consistency | 14,095 | 43.06% |
| 3 | orders | Kitchen | "Test Kitchen" (not a real kitchen) | Validity | 6 | 0.02% |
| 4 | orders | Channel | Not exactly App / Web / Phone / Aggregator | Consistency | 15,021 | 45.88% |
| 5 | orders | Status | Not exactly Delivered / Cancelled | Consistency | 16,946 | 51.76% |
| 6 | orders | Order Placed | Not in ISO yyyy-mm-dd hh:mm format | Validity | 14,872 | 45.43% |
| 7 | orders | Discount | Text with % or a whole number | Validity | 4,260 | 13.01% |
| 8 | orders | Delivery Fee | Text with an "Rs" prefix | Validity | 14,633 | 44.70% |
| 9 | orders | Promo Code | Placeholder for "no code" (none, N/A, NULL, -) | Consistency | 12,573 | 38.41% |
| 10 | orders | Customer ID | Blank on a non-aggregator order | Completeness | 0 | 0.00% |
| 11 | orders | Delivered At | Delivered order with no delivery time | Completeness | 0 | 0.00% |
| 12 | order_items | (whole row) | Exact duplicate rows | Uniqueness | 714 | 0.98% |
| 13 | order_items | Qty | Blank (rule: blank means 1) | Completeness | 447 | 0.61% |
| 14 | order_items | Qty | Negative quantity | Validity | 293 | 0.40% |
| 15 | order_items | Unit Price | Text ("Rs." or thousands comma) | Validity | 31,117 | 42.61% |
| 16 | order_items | Item Code | Code not in menu_items (M090, M091) | Validity | 565 | 0.77% |
| 17 | order_items | Item Name | Name differs from the menu name for its code | Consistency | 3,685 | 5.05% |
| 18 | customers | (whole row) | Exact duplicate rows | Uniqueness | 35 | 0.61% |
| 19 | customers | NIC | Same person under 2 Customer IDs | Uniqueness | 110 | 1.91% |
| 20 | customers | Email | Blank | Completeness | 418 | 7.28% |
| 21 | customers | Email | Contains upper-case letters | Consistency | 848 | 14.76% |
| 22 | customers | Mobile | Not in 07XXXXXXXX format | Validity | 3,492 | 60.78% |
| 23 | customers | City | Blank | Completeness | 183 | 3.19% |
| 24 | customers | Signup Date | Not in ISO yyyy-mm-dd format | Validity | 2,910 | 50.65% |

Rows used for %: orders 32,737 · order_items 73,033 · customers 5,745 (raw, before cleaning).

</details>

---

## Cleaning Method

Every row that was removed, and why:

```mermaid
flowchart LR
    subgraph I["order_items"]
        direction LR
        i0["73,033 raw"] -->|"− 714 exact duplicates"| i1["72,319"] -->|"− 6 test-order lines"| i2["72,313 clean"]
    end
    subgraph O["orders"]
        direction LR
        o0["32,737 raw"] -->|"− 6 test orders"| o1["32,731"] -->|"− 320 exact duplicates"| o2["32,411 clean"]
    end
    subgraph C["customers"]
        direction LR
        c0["5,745 raw"] -->|"− 35 exact duplicates"| c1["5,710"] -->|"− 110 same person (same NIC)"| c2["5,600 clean"]
    end

    classDef raw fill:#fde2e2,stroke:#c0392b,color:#000
    classDef mid fill:#fff4d6,stroke:#d68910,color:#000
    classDef clean fill:#dcfce7,stroke:#16a34a,color:#000
    class c0,o0,i0 raw
    class c1,o1,i1 mid
    class c2,o2,i2 clean
```

Most of the work was fixing values, not removing rows. These are the biggest standardisation jobs, by **rows fixed**:

```mermaid
---
config:
  themeVariables:
    xyChart:
      plotColorPalette: "#16a34a"
---
xychart-beta horizontal
    title "Rows standardised per column (thousands)"
    x-axis ["Unit price (items)", "Status (orders)", "Channel (orders)", "Delivery fee (orders)", "Payment method (orders)", "Kitchen (orders)", "Mobile (customers)", "NIC (customers)", "Item name (items)", "City (customers)"]
    y-axis "thousand rows" 0 --> 26
    bar [25.1, 16.9, 15.0, 14.6, 14.2, 14.1, 4.7, 3.9, 3.7, 3.5]
```

<table>
<tr>
<td width="45%" valign="top">

```mermaid
pie showData
    title Cleaning_Log: 60 decisions
    "customers" : 16
    "orders" : 20
    "order_items" : 10
    "SQL Server load" : 7
    "Open issues" : 7
```

</td>
<td width="55%" valign="top">

**Decisions worth knowing:**
- **Duplicate people:** 110 pairs share a NIC, and their name, email and mobile also match. The oldest record was kept.
- **Mapping sheets** standardise the spellings: 27 kitchen spellings → 8 kitchens, 12 channel spellings → 4, 8 status spellings → 2, and 10 payment spellings → 4.
- **Discount** written as 10 / 15 / 20 was rescaled to match the 0.1 / 0.15 / 0.2 used elsewhere.
- **Negative quantities** (292 lines) were made positive, treated as typing mistakes.
- **Zero-price kottu lines** (758) were kept and flagged as free BOGO items.
- **55 orders** delivered "the day before" they were placed were flagged, not changed.

</td>
</tr>
</table>

### From raw to clean: the checkpoints

| Table | Raw rows | Clean rows (checkpoint) | Removed | Cleaned | In SQL Server |
|-------|---------:|------------------------:|--------:|:-------:|:-------------:|
| customers | 5,745 | **5,600** unique people | 145 | Yes | Yes |
| orders | 32,737 | **32,411** | 326 | Yes | Yes |
| order_items | 73,033 | **72,313** | 720 | Yes | Yes |

**2025 checkpoint:** 18,305 delivered orders (matched) and **Rs 59,928,441** net revenue (matched when a blank Qty is counted as 1, see open issue 1). Every Q2 to Q10 query applies that rule. The older Q01 validation script does not yet.

> [!IMPORTANT]
> Net revenue only matches the checkpoint when negative quantities are treated as data-entry sign errors and turned positive. Keeping them negative gives Rs 59,435,682, which is Rs 492,759 short.

### Open issues

| # | Table | Issue | Next step |
|:-:|-------|-------|-----------|
| 1 | order_items | 441 lines have a **blank Qty**, stored as 0 | The brief says blank means 1. With that rule, 2025 net revenue is exactly **Rs 59,928,441**; with 0 it is Rs 59,670,876. Q2 – Q10 already apply the rule in SQL; Q01 and the stored column still need the same fix |
| 2 | orders | 330 orders (59 IDs) have no matching customer | IDs fall in numbering gaps, so probably removed duplicates. Build a removed-ID → kept-ID map |
| 3 | orders | Payment method **COD** (2,294) is still separate from **Cash** | Apply the mapping (COD = Cash) |
| 4 | orders | 10,254 orders are dated before the customer's signup date | Cause unknown; report it to management |
| 5 | customers | 219 mobiles are too short (`Invalid-Short`) | Correct number unknown; keep flagged |
| 6 | customers | City spelled **Kurunagala** (309) vs kitchen **Kurunegala** | Confirm the standard spelling |
| 7 | customers | Mt Lavinia (205), Dehiwala-Mt Lavinia (182) and Dehiwala (366) may overlap | Needs a mapping rule before merging |

---

## Business Context

<table>
<tr>
<td width="50%" valign="top">

```mermaid
pie showData
    title Menu items by category (42)
    "Beverages" : 8
    "Kottu" : 7
    "Rice & Curry" : 6
    "Short Eats" : 6
    "Fried Rice" : 5
    "Burgers & Wraps" : 5
    "Desserts" : 5
```

</td>
<td width="50%" valign="top">

```mermaid
timeline
    title Kitchen openings
    2023 : Colombo 03 (Jun)
         : Rajagiriya (Aug)
         : Nugegoda (Sep)
         : Kandy (Oct)
         : Dehiwala (Nov)
         : Negombo (Dec)
         : Kurunegala (Dec)
    2025 : Galle (Jun) · newest
```

</td>
</tr>
</table>

---

## Business Questions and Findings

```mermaid
pie showData
    title Marks by part (100 total)
    "Q1 · Data readiness" : 20
    "Q2–Q7 · SQL" : 40
    "Q8–Q9 · Excel analysis" : 25
    "Q10 · Judgement memo" : 15
```

| Q | Asked by | Question | Tool | Marks | Status |
|:-:|----------|----------|:----:|:-----:|:------:|
| 1 | Data lead | Make the data trustworthy: scorecard, cleaning log, load, validate | Excel / PQ + SQL | 20 | In progress |
| 2 | Head of Operations | Which kitchen is really performing? | SQL | 6 | Done |
| 3 | Operations manager | Are we keeping our delivery promise? | SQL | 6 | Done |
| 4 | Head of Menu | What should stay on the menu? | SQL | 7 | Done |
| 5 | CRM manager | Who should we win back? | SQL | 7 | Done |
| 6 | CEO | Are we growing? | SQL | 7 | Done |
| 7 | Head of Loyalty | Does a bad first order cost us the customer? | SQL | 7 | Done |
| 8 | Marketing manager | Did Kottu Tuesday (buy one, get one free) pay off? | Excel | 12 | Done |
| 9 | Operations director | A one-page operations dashboard | Excel | 13 | Done |
| 10 | Head of Growth | Should we push customers to the aggregators? | Memo + SQL | 15 | Done |

### What the analysis found

| Q | Finding | Deliverable |
|:-:|---------|-------------|
| 2 | Ranked by revenue per trading day, Colombo 03 is highest (Rs 31,541) and Kurunegala lowest (Rs 11,005). Galle opened on 15 Jun 2025 and ranks 3rd per day but 7th in total revenue, so a total-revenue ranking would mislead. | `SQL/Q2.sql` · `Excel/Q2.xlsx` |
| 3 | Visit Nugegoda first: on-time delivery fell from 74% in Q1 to 34% in Q4 (59.62% for the year). Kandy is next. | `SQL/Q3.sql` · `Excel/Q3.xlsx` |
| 4 | Chicken Kottu (Rs 2.15M gross profit) and Chicken Fried Rice lead their categories. Chicken Biriyani has the highest revenue (Rs 6.68M) but only a 26.7% margin. Vegetable Roti Wrap, Kithul Pani Curd and King Coconut had no sales in 2025. | `SQL/Q4.sql` · `Excel/Q4.xlsx` |
| 5 | 411 customers qualify for a win-back offer. 21 cannot be texted (16 invalid 7-digit mobiles, 5 missing from the customers table), so the SMS list has 390. | `SQL/Q5.sql` · `Excel/Q5.xlsx` |
| 6 | Net revenue rose 63%, from Rs 36.8M in 2024 to Rs 59.9M in 2025. December covers only 18 days, so its dip is no cause for worry. | `SQL/Q6.sql` · `Excel/Q6.xlsx` |
| 7 | A repeat order within 60 days follows 70.58% of on-time first orders but only 52.08% of late ones. This shows a relationship, not proof that late delivery caused the loss. | `SQL/Q7.sql` · `Excel/Q7.xlsx` |
| 8 | Tuesday orders per week went from 43.8 to 94.8 during Kottu Tuesday, and weekly gross profit rose 40% (Rs 73,298 to Rs 102,932) even though margin fell from 50.7% to 39.3%. Bring it back in 2026 as a fixed-period trial, with a cap on the free kottu. | `SQL/Q8-Data Extract.sql` · `Excel/Q8.xlsx` |
| 9 | 18,305 delivered orders, Rs 59.9M net revenue, 69.1% on time. Nugegoda (60%) and Kandy (64%) are weakest. Friday and Saturday 19:00 to 22:00 are busiest. | `SQL/Q9-Data Extract.sql` · `Excel/Q9.xlsx` |
| 10 | Not yet. Aggregator orders are larger (Rs 3,808 vs Rs 3,066) and earn more gross profit (Rs 1,888 vs Rs 1,542), but AGG20 cuts profit per order and none of them carry a customer ID. | `SQL/Q10_supporting.sql` · `Documentation/Q10_memo.pdf` |

---

## Business Rules

| Term | Rule |
|------|------|
| **Net revenue** | Qty × Unit Price (on the order line) × (1 − Discount) |
| **Gross profit** | Net revenue − Qty × unit cost (from menu_items) |
| **AOV** | Net revenue ÷ number of orders |
| **What counts** | Only *Delivered* orders count towards revenue, profit and AOV |
| **Delivery fee** | Never revenue |
| **On time** | Delivered within Promised Mins of Order Placed |
| **Blank Qty** | Means 1 |
| **Free (BOGO) items** | Their own order line with Unit Price 0 |

---

## Project Timeline

```mermaid
gantt
    title Road to submission
    dateFormat YYYY-MM-DD
    axisFormat %d %b
    todayMarker stroke-width:3px,stroke:#e11d48

    section Q1 · Data
    Setup & profiling            :done,    s1, 2026-11-18, 3d
    Customers cleaning           :done,    s2, 2026-11-21, 4d
    Orders & order_items cleaning:done,    s3, 2026-11-24, 7d
    Scorecard & Cleaning_Log     :done,    s4, 2026-11-30, 2d
    SQL load                     :done,    s5, 2026-11-30, 2d
    Validation script (Q01)      :active,  s6, 2026-12-02, 1d

    section Analysis
    Q2 – Q7 SQL                  :done,    a1, 2026-11-29, 3d
    Q8 – Q9 Excel & dashboard    :done,    a2, 2026-12-02, 2d
    Q10 memo & Answers           :done,    a3, 2026-12-04, 1d

    section Submit
    Combined workbook & final QA :crit,    q1, 2026-12-06, 8d
```

---

## Repository Structure

```text
zuubites-excel-sql-capstone/
├── Data/
│   ├── Raw/
│   │   ├── Original Dataset/       ← the 5 raw CSVs, never edited
│   │   └── Original Excels/        ← .xlsx working copies of the raw files
│   └── Cleaned/
│       ├── Cleaning Dataset/       ← cleaning workbooks (formulas, mapping sheets)
│       ├── Data_Cleaned/           ← cleaned tables with raw + clean columns side by side
│       └── Data_Cleaned_Sql/       ← clean columns only, ready for SQL Server
│           ├── CSV/
│           └── Excel/
├── SQL/
│   ├── Q01_load_and_validate.sql   ← database, row counts, 2025 checkpoints
│   ├── Q2.sql … Q7.sql             ← one script per SQL question
│   ├── Q8-Data Extract.sql         ← order-level extract for the Kottu Tuesday workbook
│   ├── Q9-Data Extract.sql         ← order-level extract for the dashboard
│   ├── Q10_supporting.sql          ← aggregator vs App queries behind the memo
│   └── SQLQuery1.sql               ← draft Q01 checks (to merge into Q01)
├── Excel/
│   ├── Q2.xlsx … Q7.xlsx           ← result and findings for each SQL question
│   ├── Q8.xlsx                     ← Kottu Tuesday pivots, charts and recommendation
│   └── Q9.xlsx                     ← operations dashboard with slicers
├── Documentation/
│   ├── Scorecards & Cleaning Log.xlsx
│   ├── Answers.xlsx                ← one finding per question
│   ├── Q10_memo.docx / .pdf        ← memo to the Head of Growth
│   ├── ZuuBites-notes.docx         ← working notes
│   └── ZuuBites Take-Home Assessment.pdf
└── README.md
```

---

## Branching Strategy

```mermaid
gitGraph
    commit id: "start"
    branch develop
    branch feature/data-cleaning
    commit id: "clean data"
    checkout develop
    merge feature/data-cleaning
    branch feature/sql-analysis
    commit id: "SQL Q1–Q7"
    checkout develop
    merge feature/sql-analysis
    branch feature/dashboard
    commit id: "Q8–Q9 Excel"
    checkout develop
    merge feature/dashboard
    branch docs/report
    commit id: "memo & report"
    checkout develop
    merge docs/report
    checkout main
    merge develop id: "submit"
```

`feature/*` and `docs/report` → `develop` → `main` (final, submission-ready). Commits use a type prefix (`data`, `clean`, `sql`, `excel`, `docs`, `fix`, `chore`) followed by a short subject.

---

## Reproducing the Analysis

1. **Load:** import the files in `Data/Cleaned/Data_Cleaned_Sql/CSV/` into a database named `ZuuBites` (schema `dbo`). `orders_clean.csv` uses old-Mac (CR-only) line endings, so set the row terminator accordingly or re-save it first.
2. **Validate:** run `SQL/Q01_load_and_validate.sql`. Expect 32,411 orders, 72,313 order lines and 5,600 customers. Q01 does not yet count a blank Qty as 1, so its 2025 net sales show Rs 59,670,876 rather than Rs 59,928,441 (open issue 1).
3. **Analyse:** run `SQL/Q2.sql` to `SQL/Q7.sql`, then `Q8-Data Extract.sql`, `Q9-Data Extract.sql` and `Q10_supporting.sql`. `Q10_supporting.sql` creates the table `q10_sup_v3`, so drop it before a second run.
4. **Report:** the results are in the matching workbook in `Excel/`, and the Q10 memo is in `Documentation/`.

---

## Data Handling

The source files contain customer identifiers (NIC, mobile number and email address). Treat everything under `Data/` as confidential and avoid sharing it outside the project.

---
