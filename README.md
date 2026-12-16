# CarryBee BI assignment

1. VS Code: File > Open Folder, then choose this folder.
2. Open the terminal (Terminal > New Terminal) and install the packages once:

   ```
   pip install duckdb pandas openpyxl
   ```

3. Run all six questions:

   ```
   python run_queries.py
   ```

   Results are printed and saved as CSV in `results/`.

4. Dashboard: open `dashboard.html` in a browser, or right-click it and choose
   Open with Live Server if you have that extension.

| File | Purpose |
|---|---|
| `setup.sql` | Creates the four tables |
| `view.sql` | Ageing and SLA view |
| `queries.sql` | Queries for Q1 to Q6 |
| `run_queries.py` | Loads the Excel files and runs the queries |
| `dashboard.html` | Interactive dashboard, with its data inside |
