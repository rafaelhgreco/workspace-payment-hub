# Step 01 — Preflight (Turtle)

## Purpose
Verify graphify output exists for all target repositories before proceeding.

## Inputs
- `demand-context.json` (status: `tiger_review`, `approvals[].stage: tiger_review`)
- `knowledge/repositories/<repo>/graphify-out/` for each target repo
- `docs/arquitetura/MODULAR_STRUCTURE.md` (module structure rules)

## Steps
1. For each repository in `targetRepositories`, check that `knowledge/repositories/<repo>/graphify-out/` exists.
2. **MANDATORY**: Verify graphify output includes **module-level analysis**:
   - Module boundaries detected (`modules.<name>` packages)
   - Cross-module dependencies (should be zero)
   - Port interfaces and implementations mapped
   - Domain events published/consumed per module
3. If any repo lacks graphify output **or** module analysis, stop and ask the human to run graphify on that repo with modular extraction enabled.
4. If all repos have graphify output with module analysis, proceed to step 02.

## Outputs
- Confirmation that graphify is available for all target repos with module analysis

## Gate
Proceed to step 02. Status remains `tiger_in_progress` → `turtle_in_progress`.