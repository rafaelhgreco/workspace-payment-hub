# Step 04 — Review (Turtle)

## Purpose
Human reviews the tech spec before branch creation.

## Inputs
- `delivery/02-tech-spec.md`
- `demand-context.json` (status: `turtle_review`)

## Steps
1. Present `02-tech-spec.md` to the human for review.
2. Wait for explicit approval or change requests.
3. If approved: record `approvals[].stage: turtle_review` and proceed to step 05.
4. If changes requested: status remains `turtle_review`, await revised spec.

## Outputs
- `approvals[].stage: turtle_review` recorded in `demand-context.json`

## Gate
Human approval required before branch creation.
