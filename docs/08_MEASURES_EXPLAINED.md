# Measures explained

Each number on the dashboard comes from a measure. Here is what each one does in plain words. Every measure was checked against a SQL query or the raw files.

Main formulas:

$$\text{Redemption Rate} = \dfrac{\text{Redemptions}}{\text{Offers Sent}}$$

$$\text{Lift at 10\%} = \dfrac{\text{Top 10\% Redemption Rate}}{\text{Overall Rate}}$$

$$\text{Recall at 10\%} = \dfrac{\text{Redemptions in the top group}}{\text{All redemptions}}$$

## Offers (pages 1 and 5)

| Measure | What it does |
|---|---|
| Offers Sent | Counts each offer once. 78,369. |
| Redemptions | Adds up the offers that were used. 729. |
| Redemption Rate | Redemptions divided by offers sent. 0.93%. |
| Unique Customers Targeted | Counts customers who got at least one offer. 1,428. |
| Unique Redeemers | Counts customers who used at least one coupon. 247. |
| Coupons Used | Counts different coupons. |

## Customer and offer match (page 2)

| Measure | What it does |
|---|---|
| Feature Offers | Counts offers in the feature table. |
| Feature Redemptions | Adds up the offers used in the feature table. |
| Feature Redemption Rate | Used offers divided by all offers in the feature table. |
| Offers With Recent Category Match | Counts offers where the customer bought in the coupon's categories in the last 180 days. |
| Recent Category Match % | The share of offers with a recent category match. |
| Avg Days Since Last Purchase | Average days since the customer last bought, before the campaign. |
| Avg Prior Offers Received | Average number of earlier offers the customer got. |

## Brands and categories (page 3)

| Measure | What it does |
|---|---|
| Transaction Sales Value | Adds up the selling price. |
| Purchasing Customers | Counts customers who bought something. 1,582. |
| Distinct Brands | Counts different brands. 5,528. |
| Distinct Categories | Counts different categories. 19. |
| Coupon Discount Magnitude | Adds up discounts, ignoring the minus sign. |

## Targeting (page 4, test sample only)

| Measure | What it does |
|---|---|
| Scored Offers | Counts offers in the test sample. 29,661. |
| Scored Redemptions | Adds up used offers in the test sample. 371. |
| Scored Redemption Rate | Used offers divided by offers, for the group on screen. |
| Scored Overall Rate | Used rate for the whole test sample, ignoring the group filter. 1.25%. |
| Top 10% Redemption Rate | Used rate in score group 1. 5.76%. |
| Lift at 10% | Top 10% rate divided by overall rate. 4.61. |
| Recall at 10% | Share of all redemptions that sit in group 1. 46.1%. |
| Share of Redemptions Captured | Redemptions in the group on screen as a share of all redemptions. |
| Cumulative Capture | Share of all redemptions in group 1 up to the group on screen. |

## Controls (page 5)

| Measure | What it does |
|---|---|
| Passed Checks | Counts data checks with status PASS. 5. |
| Review Checks | Counts data checks that need a look. 0. |

## 8 interview questions

1. **What does Redemption Rate show, and why is it so low?**
   It is used offers divided by sent offers. It is 0.93%, about 1 in 100, because most offers are not used.
2. **Why do you count offers with a distinct count and not a plain row count?**
   Each offer has its own id. Counting distinct ids counts each offer once.
3. **What is Lift at 10%?**
   How much better the top 10% of scored offers does than the overall rate. Here 5.76% against 1.25%, so 4.61 times.
4. **What is the difference between Lift and Recall at 10%?**
   Lift compares rates. Recall is the share of all redemptions found in the top group (46.1%).
5. **Why ignore the group filter in the overall rate?**
   The overall rate must stay the same whatever group is on screen, or the lift would compare a group with itself.
6. **Why did you not use accuracy for the model?**
   Only about 1% of offers are used. A model that says "no" every time would be very accurate and useless.
7. **How did you check the measures?**
   I compared each headline number with a SQL query on the same data. For example, 78,369 offers and 729 redemptions match in both.
8. **What can you not say from these measures?**
   That an offer caused a purchase, or how much money it made. They show patterns in past offers only.
