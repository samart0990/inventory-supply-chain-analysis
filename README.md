# Inventory Reconciliation & Supplier Performance Analytics

## Project Overview
An end-to-end analytics project that reconciles warehouse inventory (opening balances plus stock movements) and measures supplier delivery performance from purchase order data.

## Business Problem
Operations teams need to know whether stock records tie out, where inventory discrepancies come from, and which suppliers deliver late or short, so they can plan replenishment and manage suppliers.

## Objectives
- Reconcile opening balances and inventory movements to closing stock by warehouse.
- Check that receipts match purchase order lines and that transfers balance.
- Flag negative balances, inventory adjustments, and stock below reorder point.
- Measure supplier on-time delivery, delay days, partial deliveries and fill rate.
- Compare each supplier's stated reliability score with actual delivery performance.

## Tools & Technologies
- Python (Pandas): data profiling, validation and metric calculation
- SQL (MySQL): reconciliation and supplier scorecard queries
- Microsoft Excel: summary tables and checks
- Power BI: inventory and supplier performance dashboard

## Dataset
Inventory & Supply Chain Dataset v1.0.0, a synthetic dataset (2023-01-01 to 2025-12-31) with 250 suppliers, 2,500 products, 12 warehouses, 30,000 opening balances, 18,000 purchase orders, 53,967 purchase order lines and 138,436 inventory movements.

Attribution: Analytics Engineering, "Inventory & Supply Chain Dataset v1.0.0", licensed under CC BY 4.0. The data is synthetic educational data and does not represent a real company.

## Method
1. Profiled all 7 tables: nulls, duplicates, orphan keys, date logic and status rules.
2. Matched every receipt movement to its purchase order line (quantity, product, warehouse, date).
3. Checked that each warehouse transfer has two rows that net to zero.
4. Calculated closing stock as opening units plus signed movements, by product and warehouse.
5. Defined a late delivery as `received_at` after `expected_at`, for received and partial orders.
6. Built a supplier scorecard: on-time %, average delay, partial-delivery %, fill rate and units short.

## Key Findings
- Data integrity is strong: no duplicate keys, no orphan records, and the only nulls are valid ones (receipt dates on open and cancelled orders).
- All 51,369 receipt movements match their purchase order line quantities. All 12,067 transfers balance to zero.
- Opening stock of 7.88M units plus 14.57M units of net movements gives 22.45M closing units.
- 10 of 30,000 product-warehouse pairs end with negative stock (-123 units in total).
- 7,492 adjustment movements (5.4% of all movements) net to +1,168 units but move 31,988 units in absolute terms.
- 4,505 of 30,000 product-warehouse pairs (15.0%) close below their reorder point.
- Only 22.3% of the 17,127 delivered orders arrived on or before the expected date. Late orders were late by 7.5 days on average (maximum 14).
- Delay is not concentrated: the 10 suppliers with the most late orders account for about 5% of late orders and about 5% of all orders.
- Suppliers' stated reliability scores (average 88.9%) did not predict real on-time performance (correlation of about 0.03).
- 7.4% of all orders were partial deliveries. Partial orders received about 50% of the units ordered. Across delivered orders the fill rate was 96.2%, leaving about 612,787 units short.

## Deliverables
- SQL queries: `sql/project2_analysis_queries.sql`
- Supplier scorecard: `outputs/supplier_performance.csv`
- Purchase order delivery delays: `outputs/po_delivery_delays.csv`
- Warehouse reconciliation: `outputs/warehouse_reconciliation.csv`
- Python notebook: `notebooks/` (add your notebook here)
- Power BI dashboard and screenshots: `dashboard/` (add your file here)

## Business Value
Shows which stock records tie out and which do not, how often and how late suppliers deliver, and where shortfalls cluster, so planners can set supplier targets and review reorder points.

## Data Notes and Limitations
- The dataset is synthetic. Closing stock is far above the nominal warehouse capacity at every warehouse, because receipts are much larger than sales in the generated data. Capacity utilisation is therefore not used as a finding.
- "Late" means any day after the expected date. With a 7-day grace period, 61.4% of orders would count as on time.
- Open orders (467) and cancelled orders (406) have no receipt date and are excluded from delivery metrics.
- Currency is not specified in the dataset, so values are shown without a currency symbol.
- The starter query in the dataset package covers only the warehouse reconciliation. The supplier analysis and discrepancy checks are my own work.
