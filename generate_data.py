"""Make the sample data: 12 products, 180 days, a simple reorder rule. Everything is invented."""
import csv
import random
from datetime import date, timedelta

PRODUCTS = [  # id, name, unit cost, price, average daily demand, delivery days, reorder point, order size
    (1, "Cordless drill", 48, 79, 6, 7, 55, 120), (2, "Hammer", 7, 14, 9, 5, 60, 150), (3, "Screw box", 3, 6, 22, 4, 80, 400),
    (4, "Paint 10 L", 21, 38, 8, 6, 62, 120), (5, "Paint roller", 2, 5, 14, 5, 90, 250), (6, "Ladder", 55, 95, 2, 10, 24, 30),
    (7, "Work gloves", 2, 6, 18, 4, 90, 300), (8, "LED bulb", 1.5, 4, 25, 6, 190, 500), (9, "Extension cord", 8, 17, 5, 5, 32, 80),
    (10, "Tile cutter", 90, 149, 0.4, 14, 8, 10), (11, "Garden hose", 12, 24, 3, 7, 18, 60), (12, "Old-style radio", 15, 25, 0, 10, 0, 0)]


def main():
    rng, moves, lost = random.Random(42), [], []
    for pid, _, _, _, mean, lead, point, size in PRODUCTS:
        stock, due = point + size if size else 40, None
        moves.append((pid, "2026-01-01", "opening", stock))
        for n in range(1, 181):
            day = (date(2026, 1, 1) + timedelta(days=n)).isoformat()
            if due == n:
                moves.append((pid, day, "receipt", size))
                stock, due = stock + size, None
            want = max(0, round(rng.gauss(mean, mean * 0.45))) if mean >= 1 else int(rng.random() < mean)
            sold = min(want, stock)
            if sold:
                moves.append((pid, day, "sale", -sold))
                stock -= sold
            if want > sold:
                lost.append((pid, day, want - sold))
            if size and due is None and stock <= point:
                due = n + lead + rng.choice([0, 0, 1, 3])
    moves.sort(key=lambda m: (m[1], m[0], -m[3]))
    for name, head, rows in (("products", "product_id name unit_cost price lead_days reorder_point order_size", [p[:4] + p[5:] for p in PRODUCTS]),
                             ("movements", "product_id moved_on kind quantity", moves), ("lost_sales", "product_id lost_on quantity", lost)):
        with open(f"data/{name}.csv", "w", newline="") as f:
            w = csv.writer(f, lineterminator="\n")
            w.writerow(head.split())
            w.writerows(rows)


if __name__ == "__main__":
    main()
