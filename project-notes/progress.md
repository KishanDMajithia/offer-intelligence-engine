# Progress notes (project 2: Digital Retail Offer Intelligence)

Updated: 2026-12-02. Work copy: <PROJECT_FOLDER> (original folder is never changed).

## Setup facts
- No shell on the laptop in this session. SQL = MySQL Workbench on screen. Notebook = run on screen. Git push = after user says "publish".
- Raw files not on laptop at start: train.csv, item_data.csv. Official AV page is closed (no data link).
- Source used (user said yes): Kaggle user bharath901, dataset "AmExpert 2019" (re-upload, license "Unknown").
- campaign_data.csv: 28 rows, ids 1-30 without 14 and 15. This is normal for this dataset.

## Done
- [x] Step 0 done: all 7 CSVs present, row counts match 00_START_HERE.md (train 78,369; test 50,226; mapping 92,663; demographics 760; transactions 1,324,566; items 74,066; campaigns 28; 18 train + 10 test campaigns).
- [x] train.csv downloaded and checked: 78,369 rows, 729 redeemed, 18 campaigns. OK.
- [x] Work copy created. 01_load_data.sql paths changed to the work copy (local run version; restore placeholder before publish).
- [x] item_data.csv: first two Kaggle downloads stalled; user downloaded it by hand (zip, 358,732 bytes). Checked rows = 74,066. Placed in work copy data\raw.
- [x] customer_transaction_data.csv (51.6 MB) copied into work copy (via SendUserFile uuid). 1,324,566 rows.

## Next
Step 1 SQL 00-06 in Workbench, anchor checks -> Step 2 notebook -> Step 3 Power BI -> ...

## Step 1 done: SQL pipeline (checked)
- Ran sql/00 to 06 in order, plus 04.1 batches. All ETL processes COMPLETE. Leakage check: 0 violations.
- Anchor check in MySQL, all match 00_START_HERE.md: train 78,369; test 50,226; campaigns 28 (18 historical, 10 future); coupon-item mappings 92,663; demographics 760; transactions 1,324,566; items 74,066.
- Train redemptions 729; rate 0.9302%.
- mart_offer_features rows: 128,595 (78,369 train + 50,226 test).
- Power BI views (vw_pbi_*) created.
- Note: sql/01_load_data.sql has local paths now. Restore the C:/CHANGE_ME placeholder before publishing.
- Next: Step 2 (.env, notebook, model outputs).

## Step 2 done: model (run by the user in Command Prompt, results read and checked by Claude)
- .env created by the user (never committed; in .gitignore). Notebook run with nbconvert; executed copy: notebooks/01_redemption_propensity_model_executed.ipynb (no password or user name inside).
- Counts in notebook match SQL: train 78,369; test 50,226; train redemptions 729 (0.9302%).
- Validation = latest 3 start dates = campaigns 10, 11, 12, 13 (11 and 12 share a start date). Model train rows 48,708; validation rows 29,661.
- Baseline redemption rate (validation): 1.2508%. (Model-train rate 0.7350%.)
- PR-AUC 0.0638. Lift@10% 4.61x (top 10% rate 5.7634%). Recall@10% 46.09%.
- Decile 1 rate 5.76% (171 of 371 validation redemptions); decile 10 rate 0.13%.
- 0.5 threshold: precision 3.9%, recall 61.5% for redemptions (accuracy 80.7% is not useful here).
- Files saved: outputs/model/train_scored.csv, decile_summary.csv, test_propensity_scores.csv, submission.csv (all git-ignored).
- Limit: only 371 validation redemptions, so results are noisy. Ranking value shown; no causal or money claim.

## Step 3 in progress: Power BI (stopped for the day, 2026-12-02)
- Saved as powerbi/offer_intelligence_dashboard.pbix. Import mode, database digital_offer_analytics, root login (user typed the password in Power BI).
- Loaded 8 views and renamed the tables to match 02_DAX_MEASURES.md (vw_pbi_campaign, coupon, coupon_category, customer, data_quality, offer_features, offer_history, transactions). Skipped vw_pbi_category_profile (not in the guide).
- All DAX measures from 02_DAX_MEASURES.md typed in (except the model_scores ones; model_scores CSV not imported yet). All sit in table vw_pbi_offer_history.
- Checked in Power BI: Offers Sent 78,369; Redemptions 729; Redemption Rate 0.93% (matches SQL).
- Page 1 so far: one card visual with 6 KPIs. Problems to fix: counts show "78K" (need full numbers), rate shows 0.01 (needs % format).
- Not built yet: relationships check, rest of page 1, pages 2 to 5, page names, import train_scored.csv for page 4, screenshots.
- Tips learned: keep batches short (focus errors); field-list search needs ctrl+a before typing; Power BI shows a Save dialog that needs the full path via Save As > Browse this device.

## Step 3 update (dashboard rebuilt)
- Dashboard rebuilt as 5 pages (Overview, Customers, Brands, Targeting, Controls) in the PBIP project in powerbi/. Old two pages deleted. Saved 9:48 PM.
- Page 4 uses a new table model_scores (from outputs/model/train_scored.csv, latest 3 campaign dates). Numbers match the CSV: 29,661 offers, 371 redemptions, 1.25% overall, top 10% = 5.76%, lift 4.61, 46.1% of redemptions in top 10%.
- Checked against raw files / SQL: 78,369 offers, 729 redemptions, 0.93%, 1,428 customers, 247 redeemers, 866 coupons; match bands (all matched 74,888 / 0.899%; partial 1,929 / 2.748%; none 1,442 / 0.139%; under 50% 110 / 0.909%); category sales and coupon counts; total sales 151.8M, 1,582 customers, 5,528 brands.
- Small measure edits: format strings added; Review Checks wrapped in COALESCE (page 5 now shows Checks run instead).
- Open: 5 screenshots (PDF export opened in Chrome; needs saving), findings, measures doc, interview story, publish checklist. The .pbix file is older than the PBIP project.

