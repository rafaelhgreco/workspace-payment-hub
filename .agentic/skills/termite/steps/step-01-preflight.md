# Step 01 — Preflight (Termite)

## Purpose
Check required tools before starting implementation.

## Inputs
- `demand-context.json` (status: `termite_plan`, `approvals[].stage: turtle_review`, `branches[]` filled)

## Steps
1. Check required tools: git, rust/cargo, cargo-nextest, node, docker (if integration), lefthook.
2. If any tool is missing, stop and ask the human to install it.
3. If all tools are available, proceed to step 02.

## Outputs
- Confirmation that all required tools are available

## Gate
Proceed to step 02. Status remains `termite_plan`.
