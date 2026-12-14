-- R1. Which products earn most of the revenue?  (ABC classes with a running share)
WITH revenue AS (
    SELECT p.name, COALESCE(SUM(-m.quantity * p.price), 0) AS revenue
    FROM products p LEFT JOIN movements m ON m.product_id = p.product_id AND m.kind = 'sale' GROUP BY p.product_id
), shares AS (
    SELECT name, revenue, SUM(revenue) OVER (ORDER BY revenue DESC, name) / SUM(revenue) OVER () AS running,
           revenue / SUM(revenue) OVER () AS share
    FROM revenue
)
SELECT name, ROUND(revenue) AS revenue, ROUND(100 * running, 1) AS running_pct,
       CASE WHEN running - share < 0.80 THEN 'A' WHEN running - share < 0.95 THEN 'B' ELSE 'C' END AS class
FROM shares ORDER BY revenue DESC, name;

-- R2. What needs ordering today, and how many days will the stock last?  (30-day sales rate)
WITH last_day AS (SELECT MAX(moved_on) AS today FROM movements),
rate AS (
    SELECT product_id, -SUM(quantity) / 30.0 AS per_day FROM movements, last_day
    WHERE kind = 'sale' AND moved_on > date(today, '-30 days') GROUP BY product_id
)
SELECT s.name, s.on_hand, p.reorder_point, p.lead_days, ROUND(s.on_hand / r.per_day, 1) AS days_left,
       CASE WHEN s.on_hand / r.per_day < p.lead_days THEN 'will run out first' ELSE 'in time' END AS delivery
FROM stock_on_hand s JOIN products p USING (product_id) JOIN rate r USING (product_id)
WHERE s.on_hand <= p.reorder_point ORDER BY days_left;

-- R3. Where did we lose sales?  (fill rate = units sold / units wanted)
WITH sold AS (SELECT product_id, -SUM(quantity) AS units FROM movements WHERE kind = 'sale' GROUP BY product_id),
lost AS (SELECT product_id, SUM(quantity) AS units, COUNT(*) AS days FROM lost_sales GROUP BY product_id)
SELECT p.name, l.days AS days_short, l.units AS units_lost, ROUND(l.units * p.price) AS revenue_lost,
       ROUND(100.0 * s.units / (s.units + l.units), 1) AS fill_rate_pct
FROM lost l JOIN sold s USING (product_id) JOIN products p USING (product_id) ORDER BY revenue_lost DESC;

-- R4. Which stock does not move?  (no sale in 60 days)
SELECT s.name, s.on_hand, ROUND(s.stock_value) AS money_tied_up, COALESCE(MAX(m.moved_on), 'never') AS last_sale
FROM stock_on_hand s LEFT JOIN movements m ON m.product_id = s.product_id AND m.kind = 'sale'
GROUP BY s.product_id HAVING s.on_hand > 0 AND (MAX(m.moved_on) IS NULL OR MAX(m.moved_on) <= (SELECT date(MAX(moved_on), '-60 days') FROM movements));
