# Agentic workspace

Purpose: Tiger (product) -> Turtle (architect) -> Termite (developer) workflow for feature delivery. All agent/skill/schema/guide files are in English; human-facing deliverables follow `output_language` (default pt-BR).

## Map
- `.agentic/agents/` model-routing subagents; `.agentic/skills/{tiger,turtle,termite}` the three agents; `.agentic/hooks/` hook for shell output compression
- `repos/<name>/` independent code repos (git-ignored)
- `artifacts/active/<story>/{delivery,design,demand-context.json}`; `artifacts/archive/`
- Split stories: `artifacts/active/<story>/{00-split.md,<part>/{delivery,design,demand-context.json}}`, commands take `<story>/<part>`
- `knowledge/guides/{commons,backend,database}`, `knowledge/templates`, `knowledge/repositories/<repo>/graphify-out`
- `schemas/demand-context.schema.json`; `docs/`; `skills-lock.md`

## Flow and gates
Tiger -> human review -> Turtle (+ branches) -> human review -> Termite (PLAN -> CODE TDD -> VERIFY) -> manual graphify request -> done.
Human approval is mandatory between agents. Termite also pauses after PLAN and after VERIFY. Status machine is in the schema: created, tiger_in_progress, tiger_review, turtle_in_progress, turtle_review, termite_plan, termite_code, termite_verify, awaiting_graphify, done, archived.

## Model routing
- Manual work (create, move, rename, edit files, scaffolding, verification commands, git ops): `file-operator`.
- Reasoning (investigation, analysis, architecture, review): `deep-thinker`. Project default model is the reasoning model configured in `.agentic/settings.json`.
- Use aliases only, never fixed model IDs.

## Split stories
A large story may be split into parts (e.g. backend then frontend) in the same workspace. Each part runs the full flow with its own `demand-context.json` (`part`, `dependsOn`); a part cannot start Tiger/Turtle until its `dependsOn` parts are `done`/`archived`. Branch: `<type>/<slug>-<part>`. Archive the workspace root only after the last part.

## Branches and commits
- Turtle creates `<type>/<slug>` in every affected repo; type in feat|fix|refactor|chore|docs|test|perf|build|ci, slug `[a-z0-9-]+`.
- Termite commits follow Conventional Commits.

## Graphify (manual)
At the end of VERIFY, Termite asks the human to run graphify on the changed repos and moves the demand to `done` only after confirmation.

## Shell
Shell commands pass through the RTK hook; see docs/research/rtk-setup.md. Prefer shell for bulk reads.

## Knowledge (lazy loading)
Load `knowledge/guides/commons/` always, plus guides for the demand's `demandType` (backend|frontend|database|fullstack) only.
`commons/project-structure-general.md` is a standing premise for every demand that creates or moves files: kind folders, one item per file, `<name>.<kind>.<ext>`, unit tests in `__tests__/`.

## Naming
Deliverables in `delivery/`: `01-functional-stories.md`, `02-tech-spec.md`, `03-implementation-plan.md`, `04-verification-report.md`. After `done`, move `artifacts/active/<story>/` to `artifacts/archive/<story>/`.

## graphify
- **graphify** (`.agentic/skills/graphify/SKILL.md`) - any input to knowledge graph. Trigger: `/graphify`
When the user types `/graphify`, use the installed graphify skill or instructions before doing anything else.
