import csv
import sqlite3
import subprocess
from collections import defaultdict
from pathlib import Path

import pytest

ROOT = Path(__file__).parent


@pytest.fixture
def db(tmp_path):
    path = tmp_path / "t.db"
    with open(ROOT / "sql/01_schema.sql") as f:
        r = subprocess.run(["sqlite3", "-bail", path], stdin=f, cwd=ROOT, capture_output=True, text=True)
    assert r.returncode == 0 and not r.stderr, r.stderr
    con = sqlite3.connect(path)
    yield con
    con.close()


def test_stock_matches_python(db):
    stock = defaultdict(int)
    for r in csv.DictReader(open(ROOT / "data/movements.csv")):
        stock[int(r["product_id"])] += int(r["quantity"])
        assert stock[int(r["product_id"])] >= 0
    assert dict(db.execute("SELECT product_id, on_hand FROM stock_on_hand")) == stock


def test_cannot_sell_more_than_stock(db):
    on_hand = db.execute("SELECT on_hand FROM stock_on_hand WHERE product_id = 1").fetchone()[0]
    sql = "INSERT INTO movements (product_id, moved_on, kind, quantity) VALUES (1, '2026-07-01', 'sale', ?)"
    with pytest.raises(sqlite3.IntegrityError, match="not enough stock"):
        db.execute(sql, (-on_hand - 1,))
    db.execute(sql, (-on_hand,))


@pytest.mark.parametrize("sql", ["UPDATE movements SET quantity = 1", "DELETE FROM movements"])
def test_history_is_locked(db, sql):
    with pytest.raises(sqlite3.IntegrityError, match="cannot be"):
        db.execute(sql)
