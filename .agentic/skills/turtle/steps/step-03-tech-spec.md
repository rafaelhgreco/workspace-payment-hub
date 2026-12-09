# Step 03 — Tech Spec (Turtle)

## Purpose
Write `delivery/02-tech-spec.md` with complete technical specification.

## Inputs
- Impact analysis from step 02
- `delivery/01-functional-stories.md`
- `design/` if present (frontend demands)

## Steps
1. Write `delivery/02-tech-spec.md` with sections:
   - Context
   - Sources
   - Impact by layer
   - Sequence diagrams (Mermaid)
   - Work decomposition
   - Risks
   - Inferences (`[INF-xx]`)
2. Highlight inferences that need human confirmation.
3. Set status to `turtle_review`.

## Outputs
- `delivery/02-tech-spec.md`
- `demand-context.json` (status: `turtle_review`)

## Gate
Human reviews the spec and records `approvals[].stage: turtle_review`. Branch is created only after approval.
