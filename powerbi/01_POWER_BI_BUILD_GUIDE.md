# Power BI Build Guide

## Goal

Build a five-page decision-support dashboard directly from MySQL.

The dashboard should answer:

1. How are offers performing?
2. Who responds to offers?
3. Does offer relevance appear associated with adoption?
4. Which product/brand areas matter?
5. Can a simple propensity model improve targeting?
6. Can we trust the data?

## 1. Connect Power BI to MySQL

Power BI Desktop → **Home → Get Data → More → Database → MySQL database**.

Use:

- Server: `localhost`
- Database: `digital_offer_analytics`
- Connectivity: **Import**

Load:

- `vw_pbi_offer_history`
- `vw_pbi_campaign`
- `vw_pbi_coupon`
- `vw_pbi_customer`
- `vw_pbi_offer_features`
- `vw_pbi_transactions`
- `vw_pbi_coupon_category`
- `vw_pbi_data_quality`

## 2. Relationships

Use single-direction filtering unless there is a specific reason otherwise.

```text
vw_pbi_campaign[campaign_id] 1 --- * vw_pbi_offer_history[campaign_id]
vw_pbi_coupon[coupon_id]     1 --- * vw_pbi_offer_history[coupon_id]
vw_pbi_customer[customer_id] 1 --- * vw_pbi_offer_history[customer_id]
vw_pbi_customer[customer_id] 1 --- * vw_pbi_transactions[customer_id]
```

`vw_pbi_coupon_category` is a bridge. One coupon can have multiple categories, so category-level offer counts are non-additive and should use distinct offer IDs.

Keep `vw_pbi_offer_features` disconnected initially if connecting it creates ambiguity. Use page-specific measures directly on it.

## 3. Validate before visuals

After creating measures from `02_DAX_MEASURES.md`, confirm:

- Offers Sent = 78,369
- Redemptions = 729
- Redemption Rate ≈ 0.93%

If these do not match SQL, stop.

# Page 1 — Executive Offer Performance

**Question:** How are historical offers performing, and which campaigns deserve attention?

### Slicers
- campaign_type
- campaign_id
- start_date
- demographic_available

### KPI cards
- Offers Sent
- Redemptions
- Redemption Rate
- Unique Customers Targeted
- Unique Redeemers
- Coupons Used

### Visual 1 — Campaign performance scatter
- X: Offers Sent
- Y: Redemption Rate
- Size: Redemptions
- Legend: campaign_type
- Detail: campaign_id

Interpretation: high-volume/low-redemption campaigns are efficiency concerns; smaller/high-performing campaigns may contain targeting/design lessons.

### Visual 2 — Campaign trend
- Axis: start_date
- Columns: Offers Sent
- Line: Redemption Rate

### Visual 3 — Coupon breadth vs redemption
Band `eligible_item_count` and compare redemption rate.

### Table
Campaign ID | Type | Start | End | Duration | Offers | Redemptions | Redemption Rate

# Page 2 — Customer & Offer Relevance

**Question:** Who responds, and does alignment with recent shopping behaviour matter?

Use `vw_pbi_offer_features`.

### KPI cards
- Feature Redemption Rate
- Recent Category Match %
- Avg Days Since Last Purchase
- Avg Prior Offers Received

### Visual 1 — Relevance band vs redemption

Suggested calculated column:

```DAX
Relevance Band =
SWITCH(
    TRUE(),
    'vw_pbi_offer_features'[category_match_ratio_180d] = 0, "No recent category match",
    'vw_pbi_offer_features'[category_match_ratio_180d] < 0.5, "Partial match (<50%)",
    'vw_pbi_offer_features'[category_match_ratio_180d] < 1, "Strong partial match",
    "All coupon categories matched"
)
```

Chart:
- X: Relevance Band
- Y: Feature Redemption Rate
- Tooltip: offers, redemptions, average prior sales

### Visual 2 — Recency vs redemption
Create recency bands: 0–7, 8–30, 31–90, 90+, no prior purchase.

### Visual 3 — Prior offer response
Compare prior response bands with current redemption.

### Visual 4 — Demographics
Age, income and family size. Add a visible note that demographic coverage is incomplete and behavioural data covers a broader population.

# Page 3 — Brand & Category Opportunity

**Question:** Where is customer spend concentrated and which product areas have broad customer relevance?

Use `vw_pbi_transactions`.

### KPIs
- Transaction Sales Value
- Purchasing Customers
- Distinct Brands
- Distinct Categories

### Visual 1 — Category matrix
Category | Sales Value | Purchasing Customers | Transaction Rows | Coupon Discount Magnitude

### Visual 2 — Category opportunity scatter
- X: Purchasing Customers
- Y: Sales Value
- Detail: category

### Visual 3 — Established vs Local
Compare sales value, purchasing customers and distinct brands.

Do not call brands merchants. Merchant data is not available.

# Page 4 — Targeting Intelligence

Build after running the Python notebook.

Import `outputs/model/train_scored.csv` as `model_scores`.

### KPIs
- Scored Baseline Redemption Rate
- Top 10% Redemption Rate
- Lift @ 10%
- Recall @ 10%
- Offers Avoided at selected targeting %

### Visual 1 — Propensity decile
X: propensity_decile
Y: observed redemption rate
Also show offer count.

### Visual 2 — Cumulative gains
X: cumulative population %
Y: cumulative % of redemptions captured

### Visual 3 — Targeting simulator
Create a What-if parameter from 5% to 100%, step 5%.

Show selected population, offers selected, historical redemptions captured, redemption rate, offers avoided and lift.

Keep wording retrospective: this is historical validation performance, not guaranteed future impact.

# Page 5 — Data Quality & Controls

**Question:** Can we trust the analysis and what limitations matter?

Use `vw_pbi_data_quality`.

### Visual 1
Check Name | Observed | Rule | Status

### KPI cards
- Passed Checks
- Review Checks

### Control notes

**Leakage control:** predictive customer-behaviour features use transactions strictly before campaign start.

**Demographic coverage:** missing demographics are retained and flagged rather than dropping customers.

**Attribution limitation:** transaction-level `coupon_discount` lacks `coupon_id`; a discounted transaction cannot be deterministically assigned to a particular coupon.

# Formatting principles

1. One business question per page.
2. KPIs at the top.
3. Most decision-relevant visual upper-left.
4. Use titles that say what the viewer learns.
5. Use tooltips for detail rather than crowding.
6. Keep percent formatting consistent.
7. Avoid causal language.
8. Every insight should lead to an action or follow-up question.

# Final QA

For every major Power BI number, run an equivalent SQL query and reconcile it before publishing screenshots.
