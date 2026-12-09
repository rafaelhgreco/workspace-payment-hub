# Step 02 — Impact Analysis (Turtle)

## Purpose
Analyze impact by layer and record inferences.

## Inputs
- `delivery/01-functional-stories.md`
- `knowledge/guides/commons/` and `knowledge/guides/<demandType>/`
- Graphify output of target repos

## Steps
1. Analyze the impact of the stories on each layer (domain, adapter, port, config, migration, etc.).
2. Record inferences as `[INF-xx]` with a description and the layer affected.
3. Mark inferences that need human confirmation.

## Outputs
- Impact analysis content for `02-tech-spec.md`
- List of `[INF-xx]` inferences

## Gate
Proceed to step 03. Status remains `turtle_in_progress`.