## Dashboard restyle and finish (2026-12-02, evening)
- Pro layout rebuilt (navy header, grey page, white cards, orange top line on KPI cards). First colour set looked "AI-made" (round corners, peach cards), so I made it flat: square corners, navy and orange only.
- Power BI turns a corner radius of 0 into the default rounded corners. Fix: shape type Rectangle (87 shape files changed).
- A stale second Power BI window once overwrote files on disk. Rule: keep ONE window.
- Old duplicate pages deleted. 5 pages remain (Overview, Customers, Brands, Targeting, Controls). Saved 11:00 pm.
- Power BI restarted by itself after a window switch; model_scores showed blank until Refresh > Data. Refresh worked (MySQL login was already saved).
- Header title box was too short (grey scrollbar bar showed). Height raised from 34 to 42.
- 5 screenshots saved in powerbi/screenshots (exact names). Checked: no file paths, no names, no passwords shown.
- Step 5 done: docs/05_FINDINGS_TEMPLATE.md (5 findings + controls note), README Results and Dashboard.
- Step 6 done: docs/08_MEASURES_EXPLAINED.md (measures in plain words + 8 interview questions).
- Step 7 done: docs/06_INTERVIEW_STORY.md rewritten; one honest sentence about AI-written measures in README; sql/01_load_data.sql placeholder restored (C:/CHANGE_ME/...). Local run now needs the real path again.
- genai/03: replaced the invented example with 4 real entries (user to confirm they are true).
- .gitignore: added Power BI cache.abf and localSettings.json.
- Step 8 open: model_scores.tmdl has a laptop path (<PROJECT_FOLDER>\outputs\model\train_scored.csv). Fix in the clean publish copy only. Notebook "fresh environment" run not done.
- STOP: report to K, wait for "publish".

## Dashboard redesign (2027 style) - done
- Rebuilt all 5 pages from K's design guide: dark left rail with page buttons, light grey canvas, white rounded cards, indigo for the key answer and grey for the rest, action titles, "Key insight" strip, tidy column names, data labels, no gridlines.
- Old 5 pages deleted. 5 new screenshots saved over the old ones (same names).
- Not done (needs new DAX or bookmarks, so skipped on purpose): "Target top X%" slider, the (i) info button, dynamic insight text (strip text is fixed).
- Known small issues: campaign table on Overview still scrolls (28 campaigns); green PASS pills on Controls did not apply (status shows plain text); some count cards show no thousands comma.
- Waiting for K to say "publish".

## 2026-12-03 - Dashboard restore
- A stale Power BI session had overwritten the new 5-page design on disk with the old flat pages. Restored from the sandbox backup, applied in Desktop, deleted the 5 old pages, saved. Disk now holds only s1..s5 pages.
- Still open (small): green PASS pills on Controls, thousands commas on count cards (78369, 1428, 1582, 5528), Overview campaign table scrolls.
- Not built on purpose: "Target top X%" slider, (i) button, dynamic insight text (need new DAX/bookmarks).
- Rule: keep ONE Power BI window open; close the app before editing files on disk.
- Next: wait for K's "publish".

## 2026-12-03 - Dashboard extras (K approved DAX and any feature; AI-assisted design is disclosed)
- Done: thousands commas on count cards (measure formatString #,0); Overview campaign table fits with no scroll (font 6).
- Done: Targeting "Top X% of offers" selector (table 'Target Pct' = GENERATESERIES(10,100,10); measures 'Rate in Target Group', 'Lift in Target Group', 'Capture in Target Group'). Drives the 3 right-hand KPI cards. Default (no pick) = top 10%.
- Not working: green PASS pills on Controls (tried static, conditional rule and DAX colour measures 'Status Back Color'/'Status Font Color'; table ignores them). Measures are in the model, unused.
- Not built: (i) info button, dynamic insight text.
- Screenshots 01, 03, 04, 05 retaken.

## 2026-12-03 - Dashboard: dynamic insights and info overlay (done, following the 2027 guide)
- Key insight strip on every page is now a DAX text measure and changes with the filters (Insight Overview, Customers, Brands, Controls in vw_pbi_offer_history; Insight Targeting in model_scores). Checked: Overview with campaign type Y gives "about 1 in 220 offers (0.45%), 0.5 times the overall rate".
- (i) About button on the left rail of every page opens a "Project story" overlay (issue, what I did, what I found, how to read the page, limits). Built with bookmarks (b_info_open_N / b_info_close_N) and hidden visuals (ov_dim, ov_panel, ov_close). In Desktop use Ctrl+click to test.
- Fixed two DAX mistakes found while testing (a RETURN with no VAR, a variable called pass).
- Left out on purpose: a "categories with sales but no coupons" count in the Brands insight. My first DAX for it returned nothing, so it is not shown. The chart title still says fuel and alcohol have no coupons; that line was written earlier and is not re-checked here.
- Still open: green PASS pills (table ignores colour rules; the guide's SVG image-URL measure is the next thing to try). Screenshots 01-05 all retaken after these changes.
- 2026-12-03 later: green PASS pills now work on Controls using the guide's SVG route (measure 'Status Pill' in vw_pbi_offer_history, data category Image URL, image size 22 x 64 px, table totals off). The unused 'Status Back Color' and 'Status Font Color' measures are still in the model. Screenshot 05 retaken.
