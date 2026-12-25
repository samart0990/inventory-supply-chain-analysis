-- Inventory Reconciliation & Supplier Performance Analytics
-- MySQL 8 syntax. Tables are the 7 CSV files loaded with the same names.
-- Late = received_at is after expected_at. Only received and partial POs have a received date.

-- 1. Purchase order status mix
SELECT status,
       COUNT(*) AS purchase_orders,
       ROUND(100 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS pct_of_orders
FROM purchase_orders
GROUP BY status
ORDER BY purchase_orders DESC;

-- 2. Overall delivery performance (received and partial POs)
SELECT COUNT(*) AS delivered_pos,
       ROUND(100 * AVG(received_at <= expected_at), 2) AS on_time_pct,
       ROUND(AVG(DATEDIFF(received_at, expected_at)), 2) AS avg_delay_days,
       ROUND(AVG(CASE WHEN received_at > expected_at
                      THEN DATEDIFF(received_at, expected_at) END), 2) AS avg_delay_when_late
FROM purchase_orders
WHERE status IN ('received', 'partial');

-- 3. Supplier scorecard: on-time rate, delay, partial deliveries, compared with the stated reliability score
SELECT s.supplier_id, s.country_code, s.reliability_score,
       COUNT(*) AS delivered_pos,
       ROUND(100 * AVG(po.received_at <= po.expected_at), 2) AS on_time_pct,
       ROUND(AVG(DATEDIFF(po.received_at, po.expected_at)), 2) AS avg_delay_days,
       ROUND(100 * AVG(po.status = 'partial'), 2) AS partial_pct
FROM purchase_orders po
JOIN suppliers s ON s.supplier_id = po.supplier_id
WHERE po.status IN ('received', 'partial')
GROUP BY s.supplier_id, s.country_code, s.reliability_score
ORDER BY on_time_pct ASC;

-- 4. Fill rate (units received / units ordered) and units short by supplier
SELECT po.supplier_id,
       SUM(l.quantity_ordered) AS units_ordered,
       SUM(l.quantity_received) AS units_received,
       ROUND(100 * SUM(l.quantity_received) / SUM(l.quantity_ordered), 2) AS fill_rate_pct,
       ROUND(SUM((l.quantity_ordered - l.quantity_received) * l.unit_cost), 0) AS short_value
FROM purchase_order_lines l
JOIN purchase_orders po ON po.purchase_order_id = l.purchase_order_id
WHERE po.status IN ('received', 'partial')
GROUP BY po.supplier_id
ORDER BY fill_rate_pct ASC;

-- 5. Do the worst suppliers cause most late orders? (share of late POs by top 10 suppliers)
WITH late_by_supplier AS (
  SELECT supplier_id,
         SUM(received_at > expected_at) AS late_pos,
         COUNT(*) AS pos
  FROM purchase_orders
  WHERE status IN ('received', 'partial')
  GROUP BY supplier_id
), ranked AS (
  SELECT *, ROW_NUMBER() OVER (ORDER BY late_pos DESC) AS rn FROM late_by_supplier
)
SELECT ROUND(100 * SUM(CASE WHEN rn <= 10 THEN late_pos END) / SUM(late_pos), 1) AS top10_share_of_late_pos,
       ROUND(100 * SUM(CASE WHEN rn <= 10 THEN pos END) / SUM(pos), 1) AS top10_share_of_all_pos
FROM ranked;

-- 6. Receipt tie-out: every receipt movement should equal the received quantity on its PO line
SELECT COUNT(*) AS receipt_movements,
       SUM(m.quantity_change <> l.quantity_received) AS quantity_mismatches
FROM inventory_movements m
JOIN purchase_order_lines l ON l.purchase_order_line_id = m.purchase_order_line_id
WHERE m.movement_type = 'receipt';

-- 7. Inventory reconciliation by warehouse: opening + movements = closing
WITH movement_totals AS (
  SELECT product_id, warehouse_id, SUM(quantity_change) AS movement_units
  FROM inventory_movements
  GROUP BY product_id, warehouse_id
)
SELECT b.warehouse_id,
       SUM(b.opening_units) AS opening_units,
       SUM(COALESCE(m.movement_units, 0)) AS movement_units,
       SUM(b.opening_units + COALESCE(m.movement_units, 0)) AS closing_units
FROM inventory_opening_balances b
LEFT JOIN movement_totals m ON m.product_id = b.product_id AND m.warehouse_id = b.warehouse_id
GROUP BY b.warehouse_id
ORDER BY b.warehouse_id;

-- 8. Discrepancy flags: negative closing balances and stock below reorder point
WITH movement_totals AS (
  SELECT product_id, warehouse_id, SUM(quantity_change) AS movement_units
  FROM inventory_movements
  GROUP BY product_id, warehouse_id
), closing AS (
  SELECT b.product_id, b.warehouse_id,
         b.opening_units + COALESCE(m.movement_units, 0) AS closing_units
  FROM inventory_opening_balances b
  LEFT JOIN movement_totals m ON m.product_id = b.product_id AND m.warehouse_id = b.warehouse_id
)
SELECT COUNT(*) AS product_warehouse_pairs,
       SUM(c.closing_units < 0) AS negative_balance_pairs,
       SUM(CASE WHEN c.closing_units < 0 THEN c.closing_units ELSE 0 END) AS negative_units,
       SUM(c.closing_units < p.reorder_point) AS below_reorder_point_pairs
FROM closing c
JOIN products p ON p.product_id = c.product_id;

-- 9. Inventory adjustments (the source of stock discrepancies)
SELECT COUNT(*) AS adjustment_movements,
       SUM(quantity_change) AS net_units,
       SUM(ABS(quantity_change)) AS absolute_units
FROM inventory_movements
WHERE movement_type = 'adjustment';
