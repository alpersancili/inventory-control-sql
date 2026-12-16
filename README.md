# Inventory control in SQL

A small SQLite stock database that protects its own data and answers everyday stock questions. Built by Alper Sancılı with [Claude Code](https://claude.com/claude-code).

![Revenue by product with ABC classes](preview.png)

**Data:** 12 invented products over 180 days, made by `generate_data.py`.

- **Rules in the database:** triggers refuse a sale larger than the stock, and lock the movement history against edits.
- **Reports:** ABC classes, what to reorder, lost sales and fill rate, and stock that does not move.
- **SQL used:** constraints, triggers, a view, CTEs, window functions and an index.
- **Limit:** orders already on their way are not stored, so the reorder report can list an item that has been ordered.

```bash
sqlite3 inventory.db < sql/01_schema.sql
sqlite3 -box inventory.db < sql/02_reports.sql
pytest   # needs: pip install pytest
```

## Report results

**Which products earn most of the revenue?**

|      name       | revenue | running_pct | class |
|-----------------|---------|-------------|-------|
| Cordless drill  | 83661.0 | 27.9        | A     |
| Paint 10 L      | 52060.0 | 45.3        | A     |
| Ladder          | 34390.0 | 56.7        | A     |
| Hammer          | 23786.0 | 64.7        | A     |
| Screw box       | 22410.0 | 72.1        | A     |
| Work gloves     | 18582.0 | 78.3        | A     |
| LED bulb        | 16912.0 | 84.0        | A     |
| Extension cord  | 14841.0 | 88.9        | B     |
| Garden hose     | 11808.0 | 92.9        | B     |
| Paint roller    | 11370.0 | 96.7        | B     |
| Tile cutter     | 9983.0  | 100.0       | C     |
| Old-style radio | 0.0     | 100.0       | C     |

**What needs ordering today, and how many days will the stock last?**

|     name     | on_hand | reorder_point | lead_days | days_left |      delivery      |
|--------------|---------|---------------|-----------|-----------|--------------------|
| Garden hose  | 6       | 18            | 7         | 2.3       | will run out first |
| Paint roller | 66      | 90            | 5         | 6.1       | in time            |
| Ladder       | 22      | 24            | 10        | 10.8      | in time            |

**Where did we lose sales?**

|      name      | days_short | units_lost | revenue_lost | fill_rate_pct |
|----------------|------------|------------|--------------|---------------|
| Screw box      | 12         | 184        | 1104.0       | 95.3          |
| Paint roller   | 7          | 111        | 555.0        | 95.3          |
| Hammer         | 4          | 34         | 476.0        | 98.0          |
| LED bulb       | 4          | 104        | 416.0        | 97.6          |
| Garden hose    | 6          | 15         | 360.0        | 97.0          |
| Tile cutter    | 2          | 2          | 298.0        | 97.1          |
| Extension cord | 5          | 17         | 289.0        | 98.1          |
| Work gloves    | 1          | 23         | 138.0        | 99.3          |
| Ladder         | 1          | 1          | 95.0         | 99.7          |

**Which stock does not move?**

|      name       | on_hand | money_tied_up | last_sale |
|-----------------|---------|---------------|-----------|
| Old-style radio | 40      | 600.0         | never     |

