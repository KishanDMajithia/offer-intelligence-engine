# ML — What You Need to Understand for the Interview

You are **not** positioning yourself as a machine-learning specialist.

The model answers:

> Can we rank customer-offer combinations so that the customers most likely to redeem appear near the top?

## Why Logistic Regression?

- binary target;
- interpretable baseline;
- fast and mature;
- keeps focus on business use rather than algorithm complexity.

## Why not accuracy?

Only about 0.93% of historical offers were redeemed. A useless model predicting “not redeemed” almost everywhere can still appear ~99% accurate.

## Precision

Among the offers/customers classified as high propensity, how many actually redeemed?

## Recall

Of all actual redeemers, how many did the selected group capture?

## Lift

If overall redemption is 0.93% and the top-scored 10% redeem at 3.72%:

`Lift@10% = 3.72 / 0.93 = 4x`

Business translation: the top-scored 10% had four times the historical redemption rate of the overall population.

## Leakage

If a campaign starts on 19 May, a feature may use transactions only before 19 May. A June purchase cannot be used to predict a May campaign.

The SQL feature mart enforces:

`transaction_date < campaign_start_date`

## Validation

Use a time-based split: earlier campaigns train the model and later historical campaigns validate it.

## What AI help does

AI tools may inspect errors, explain code, suggest fixes, review feature definitions, challenge leakage and help document results.

AI help does not override validation. You should be able to explain every final feature in plain business language.
