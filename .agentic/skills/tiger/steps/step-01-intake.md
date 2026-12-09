# Step 01 — Intake (Tiger)

## Purpose
Read the demand (text, file, or ticket) and run one round of clarifying questions with the human.

## Inputs
- Demand description (provided by the human)
- `knowledge/guides/commons/` (always)
- `knowledge/guides/<demandType>/` (backend, database, or fullstack)

## Steps
1. Read the demand and identify: actors, capabilities, benefits, constraints.
2. If anything is ambiguous or missing (business rules inferred, open gaps), ask the human in one round of questions.
3. Record answers; mark anything still inferred as `inferred` source (to appear in Open questions).
4. Create `artifacts/active/<slug>/demand-context.json` with status `tiger_in_progress` and a `history` entry `{from: null, to: tiger_in_progress, at, by: tiger}`.
5. Also record `created` in history: `{from: null, to: created, at, by: tiger}` then `{from: created, to: tiger_in_progress, at, by: tiger}`.

## Outputs
- `demand-context.json` (status: `tiger_in_progress`)
- List of open questions to resolve before proceeding

## Gate
After the human answers, proceed to step 02. Status remains `tiger_in_progress`.
