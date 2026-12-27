![Which coupon offers actually get used?](images/banner.png)

<p align="center">
  <a href="#try-two-questions">Try two questions</a> ·
  <a href="#take-the-tour">Take the tour</a> ·
  <a href="#what-i-found">What I found</a> ·
  <a href="#how-it-works">How it works</a> ·
  <a href="#get-in-touch">Get in touch</a>
</p>

A retailer sends coupons to its customers. Almost all of them are ignored. I wanted to know **which offers work, for whom, and who should get one first.**

| Offers studied | Offers used | Redemptions found in the top 10% |
|:---:|:---:|:---:|
| **78,369** | **729** (about 1 in 100) | **46%**, in a test on later campaigns |

## Try two questions

**1. Which offers do you think get used most?**
A) The customer had bought every category on the coupon  B) Half or more, but not all  C) None of them

<details>
<summary><b>Show the answer</b></summary>
<br>

**B**, at 2.75%. A full match is used 0.90% of the time and no match 0.14%.
Group B is small (53 redemptions), so it is an idea to test, not a rule.

</details>

**2. You can send only 1 offer in 10. How many of the redemptions can you still reach?**

<details>
<summary><b>Show the answer</b></summary>
<br>

**46%**, if you pick the top 10% by model score. Those offers are used 5.76% of the time against 1.25% overall:

```math
\text{Lift} = \dfrac{\text{use rate in the top group}}{\text{use rate overall}} = \dfrac{5.76}{1.25} \approx 4.61
```

</details>

## Take the tour

![Tour of the five dashboard pages](images/tour.gif)

Open a page to look closer.

<details>
<summary><b>1. Which coupon offers get used?</b></summary>
<br>

![Overview page](powerbi/screenshots/01_executive_offer_performance.png)

</details>

<details>
<summary><b>2. Does a matching offer get used more?</b></summary>
<br>

![Customers page](powerbi/screenshots/02_customer_offer_relevance.png)

</details>

<details>
<summary><b>3. Where do customers spend, and where do coupons point?</b></summary>
<br>

![Brands page](powerbi/screenshots/03_brand_category_opportunity.png)

</details>

<details>
<summary><b>4. Who should get an offer first?</b></summary>
<br>

![Targeting page](powerbi/screenshots/04_targeting_intelligence.png)

</details>

<details>
<summary><b>5. Can the numbers be trusted?</b></summary>
<br>

![Controls page](powerbi/screenshots/05_data_quality_controls.png)

</details>

## What I found

| Finding | What I would do with it |
|---|---|
| Campaign type X is used 1.10% of the time, type Y 0.45% | Study what type X does differently |
| Offers with no recent category match are almost never used (0.14%) | Stop sending those |
| Customers who bought in the last 7 days use offers most (1.06%) | Start with recent buyers |
| Fuel is the third biggest category and has no coupons | Ask why, or try one |
| The top 10% by score hold 46% of redemptions | With a small budget, send to them first |

The full evidence and limits for each are in [findings](docs/findings.md).

## How it works

```mermaid
flowchart LR
    A[7 data files] --> B[MySQL<br>clean, check, join]
    B --> C[Power BI<br>5-page dashboard]
    B --> D[Python<br>logistic regression]
    D --> C
    C --> E[Who gets an offer first]
```

| Part | What is in it | Look here |
|---|---|---|
| SQL | Loading, data checks, joins, features and reporting views | [`sql/`](sql) |
| Python | A simple model that sorts offers by how likely they are to be used | [`notebooks/`](notebooks) |
| Power BI | Five pages, filters, a top-share selector and takeaways that change with the filters | [`powerbi/`](powerbi) |
| Measures | What each number means, in plain words | [measures](docs/measures.md) |

**Keeping it honest**

- The model only sees what happened **before** each campaign started.
- It was tested on the latest campaigns, not on a random split.
- Headline numbers were checked against SQL queries.

## What this does not show

These are patterns in past offers. They do not prove that an offer caused a purchase, and no money gain is claimed.
The test had only 371 redemptions, so treat its numbers as noisy.

<details>
<summary><b>Run it yourself</b></summary>
<br>

Follow [how to run it](docs/how_to_run.md). You will need MySQL, Python and Power BI Desktop.
The data files are not included.

</details>

## About this project

I used AI tools for ideas and to ease the work, including the Power BI measures, and checked the results.
I am still learning DAX. [Here is what AI helped with and what I checked.](docs/ai_checks.md)

The retailer is fictional. The data comes from a public competition, and this is not a project of any company.

## Get in touch

Have a question, or a similar problem in your business? Write to me.

**Kishan D Majithia** · [kishan13majithia@gmail.com](mailto:kishan13majithia@gmail.com) · [https://kishan-majithia-portfolio.vercel.app](https://kishan-majithia-portfolio.vercel.app)
