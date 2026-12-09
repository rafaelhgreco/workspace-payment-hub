# Step 04 — Verify (Termite)

## Purpose
Run verification commands and produce `delivery/04-verification-report.md`.

## Inputs
- `delivery/03-implementation-plan.md`
- Source code changes in `repos/<name>/`

## Steps
1. Run real verification commands (lint, tests, schema validation).
2. Build AC/BR -> test -> type -> result matrix in `delivery/04-verification-report.md`.
3. On failure, return to TDD for the affected task (max 2 retries via `verifyRetries`, then stop and report).
4. On success, set status to `termite_verify`.

## Outputs
- `delivery/04-verification-report.md`
- `demand-context.json` (status: `termite_verify`)

## Gate
Human approves the verify (`approvals[].stage: termite_verify`) before proceeding to graphify.
