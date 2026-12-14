# Step 01 — Preflight (Termite)

## Purpose
Check required tools and validate branch naming follows modular convention before starting implementation.

## Inputs
- `demand-context.json` (status: `termite_plan`, `approvals[].stage: turtle_review`, `branches[]` filled)
- `docs/arquitetura/MODULAR_STRUCTURE.md` (branch naming convention)

## Steps
1. Check required tools: git, java/maven, docker (for Testcontainers), lefthook.
2. **MANDATORY**: Validate branch naming in `branches[]` follows modular convention:
   - Format: `feat/<modulo-kebab-case>-<slug>` (e.g., `feat/payments-receive-webhook`)
   - For split stories: `feat/<modulo>-<part>-<slug>` (e.g., `feat/payments-1-receive-webhook`)
   - If any branch doesn't match, stop and ask human to recreate branch.
3. Verify checked-out branch matches the repo's `branches[]` entry.
4. If all tools available and branches valid, proceed to step 02.

## Outputs
- Confirmation that all required tools are available and branches follow modular naming

## Gate
Proceed to step 02. Status remains `termite_plan`.