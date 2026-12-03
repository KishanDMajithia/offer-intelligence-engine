# Findings

These come from the real run: SQL on the full data, the model on the later campaigns, and the Power BI dashboard. All numbers match the SQL and the notebook. They show patterns in past offers. They do not show that an offer caused a purchase.

Base numbers: 78,369 offers, 729 redeemed (0.93%, about 1 in 100), 18 campaigns, 1,428 customers.

## Finding 1: Campaign type X is used more often than type Y

**Evidence**
Type X offers are used 1.10% of the time. Type Y offers are used 0.45%. X is about 2.5 times Y. (Dashboard page 1.)

**Interpretation**
The two types behave differently. We do not know why. The type may be a stand-in for who got the offer or what the offer was.

**Business implication**
Look at type X campaigns first when planning the next campaign and ask what they did differently.

**Limitation**
Only 18 campaigns. Types were not assigned at random, so this is a pattern, not a test.

## Finding 2: A strong partial category match has the highest use rate, but the group is small

**Evidence**
For each offer I checked how many of the coupon's categories the customer bought in the 180 days before the campaign.
- Customer bought all the coupon's categories: 74,888 offers, 0.90% used.
- Customer bought half or more of the categories, but not all: 1,929 offers, 2.75% used (53 redemptions).
- Customer bought less than half: 110 offers, 0.91% used.
- Customer bought none: 1,442 offers, 0.14% used.
About 96% of all offers already match every category.

**Interpretation**
Customers with no recent link to the coupon almost never use it. Customers with a strong partial link use it most. Because almost every offer already matches, there is little room left to improve this.

**Business implication**
Do not send offers where the customer has bought nothing in those categories. Treat the strong partial-match group as an idea to test.

**Limitation**
The strong partial group has only 53 redemptions. It could change with more data.

## Finding 3: Offers are used most by customers who bought recently

**Evidence**
Offers sent to customers who bought in the last 7 days are used 1.06% of the time. For 8 to 30 days it is 0.60%. The rate keeps falling as the gap grows.

**Interpretation**
Recent buyers are more active, so they respond more.

**Business implication**
Customers who bought in the last month are a sensible first group for an offer.

**Limitation**
Recent buyers may have bought anyway. The data cannot say if the offer changed their choice.

## Finding 4: Grocery has most sales and most coupons. Fuel and alcohol have sales but no coupons

**Evidence**
Total sales are 151.8 million. Grocery is 56.8%, pharmaceutical 15.1% and fuel 8.5%. Grocery has 776 coupons and pharmaceutical 248. Fuel and alcohol have no coupons. Established brands are 72.2% of sales and local brands 27.8%.

**Interpretation**
Coupons follow where the money is, except for fuel and alcohol, where no coupons exist in this data.

**Business implication**
A team could ask if fuel needs offers, or if there is a reason it has none.

**Limitation**
The data does not say how each coupon discount links to each coupon, so I did not join discounts to coupons. The sales chart and the coupon chart sit side by side and are not joined.

## Finding 5: Sorting offers by model score puts the redeemers near the top

**Evidence**
I trained a simple model (logistic regression) on earlier campaigns and tested it on the latest three campaign start dates (29,661 offers, 371 redemptions). I sorted the offers by score into 10 equal groups.
- Overall use rate: 1.25%.
- Top group: 5.76% (171 of 371 redemptions, 46.1%). That is 4.61 times the overall rate.
- First four groups: about 84% of redemptions.
- Last group: 0.13%.
- PR-AUC: 0.0638. Accuracy at a 0.5 cut-off is 80.7%, but precision is only 3.9%, so accuracy is not a useful number here.

**Interpretation**
The model ranks offers better than chance. Use is rare, so the model is useful for sorting, not for saying who will use an offer.

**Business implication**
If an offer budget is small, start with the top-scored groups.

**Limitation**
Only 371 redemptions in the test, so the numbers are noisy. This is one time window. It shows how the ranking worked on past offers. It does not show extra sales or money.

## Controls note

- All 5 data checks pass: campaign dates in order, 28 campaigns, 78,369 train rows, 50,226 test rows, target only 0 or 1.
- Each customer is described using only data from before the campaign starts. The leakage check found 0 violations.
- The model was tested on the latest campaigns, not on a random split.
