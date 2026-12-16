# CarryBee Delivery Analytics

A Business Intelligence assignment based on the CarryBee Express case study.
It analyses 700 closed delivery orders across 12 cities in Bangladesh,
from 2 March to 21 April 2026.

## What is inside
- SQL solutions to six business questions
- An interactive dashboard with four pages: Overview, Cities, Delivery men and Exceptions
- A Python script that loads the Excel data and runs every query

## Key results
- Delivery success rate: 67.57%
- Daily average return ratio: 28.55%
- SLA breaches: 282 orders (40.29%)
- Held orders breached SLA 62.0% of the time, against 26.2% for other orders

## Tools
SQL (PostgreSQL, DuckDB), Python, HTML, CSS, JavaScript

## How to run
1. Install the packages once:

   ```
   pip install duckdb pandas openpyxl
   ```

2. Run all six questions:

   ```
   python run_queries.py
   ```

   Results are printed and saved as CSV in `results/`.

3. Dashboard: open `dashboard.html` in a browser.

## Files
| File | Purpose |
|---|---|
| `setup.sql` | Creates the four tables |
| `view.sql` | Ageing and SLA view |
| `queries.sql` | Queries for Q1 to Q6 |
| `run_queries.py` | Loads the Excel files and runs the queries |
| `dashboard.html` | Interactive dashboard, with its data inside |
| `data/` | The four source Excel files |
| `results/` | Query results as CSV |
