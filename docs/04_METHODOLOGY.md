# Methodology

## 1. Data model

Six business datasets are connected through campaign_id, coupon_id, customer_id and item_id. The train table is the historical offer-impression fact.

## 2. Data validation

Before analysis: row counts, key uniqueness, referential checks, target-domain validation, date sanity, missing-demographic coverage, and transaction range/value checks.

## 3. Descriptive analytics

Campaign, customer, product, coupon and transaction patterns are explored through SQL and Power BI.

## 4. Relevance logic

Coupons are mapped to eligible product categories. For each customer-offer impression, the project checks category purchases in the 180 days before campaign start.

This creates an interpretable relevance signal without claiming causal attribution.

## 5. Predictive features

Only pre-campaign information is used: shopping recency/activity, prior sales value, 30/90-day behaviour, discount behaviour, prior offer response, coupon breadth, recent category match and available demographics.

## 6. Model

Logistic Regression.

Because the target is highly imbalanced, evaluation emphasizes precision, recall, PR-AUC, lift and gains.

## 7. Validation design

Earlier campaigns train the model; later historical campaigns test whether ranking logic generalizes forward in time.

## 8. Responsible GenAI

Claude Cowork assists implementation and review. Deterministic calculations remain in SQL/Python and AI-produced changes are validated against source data before publication.
