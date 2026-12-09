# Step 05 — Compose and Handoff (Tiger)

## Purpose
Compose `delivery/01-functional-stories.md` from the three section templates, validate traceability, and hand off to human review.

## Inputs
- Business rules (step 02)
- Epics and stories (step 03)
- Use cases (step 04)
- `knowledge/templates/template-composition.md`

## Steps
1. Compose ONE file `delivery/01-functional-stories.md` with fixed section order:
   - Story title + one-paragraph context (status line: demand id, date)
   - Business rules
   - Epics and stories
   - Use cases
   - Traceability (matrix: BR | AC | UC | ST; every BR in at least one row; every AC exactly once)
   - Open questions
2. Remove all HTML comments from the output.
3. Validate traceability: every BR appears in at least one row; every AC appears exactly once.
4. Set status to `tiger_review` and add history entry `{from: tiger_in_progress, to: tiger_review, at, by: tiger}`.

## Outputs
- `delivery/01-functional-stories.md`
- `demand-context.json` (status: `tiger_review`)

## Gate
Human reviews `01-functional-stories.md` and records `approvals[].stage: tiger_review`. If changes are requested, status returns to `tiger_in_progress` (transition 2a).
