# Step 03 — Code TDD (Termite)

## Purpose
Implement tasks with TDD (RED -> GREEN -> REFACTOR), one Conventional Commit per task.

## Inputs
- `delivery/03-implementation-plan.md`
- `delivery/02-tech-spec.md`

## Steps
1. For each task in the plan:
   a. Write a failing test (RED).
   b. Implement code to pass the test (GREEN).
   c. Refactor while keeping tests passing (REFACTOR).
2. Commit with Conventional Commits format, one per task, using `LEFTHOOK=0`.
3. Update `demand-context.json` status to `termite_code` as tasks are completed.

## Outputs
- Source code changes in `repos/<name>/`
- Conventional Commits (one per task)
- `demand-context.json` (status: `termite_code`)

## Gate
All tasks implemented and commitated. Proceed to VERIFY.
