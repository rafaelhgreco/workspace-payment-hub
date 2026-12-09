# Step 02 — Plan (Termite)

## Purpose
Write `delivery/03-implementation-plan.md` with tasks, layers, dependencies, AC/BR, and test_scope.

## Inputs
- `delivery/02-tech-spec.md`
- `delivery/01-functional-stories.md`
- `demand-context.json`

## Steps
1. Write `delivery/03-implementation-plan.md` with tasks including:
   - Layer (domain, adapter, port, config, migration, etc.)
   - Repo (target repository)
   - Dependencies (other tasks)
   - AC/BR coverage
   - `test_scope` (unit | unit+integration)
2. Set status to `termite_plan` (ready for human approval).

## Outputs
- `delivery/03-implementation-plan.md`
- `demand-context.json` (status: `termite_plan`)

## Gate
Human approves the plan (`approvals[].stage: termite_plan`) before proceeding to CODE.
