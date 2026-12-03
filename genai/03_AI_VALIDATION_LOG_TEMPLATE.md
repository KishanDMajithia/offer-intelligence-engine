# AI Validation Log

Real examples from this project. Each one shows what AI helped with and what I checked myself.

## Entry template

### [Date] - [Short issue]

**Problem** What was I trying to do?
**AI contribution** What did the AI write or explain?
**Risk if accepted blindly** What could be wrong?
**My check** What did I check on my own?
**Decision** What did I keep, change or reject?
**What I learned** One sentence.

---

## 1. Headline numbers in Power BI against SQL

**Problem** The Power BI measures were written with AI help. I needed to know the numbers were right.
**AI contribution** Wrote the measures for offers, redemptions and redemption rate.
**Risk** A measure can look fine and still count the wrong thing.
**My check** Compared Power BI with SQL on the same data: 78,369 offers, 729 redemptions, 0.93%, 1,428 customers, 247 redeemers. Also compared match bands, category sales and coupon counts with the raw files.
**Decision** Kept the measures. All headline numbers match.
**What I learned** Every dashboard number needs a matching SQL query before I trust it.

## 2. Blank number on the controls page

**Problem** The "checks that need review" card showed blank when there were none.
**AI contribution** Suggested wrapping the measure so it returns 0 when nothing matches.
**Risk** A blank can look like missing data and not like "zero problems".
**My check** Looked at the data checks table: all 5 checks are PASS, so 0 is the true answer.
**Decision** Used the wrapped measure, and the page now also shows "checks run" next to "checks passed".
**What I learned** A blank and a zero mean different things to a reader.

## 3. No future data in the features

**Problem** The model must not learn from things that happen after a campaign starts.
**AI contribution** Helped write the SQL that builds each customer's features from earlier purchases only.
**Risk** Leaked data makes a model look much better than it is.
**My check** Ran a leakage check query. It found 0 violations. Also tested the model on the latest three campaign start dates instead of a random split.
**Decision** Kept the time-based test.
**What I learned** For campaigns, the split by time matters as much as the model.

## 4. Coupon discount cannot be tied to a coupon

**Problem** I wanted to link each discount to the coupon that gave it.
**AI contribution** Helped look at the transaction data.
**Risk** A forced link would give wrong numbers.
**My check** The transaction table has no coupon id, so the link cannot be made safely.
**Decision** Did not join them. The brand page shows sales and coupons side by side and says so.
**What I learned** Say what the data cannot do instead of guessing.
