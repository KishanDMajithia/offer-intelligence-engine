# How to run it

## What you need

MySQL 8 with Workbench, MySQL Connector/NET, Power BI Desktop and Python 3.11 or newer.
Put the seven data files in `data/raw/` first (see [data](../data/README.md)).

## 1. Database

In `sql/01_load_data.sql`, replace each `C:/CHANGE_ME/...` path with your own folder (use forward slashes).
If MySQL blocks local file loading, run `SET GLOBAL local_infile = 1;` as an admin and reconnect.

Run in Workbench, in this order:

1. `sql/00_create_database.sql`
2. `sql/01_load_data.sql`
3. `sql/02_data_quality_checks.sql`
4. `sql/03_build_core_analytics.sql`
5. `sql/04_build_offer_feature_mart.sql` (setup, run once)
6. `sql/04.1_run_feature_mart_batches.sql` (section by section, until each says `COMPLETE`)
7. `sql/05_business_analysis_queries.sql`
8. `sql/06_powerbi_views.sql`

Check before going on: 78,369 train rows, 729 redemptions, 50,226 test rows.

## 2. Model

Copy `.env.example` to `.env` and add your MySQL password. The `.env` file stays on your computer.

```bash
pip install -r requirements.txt
python check_environment.py
jupyter lab
```

Run `notebooks/01_redemption_propensity_model.ipynb`. It writes `outputs/model/train_scored.csv`.

## 3. Dashboard

Open `powerbi/offer_intelligence.pbip` in Power BI Desktop.
In the `model_scores` table, replace `<PROJECT_FOLDER>` in the file path with your folder,
and point the MySQL source at your own server.
