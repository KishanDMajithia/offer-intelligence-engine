# Digital Retail Offer Intelligence

An end-to-end analytics project exploring digital offer adoption, customer relevance and propensity-based targeting using **MySQL, Power BI and Python**, with help from AI tools.

> This is a fictional retail-offers case study built from a public competition dataset. It is not American Express data and is not presented as an American Express project.

## Business question

**Which offers work, for whom, and how can future offers be targeted more relevantly?**

## Why this project exists

Low offer-redemption rates can create irrelevant customer experiences, inefficient promotional targeting and difficulty understanding which offer/customer patterns deserve attention.

## Architecture

```text
Campaign + Customer + Transaction + Coupon + Item Data
                         |
                         v
                       MySQL
          Data Quality + Analytics Mart
              /                    \
             v                      v
        Power BI               Python
     Decision Support     Logistic Regression
              \                    /
               \                  /
                v                v
               Business Recommendations
                         ^
                         |
                      AI tools
        Technical Copilot + QA Challenger
```

## Project components

### MySQL
Source-table design, data quality, joins, time-aware feature engineering and reusable Power BI views.

### Power BI
Five pages:
1. Executive Offer Performance
2. Customer & Offer Relevance
3. Brand & Category Opportunity
4. Targeting Intelligence
5. Data Quality & Controls

### Python
An interpretable Logistic Regression model ranks historical offer impressions by redemption propensity. Evaluation focuses on lift/gains, precision and recall rather than headline accuracy.

### Generative AI
AI tools are used as a technical copilot for code review, troubleshooting, leakage checks, DAX debugging, model explanation and documentation review. Deterministic calculations remain in SQL/Python and material AI-assisted changes are independently validated. The Power BI measures were written with AI help and each one was checked against SQL; I am still learning DAX.

## Data safeguards and limitations

- Predictive features use information strictly before campaign start.
- Missing demographic customers are retained and flagged.
- `coupon_discount` cannot be deterministically linked to a `coupon_id` from the transaction table.
- Results describe observed associations/historical targeting performance, not causal incremental revenue.

## Repository guide

Start with `00_START_HERE.md`.

## Dataset

Raw data is intentionally excluded from version control. See `data/README.md`.

## Results

Full detail is in `docs/05_FINDINGS_TEMPLATE.md`. In short:

- Only about 1 in 100 offers is used (729 of 78,369 offers, 18 campaigns, 1,428 customers).
- Campaign type X is used 1.10% of the time and type Y 0.45%.
- Offers with no recent link to what the customer bought are almost never used (0.14%). A strong partial link has the highest rate (2.75%), but it is a small group (53 redemptions).
- Offers are used most by customers who bought in the last 7 days (1.06%), then fewer as the gap grows.
- A simple model sorted the test offers into 10 equal groups. The top group was used 5.76% of the time against 1.25% overall (Lift@10% of 4.61). It held 46.1% of the redemptions.
- All 5 data checks pass and the leakage check found 0 violations.

Limits: the test has only 371 redemptions, so numbers are noisy. These are patterns in past offers. They do not show that an offer caused a purchase, and no money impact is claimed.

## Dashboard

![Executive offer performance](powerbi/screenshots/01_executive_offer_performance.png)
![Targeting intelligence](powerbi/screenshots/04_targeting_intelligence.png)

More screenshots are in `powerbi/screenshots/`.

To open the dashboard yourself: run the SQL files and the notebook first (the notebook writes `outputs/model/train_scored.csv`), then open the `.pbip` file in Power BI Desktop. In the `model_scores` table, replace `<PROJECT_FOLDER>` in the file path with the folder where you saved this project, and point the MySQL source at your own server. The `.pbix`, the data cache and the raw data are not in this repository.

## Responsible AI

See `genai/03_AI_VALIDATION_LOG_TEMPLATE.md` for what AI helped with and how it was checked.
