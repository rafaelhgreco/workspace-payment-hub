# Step 05 — Branch (Turtle)

## Purpose
Create branches in affected repos and register them in `branches[]`.

## Inputs
- `demand-context.json` (status: `turtle_review`, `approvals[].stage: turtle_review`)
- List of target repositories

## Steps
1. For each affected repo, create branch `<type>/<slug>` (type in feat|fix|refactor|chore|docs|test|perf|build|ci).
2. Register each branch in `branches[]` with `{repo, name, type, createdBy: turtle, createdAt}`.
3. Set status to `termite_plan`.
4. Add history entry `{from: turtle_review, to: termite_plan, at, by: turtle}`.

## Outputs
- Branches created in each affected repo
- `branches[]` populated in `demand-context.json`
- `demand-context.json` (status: `termite_plan`)

## Gate
Hand off to Termite. Status is `termite_plan`.
