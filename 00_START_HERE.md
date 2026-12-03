# 00 — START HERE

## Project: Digital Retail Offer Intelligence

This is an end-to-end analytics portfolio project built around a fictional digital retail offers business.

**Business question:** Which offers work, for whom, and how can future offers be targeted more relevantly?

The project emphasizes business problem framing, SQL analytics and data quality, customer/offer relevance, Power BI decision support, a small interpretable ML component, and responsible use of Claude Cowork as a technical copilot.

The machine-learning model is **not** the hero of the project. The business logic, feature choices, dashboard design, validation and interpretation are.

## Recommended run order

### Phase 0 — Install software

You need MySQL Server 8.x, MySQL Workbench, MySQL Connector/NET, Power BI Desktop, Python 3.11+, Jupyter, Git and Claude Desktop/Cowork.

Read `docs/01_WINDOWS_SETUP.md`.

### Phase 1 — MySQL

Run these files in order from MySQL Workbench:

1. `sql/00_create_database.sql`
2. `sql/01_load_data.sql`
3. `sql/02_data_quality_checks.sql`
4. `sql/03_build_core_analytics.sql`
5. `sql/04_build_offer_feature_mart.sql`
6. `sql/05_business_analysis_queries.sql`
7. `sql/06_powerbi_views.sql`

Before running `01_load_data.sql`, replace each `C:/CHANGE_ME/...` path with your actual project path. Use forward slashes in SQL paths.

### Phase 2 — Validate before proceeding

Expected anchor numbers:

- train rows: **78,369**
- test rows: **50,226**
- campaigns: **28**
- coupon-item mappings: **92,663**
- demographics rows: **760**
- transaction rows: **1,324,566**
- item rows: **74,066**
- train redemptions: **729**
- redemption rate: approximately **0.93%**
- historical/train campaigns: **18**
- future/test campaigns: **10**

If these do not match, stop and investigate.

### Phase 3 — Power BI

After `sql/06_powerbi_views.sql` completes:

1. Power BI Desktop → Get Data → MySQL database.
2. Server: usually `localhost`.
3. Database: `digital_offer_analytics`.
4. Use **Import** mode.
5. Follow `powerbi/01_POWER_BI_BUILD_GUIDE.md`.
6. Create measures from `powerbi/02_DAX_MEASURES.md`.

Validate every headline KPI against SQL before formatting visuals.

### Phase 4 — Python / ML

Open `notebooks/01_redemption_propensity_model.ipynb`.

The model is intentionally simple: **Logistic Regression**.

You only need to understand what is being predicted, which features are used, why leakage must be prevented, why ~99% accuracy would be misleading for a ~1% target, and what precision/recall/lift mean for targeting.

### Phase 5 — Claude Cowork

Read `genai/00_CLAUDE_COWORK_SETUP.md`, then use `genai/01_MASTER_COWORK_PROMPT.md` as the persistent project instruction. Use checkpoint prompts in `genai/02_CHECKPOINT_PROMPTS.md` and record meaningful AI-assisted work in `genai/03_AI_VALIDATION_LOG_TEMPLATE.md`.

Your project story should be:

> I used Claude as a technical copilot to remove implementation bottlenecks, while I retained ownership of the business questions, analytical design, validation and decisions.

### Phase 6 — GitHub

Before publishing:

1. Keep raw data out of GitHub.
2. Replace dashboard screenshot placeholders.
3. Replace findings placeholders with actual results.
4. Confirm all numbers against SQL/Power BI/Python.
5. Run `docs/07_GITHUB_PUBLISH_CHECKLIST.md`.

## Five dashboard pages

1. Executive Offer Performance
2. Customer & Offer Relevance
3. Brand & Category Opportunity
4. Targeting Intelligence
5. Data Quality & Controls

## Two important analytical limits

Do not claim causal incremental revenue: there is no randomized untreated control group.

Also, `customer_transaction_data.coupon_discount` does not include `coupon_id`, so a discounted transaction cannot be deterministically assigned to a specific coupon from this dataset alone.
