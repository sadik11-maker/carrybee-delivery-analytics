"""CarryBee BI assignment: run all SQL queries from VS Code.

Install once:  pip install duckdb pandas openpyxl
Run:           python run_queries.py

The Excel files in data/ are loaded into an in-memory DuckDB database.
DuckDB understands the same SQL as the PostgreSQL queries in the PDF,
so no database server is needed. Each result is printed and saved in results/.
"""
from pathlib import Path

import duckdb
import pandas as pd

HERE = Path(__file__).resolve().parent
RESULTS = HERE / "results"
# One name per query, in the same order as queries.sql
NAMES = ["q1a_success_rate", "q1b_daily_return_ratio", "q1c_sla_breach",
         "q2_repeat_customers", "q2_customer_list", "q3_city_mismatch",
         "q4_top3_delivery_men", "q5_high_return_delivery_men",
         "q6_city_change_orders", "q6_city_change_summary"]


def read_sql(name):
    return (HERE / name).read_text(encoding="utf-8")


def main():
    RESULTS.mkdir(exist_ok=True)
    con = duckdb.connect()

    # 1. Create the tables and load the Excel files (parents before children)
    con.execute(read_sql("setup.sql"))
    for table in ["customers", "delivery_men", "orders", "order_logs"]:
        frame = pd.read_excel(HERE / "data" / f"{table}.xlsx")
        con.register("frame", frame)
        con.execute(f"INSERT INTO {table} SELECT * FROM frame")
        con.unregister("frame")
        print(f"Loaded {table}: {len(frame)} rows")

    # 2. Create the view used for ageing and SLA
    con.execute(read_sql("view.sql"))

    # 3. Run every query
    queries = duckdb.extract_statements(read_sql("queries.sql"))
    for name, query in zip(NAMES, queries, strict=True):
        result = con.execute(query).df()
        result.to_csv(RESULTS / f"{name}.csv", index=False)
        print(f"\n=== {name} ({len(result)} rows) ===")
        print(result.head(40).to_string(index=False))
        if len(result) > 40:
            print(f"... full list in results/{name}.csv")


if __name__ == "__main__":
    main()
