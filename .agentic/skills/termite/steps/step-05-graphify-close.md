# Step 05 — Graphify and Close (Termite)

## Purpose
Request graphify confirmation from the human and archive the demand.

## Inputs
- `demand-context.json` (status: `termite_verify`, `approvals[].stage: termite_verify`)
- List of changed repositories

## Steps
1. Ask the human to run graphify on changed repos: `graphify update .` in each affected repo.
2. Record `graphify.requestedAt` and `graphify.repos` in `demand-context.json`.
3. Wait for human confirmation (`graphify.confirmedBy` and `graphify.confirmedAt`).
4. Set status to `done` and add history entry `{from: termite_verify, to: done, at, by: termite}`.
5. Move `artifacts/active/<slug>/` to `artifacts/archive/<slug>/`.
6. Set status to `archived` and add history entry `{from: done, to: archived, at, by: termite}`.

## Outputs
- `graphify.confirmedBy` and `graphify.confirmedAt` in `demand-context.json`
- Demand moved to `artifacts/archive/<slug>/`
- `demand-context.json` (status: `archived`)

## Gate
Demand is complete and archived.
