# Interview Story

This is a fictional retail-offers case built from a public competition dataset. It is not American Express data and is not an American Express project.

## The story in one line

I found a business issue, I looked for solutions, and these were the insights.

## 30-second version

Only about 1 in 100 coupon offers was being used (729 of 78,369 offers). I wanted to know which offers work and for whom. I loaded the data into MySQL, cleaned and checked it, and built features that use only information from before each campaign. I built a five-page Power BI dashboard to show campaign results, customer behaviour, brands and categories, and who to target first. I also trained a simple model to sort offers by how likely they are to be used. In the test, the top 10% of offers by score held 46% of the redemptions.

## The three parts

**1. The issue.** Very few offers are used, so sending offers to everyone wastes effort.

**2. What I did.**
- SQL: loaded 7 files, ran 5 data checks, joined campaign, customer, transaction, coupon and item data, and built the features.
- Data cleaning: kept customers with missing profile data and flagged them, instead of dropping them.
- Model: logistic regression, tested on the latest three campaign start dates, not a random split.
- Power BI: five pages with plain titles and a short takeaway under each chart.

**3. What I found.**
- Campaign type X is used more than type Y (1.10% against 0.45%).
- Offers with no recent link to what the customer bought are almost never used.
- Recent buyers use offers more.
- The top 10% by model score is used 5.76% of the time against 1.25% overall (4.61 times).

## If asked: "Did AI build this?"

I used AI help for some of the SQL, Python and Power BI measures. I decided the questions, the rules for the data (nothing from after the campaign start) and what to show. I checked the numbers against the SQL and the raw files. The Power BI measures were written with AI help, and I checked each one against SQL. I am still learning DAX, and I can explain what each measure does (see `08_MEASURES_EXPLAINED.md`).

## If asked about the model

I kept it simple on purpose. Only about 1% of offers are used, so accuracy is not useful. I looked at how many redeemers sit in the top 10% of scores. The test had only 371 redemptions, so the numbers are noisy.

## If asked about leakage

For each campaign, a customer's features use only purchases from before the campaign start. Otherwise the model would learn from things that happened later. The leakage check found 0 violations.

## If asked about business impact

I do not claim extra sales or money. The data shows patterns in past offers. To measure real impact you need a test with a control group.

## If asked what I would do next

Test the top-scored groups against a control group. Look at why type X works better. Check if fuel needs offers.
