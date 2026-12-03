# Claude Cowork Setup

## What you are trying to demonstrate

Not: **Claude built an ML project for me.**

Instead:

> I used Claude Cowork as a technical copilot. I owned the business questions, analytical design and validation, and used generative AI to remove implementation bottlenecks across SQL, Power BI, Python and documentation.

## 1. Create a dedicated workspace

Create a Cowork project named **Digital Retail Offer Intelligence** and give it access only to this repository folder.

Do not expose unrelated personal folders or credentials.

## 2. Files Claude should see

Give Cowork access to:

- `00_START_HERE.md`
- `docs/02_BUSINESS_PROBLEM.md`
- `docs/04_METHODOLOGY.md`
- all SQL files
- Power BI build guide
- DAX measures
- ML notebook
- dataset schema/data dictionary
- `genai/01_MASTER_COWORK_PROMPT.md`

You may let Cowork inspect raw CSVs locally for debugging, but do not put raw data in the public GitHub repository unless the dataset license permits redistribution.

Never give Claude your MySQL password.

## 3. Add persistent project instructions

Copy the contents of `genai/01_MASTER_COWORK_PROMPT.md` into Cowork's persistent project instructions/context if available. Otherwise paste it at the beginning of the main project thread.

## 4. Working pattern

### SQL phase

You decide the business question, run SQL and show errors/results to Claude.

Claude may explain errors, propose syntax fixes, inspect grain/joins, challenge leakage and suggest checks.

You rerun, reconcile counts and accept/reject changes.

### Power BI phase

You decide what business question each page answers and what decision the visual should support.

Claude may help with DAX, relationships, visual alternatives and troubleshooting.

You validate measures against SQL.

### ML phase

You define the purpose: ranking offer propensity. You approve the features and leakage rules.

Claude may help run/debug the notebook and explain metrics.

You decide whether the result is useful based on lift and interpretability.

### Documentation phase

Claude may propose wording, but you check every number and remove unsupported causal claims.

## 5. Evidence of GenAI skill

Do not publish massive chat transcripts.

Maintain `genai/03_AI_VALIDATION_LOG_TEMPLATE.md` with 5–10 meaningful examples:

**Problem → Prompt → Claude contribution → Risk → Your validation → Final decision**

Good examples include SQL join review, leakage review, MySQL debugging, DAX debugging, Python environment issues, model interpretation and README review.

## 6. Interview framing

> I treated Claude Cowork as a technical implementation partner rather than the analytical decision-maker. I defined the business questions, data grain, feature logic and dashboard requirements, then used Claude to accelerate SQL/Python implementation, troubleshoot errors and challenge my work. I independently validated generated outputs against source counts and SQL checks, and kept deterministic calculations outside the LLM.

## 7. Avoid these statements

Avoid:
- “Claude did the coding because I don't know Python.”
- “AI decided which features were important.”
- “Claude told me the insight.”

Prefer:
- “I specified the analytical requirements.”
- “AI accelerated implementation.”
- “I validated the output.”
- “I can explain the business meaning of the features and metrics.”
