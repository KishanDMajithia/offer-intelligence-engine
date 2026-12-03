# Claude Cowork Checkpoint Prompts

## 1 — After raw data load

> Review the row counts, date ranges, target distribution, key uniqueness and referential-integrity outputs I paste below. Do not suggest modelling yet. Tell me which checks pass, which need investigation, and what business risk each failed check could create.

## 2 — Before analytical tables

> Review my source-table grain and relationships. For each table, state its grain and join keys. Identify where many-to-many joins could duplicate offer impressions. Do not write new SQL until you explain the duplication risks.

## 3 — Feature leakage review

> Audit the feature mart strictly for data leakage. For every feature tell me whether information could occur after campaign start. The rule is transaction_date < campaign_start_date. Flag anything unsafe and explain each risk in business language.

## 4 — First business analysis

> I will paste query outputs. For each give me: (1) fact, (2) likely interpretation, (3) alternative explanation, (4) business action/question, and (5) what the data cannot prove. Do not manufacture causal claims.

## 5 — Power BI KPI QA

> Here are my Power BI KPI values and matching SQL outputs. Compare them one by one. If they differ, help me diagnose relationship/filter-context issues before I build more visuals.

## 6 — Dashboard review

> Review this dashboard screenshot as a business decision tool. For each visual ask: What decision does this support? Tell me what to remove, move, rename or add. Prioritize clarity and actionability over aesthetics.

## 7 — ML before running

> Explain the Logistic Regression notebook to me as a business analyst. For each feature group tell me why it might help rank redemption. Confirm the validation split is time-based and explain why accuracy is not the headline metric.

## 8 — ML results

> I will paste precision, recall, PR-AUC, lift and decile results. Explain them in plain English. Do not call the model good merely because a metric increased. Help me decide whether the ranking is useful enough for a targeting use case.

## 9 — Targeting simulator

> Help me convert historical validation scores into a retrospective targeting simulator. It must show selected population %, offers selected, actual redemptions captured, redemption rate, offers avoided and lift. Do not describe this as guaranteed future performance.

## 10 — GitHub review

> Act as a hiring manager for an entry-level analytics role. Review the repository for SQL expertise, business problem solving, Power BI, responsible GenAI use and appropriate ML exposure. Flag unsupported claims or sections that look AI-generated without ownership.
