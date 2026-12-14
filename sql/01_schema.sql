-- Run from the project root: sqlite3 inventory.db < sql/01_schema.sql
PRAGMA foreign_keys = ON;
CREATE TABLE products (
    product_id INTEGER PRIMARY KEY, name TEXT NOT NULL UNIQUE,
    unit_cost REAL NOT NULL CHECK (unit_cost > 0), price REAL NOT NULL CHECK (price > 0),
    lead_days INTEGER NOT NULL, reorder_point INTEGER NOT NULL, order_size INTEGER NOT NULL
);
CREATE TABLE movements (
    movement_id INTEGER PRIMARY KEY, product_id INTEGER NOT NULL REFERENCES products,
    moved_on TEXT NOT NULL CHECK (date(moved_on) IS moved_on),
    kind TEXT NOT NULL CHECK (kind IN ('opening', 'receipt', 'sale')),
    quantity INTEGER NOT NULL CHECK ((kind = 'sale' AND quantity < 0) OR (kind <> 'sale' AND quantity > 0))
);
CREATE TABLE lost_sales (
    product_id INTEGER NOT NULL REFERENCES products, lost_on TEXT NOT NULL, quantity INTEGER NOT NULL CHECK (quantity > 0)
);
CREATE INDEX idx_movements ON movements (product_id, moved_on);

-- The database itself refuses to sell stock that is not there.
CREATE TRIGGER no_negative_stock BEFORE INSERT ON movements WHEN NEW.quantity < 0
BEGIN
    SELECT RAISE(ABORT, 'not enough stock')
    WHERE (SELECT COALESCE(SUM(quantity), 0) FROM movements WHERE product_id = NEW.product_id) + NEW.quantity < 0;
END;
-- Movements are a ledger: correct a mistake with a new row, never by editing history.
CREATE TRIGGER ledger_no_update BEFORE UPDATE ON movements BEGIN SELECT RAISE(ABORT, 'movements cannot be changed'); END;
CREATE TRIGGER ledger_no_delete BEFORE DELETE ON movements BEGIN SELECT RAISE(ABORT, 'movements cannot be deleted'); END;

CREATE VIEW stock_on_hand AS
SELECT p.product_id, p.name, COALESCE(SUM(m.quantity), 0) AS on_hand, COALESCE(SUM(m.quantity), 0) * p.unit_cost AS stock_value
FROM products p LEFT JOIN movements m USING (product_id) GROUP BY p.product_id;

.mode csv
.import --skip 1 data/products.csv products
CREATE TEMP TABLE load_moves (product_id, moved_on, kind, quantity);
.import --skip 1 data/movements.csv load_moves
INSERT INTO movements (product_id, moved_on, kind, quantity) SELECT * FROM load_moves ORDER BY rowid;
.import --skip 1 data/lost_sales.csv lost_sales
