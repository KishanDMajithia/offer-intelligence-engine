# DAX Measures

## Offer-history measures

```DAX
Offers Sent =
DISTINCTCOUNT('vw_pbi_offer_history'[offer_id])
```

```DAX
Redemptions =
SUM('vw_pbi_offer_history'[redemption_status])
```

```DAX
Redemption Rate =
DIVIDE([Redemptions], [Offers Sent])
```

```DAX
Unique Customers Targeted =
DISTINCTCOUNT('vw_pbi_offer_history'[customer_id])
```

```DAX
Unique Redeemers =
CALCULATE(
    DISTINCTCOUNT('vw_pbi_offer_history'[customer_id]),
    'vw_pbi_offer_history'[redemption_status] = 1
)
```

```DAX
Coupons Used =
DISTINCTCOUNT('vw_pbi_offer_history'[coupon_id])
```

## Feature-table measures

```DAX
Feature Offers =
DISTINCTCOUNT('vw_pbi_offer_features'[offer_id])
```

```DAX
Feature Redemptions =
SUM('vw_pbi_offer_features'[redemption_status])
```

```DAX
Feature Redemption Rate =
DIVIDE([Feature Redemptions], [Feature Offers])
```

```DAX
Offers With Recent Category Match =
CALCULATE(
    [Feature Offers],
    'vw_pbi_offer_features'[category_match_ratio_180d] > 0
)
```

```DAX
Recent Category Match % =
DIVIDE([Offers With Recent Category Match], [Feature Offers])
```

```DAX
Avg Days Since Last Purchase =
AVERAGE('vw_pbi_offer_features'[days_since_last_purchase])
```

```DAX
Avg Prior Offers Received =
AVERAGE('vw_pbi_offer_features'[prior_offers_received])
```

## Transaction measures

```DAX
Transaction Sales Value =
SUM('vw_pbi_transactions'[selling_price])
```

```DAX
Purchasing Customers =
DISTINCTCOUNT('vw_pbi_transactions'[customer_id])
```

```DAX
Distinct Brands =
DISTINCTCOUNT('vw_pbi_transactions'[brand])
```

```DAX
Distinct Categories =
DISTINCTCOUNT('vw_pbi_transactions'[category])
```

```DAX
Coupon Discount Magnitude =
SUMX(
    'vw_pbi_transactions',
    ABS('vw_pbi_transactions'[coupon_discount])
)
```

## Data-quality measures

```DAX
Passed Checks =
CALCULATE(
    COUNTROWS('vw_pbi_data_quality'),
    'vw_pbi_data_quality'[status] = "PASS"
)
```

```DAX
Review Checks =
CALCULATE(
    COUNTROWS('vw_pbi_data_quality'),
    'vw_pbi_data_quality'[status] = "REVIEW"
)
```

## Model-output measures

After importing `train_scored.csv` as `model_scores`:

```DAX
Scored Offers = COUNTROWS('model_scores')
```

```DAX
Scored Redemptions = SUM('model_scores'[redemption_status])
```

```DAX
Scored Baseline Redemption Rate =
DIVIDE([Scored Redemptions], [Scored Offers])
```

For the What-if targeting simulator, create the parameter first. Then ask an AI assistant to generate the final DAX using the exact parameter table/column names and validate it against a filtered CSV sample.
