# Windows Setup

## 1. MySQL

Install MySQL Server 8.x and MySQL Workbench. Keep the default port `3306` unless you have a reason to change it. Remember the root password.

Verify in Workbench:

```sql
SELECT VERSION();
```

The project uses CTEs/window functions, so MySQL 8.x is recommended.

## 2. Allow local CSV loading

Run:

```sql
SHOW GLOBAL VARIABLES LIKE 'local_infile';
```

If `OFF`, run as an administrator/root user:

```sql
SET GLOBAL local_infile = 1;
```

Reconnect Workbench afterward. If loading is still blocked, use the Workbench Table Data Import Wizard as described in `sql/01_load_data.sql`.

## 3. Power BI

Install current 64-bit Power BI Desktop for Windows and 64-bit MySQL Connector/NET. Restart Power BI after installing the connector.

## 4. Python / Jupyter

Recommended easiest route: Anaconda or Miniconda.

```bash
conda create -n offer-analytics python=3.11 -y
conda activate offer-analytics
pip install -r requirements.txt
jupyter lab
```

## 5. Configure credentials

Copy `.env.example` to `.env` and fill in your MySQL password.

Never commit `.env` to GitHub.

## 6. Git

From the repository folder:

```bash
git init
git add .
git status
```

Check carefully that `data/raw/` and `.env` are ignored before committing.

## 7. Claude Cowork

Create a dedicated Cowork workspace for this repository and give it access only to the project folder, not unrelated personal files.

Read `genai/00_CLAUDE_COWORK_SETUP.md`.
