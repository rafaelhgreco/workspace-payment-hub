# Step 03 — Stories (Tiger)

## Purpose
Write epics (EP-xx), stories (ST-xx), and functional tasks (FT-xx) with Gherkin acceptance criteria.

## Inputs
- Business rules from step 02
- `knowledge/templates/template-functional-history.md`

## Steps
1. Hierarchy: Epic EP-xx -> Story ST-xx -> Functional task FT-xx. IDs sequential across the file.
2. Story format: "As a <actor>, I want <capability>, So that <benefit>".
3. Functional tasks describe business behavior only (no technical tasks).
4. Acceptance criteria: Gherkin. Each scenario has `@AC-xx` and at least one `@BR-xx` tag. Every BR must be covered by at least one scenario.
5. Keywords and tags in English; scenario text in `output_language`.

## Outputs
- Epics and stories section content for `01-functional-stories.md`

## Gate
Proceed to step 04. Status remains `tiger_in_progress`.
