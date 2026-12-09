# Graph Report - workspace-payment-hub  (2026-12-09)

## Corpus Check
- 64 files · ~18,378 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 4 file(s) not represented in the graph (top: .toml 3, (none) 1)

## Summary
- 380 nodes · 329 edges · 59 communities (40 shown, 19 thin omitted)
- Extraction: 100% EXTRACTED · 0% INFERRED · 0% AMBIGUOUS
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `04870809`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- EP-03 Ajuste de arquitetura de pastas para todos os pacotes
- Development Guide — Backend
- Tarefas de implementação
- Tech Spec — Refatoração de estrutura de código e rota de healthcheck
- Fluxo Agentico — Agnóstico de Modelo
- link_dev_repos.py
- Agentic workspace
- BMAD-METHOD reference (technical patterns only)
- Code Patterns — Backend
- Development Guide — Commons
- Verification Report — Refatoração de estrutura + healthcheck + ajuste de arquitetura de pastas
- Testing Unit Guide — Backend
- Testing Unit Guide — Commons
- Step 01 — Preflight (Termite)
- Step 02 — Plan (Termite)
- Step 03 — Code TDD (Termite)
- Step 04 — Verify (Termite)
- Step 05 — Graphify and Close (Termite)
- Step 01 — Intake (Tiger)
- Step 02 — Business Rules (Tiger)
- Step 03 — Stories (Tiger)
- Step 04 — Use Cases (Tiger)
- Step 05 — Compose and Handoff (Tiger)
- Step 01 — Preflight (Turtle)
- Step 02 — Impact Analysis (Turtle)
- Step 03 — Tech Spec (Turtle)
- Step 04 — Review (Turtle)
- Step 05 — Branch (Turtle)
- Structure Guide — Backend
- Code Patterns — Commons
- Code Patterns — Database
- Development Guide — Database
- Epics and stories
- Split: <slug> em <parte-1> e <parte-2>
- Structure Guide — Database
- Testing Unit Guide — Database
- Use cases
- Template: Composition of 01-functional-stories.md
- Business rules
- Workspace Payment Hub — Estrutura Agentica (BMAD Method)
- Project Structure — General (Commons)
- Knowledge — Base de Conhecimento Agentica
- repositories — Graphfy Output
- skills-lock
- AGENTIC.md
- deep-thinker.md
- file-operator.md
- rtk-rewrite.sh
- termite/SKILL.md
- tiger/SKILL.md
- turtle/SKILL.md
- active/README.md
- archive/README.md
- artifacts/README.md
- decisions/README.md
- docs/README.md
- guides/README.md
- templates/README.md
- scripts/README.md

## God Nodes (most connected - your core abstractions)
1. `Development Guide — Backend` - 14 edges
2. `Fluxo Agentico — Agnóstico de Modelo` - 11 edges
3. `Agentic workspace` - 11 edges
4. `Tarefas de implementação` - 10 edges
5. `Tech Spec — Refatoração de estrutura de código e rota de healthcheck` - 8 edges
6. `BMAD-METHOD reference (technical patterns only)` - 8 edges
7. `EP-03 Ajuste de arquitetura de pastas para todos os pacotes` - 7 edges
8. `Verification Report — Refatoração de estrutura + healthcheck + ajuste de arquitetura de pastas` - 7 edges
9. `Testing Unit Guide — Backend` - 7 edges
10. `Testing Unit Guide — Commons` - 7 edges

## Surprising Connections (you probably didn't know these)
- None detected - all connections are within the same source files.

## Import Cycles
- None detected.

## Communities (59 total, 19 thin omitted)

### Community 0 - "EP-03 Ajuste de arquitetura de pastas para todos os pacotes"
Cohesion: 0.09
Nodes (21): Business rules, EP-01 Refatoração de estrutura de código, EP-02 Rota de healthcheck, EP-03 Ajuste de arquitetura de pastas para todos os pacotes, Epics and stories, Open questions, Refatoração de estrutura de código e rota de healthcheck, Respostas das Open Questions (+13 more)

### Community 1 - "Development Guide — Backend"
Cohesion: 0.12
Nodes (16): 10. Messaging (Camel + RabbitMQ), 11. REST API, 12. Local environment, 1. Architecture adopted, 2. Layers and responsibilities, 2a. Estrutura de subpastas por responsabilidade, 3. Payment input flow, 4. Processing inside the use case (+8 more)

### Community 2 - "Tarefas de implementação"
Cohesion: 0.12
Nodes (15): Definição de pronto (DoD), Implementation Plan — Refatoração de estrutura + healthcheck, Notas, Objetivo, Ordem de execução, T-01 — Criar pacotes vazios `adapter.in`, `adapter.out` e `config`, T-02 — Criar `HealthController` em `adapter.in/controller/`, T-03 — Criar classe de configuração Spring em `config` (+7 more)

### Community 3 - "Tech Spec — Refatoração de estrutura de código e rota de healthcheck"
Cohesion: 0.13
Nodes (14): 1. Visão geral, 2. Estrutura de pacotes e camadas, 2a. Estrutura de subpastas por responsabilidade (todos os pacotes), 3. Rota de healthcheck, 4. Dependências e integrações, 5. Testes, 6. Definition of Done, 7. Riscos e considerações (+6 more)

### Community 4 - "Fluxo Agentico — Agnóstico de Modelo"
Cohesion: 0.14
Nodes (13): Agentes e responsabilidades, Aprovações, Arquitetura de pastas (resumo), Como um modelo agentico opera este fluxo, Decisões registradas, Fluxo Agentico — Agnóstico de Modelo, Gates humanos, Graphify (manual, independente de modelo) (+5 more)

### Community 5 - "link_dev_repos.py"
Cohesion: 0.26
Nodes (4): link_one(), load_config(), main(), remove_one()

### Community 6 - "Agentic workspace"
Cohesion: 0.17
Nodes (11): Agentic workspace, Branches and commits, Flow and gates, graphify, Graphify (manual), Knowledge (lazy loading), Map, Model routing (+3 more)

### Community 7 - "BMAD-METHOD reference (technical patterns only)"
Cohesion: 0.22
Nodes (8): a) How an agent is defined, b) Workflows, BMAD-METHOD reference (technical patterns only), c) Lazy loading, d) Model routing, e) Skills worth adapting (recommendation only, phase 2), Patterns adopted, Patterns discarded

### Community 8 - "Code Patterns — Backend"
Cohesion: 0.22
Nodes (8): 1. Stack (per `docs/arquitetura/STACK.md` in the repository), 2. Java code conventions, 3. Code rules by layer, 4. Package structure, Adapters, Code Patterns — Backend, Domain and application, Methods

### Community 9 - "Development Guide — Commons"
Cohesion: 0.22
Nodes (8): 1. Hexagonal Architecture (Ports & Adapters), 2. Responsibility separation by layer, 3. Idempotency, 4. Error handling by type, 5. Quality and tooling (planned), Core principles, Dependency rule, Development Guide — Commons

### Community 10 - "Verification Report — Refatoração de estrutura + healthcheck + ajuste de arquitetura de pastas"
Cohesion: 0.25
Nodes (7): Definition of Done, Detalhe por tarefa, Estrutura final de pastas, Próximo passo, Regras de negócio validadas, Resultado dos testes, Verification Report — Refatoração de estrutura + healthcheck + ajuste de arquitetura de pastas

### Community 11 - "Testing Unit Guide — Backend"
Cohesion: 0.25
Nodes (7): 1. Strategy by layer, 2. In-memory fakes (core), 3. Integration tests (adapters), 4. Minimum scenarios, 5. Java test naming, 6. Determinism, Testing Unit Guide — Backend

### Community 12 - "Testing Unit Guide — Commons"
Cohesion: 0.25
Nodes (7): 1. Test naming, 2. Test structure, 3. Fakes vs Mocks, 4. Minimum coverage scenarios, 5. Determinism, 6. Where to place, Testing Unit Guide — Commons

### Community 13 - "Step 01 — Preflight (Termite)"
Cohesion: 0.29
Nodes (6): Gate, Inputs, Outputs, Purpose, Step 01 — Preflight (Termite), Steps

### Community 14 - "Step 02 — Plan (Termite)"
Cohesion: 0.29
Nodes (6): Gate, Inputs, Outputs, Purpose, Step 02 — Plan (Termite), Steps

### Community 15 - "Step 03 — Code TDD (Termite)"
Cohesion: 0.29
Nodes (6): Gate, Inputs, Outputs, Purpose, Step 03 — Code TDD (Termite), Steps

### Community 16 - "Step 04 — Verify (Termite)"
Cohesion: 0.29
Nodes (6): Gate, Inputs, Outputs, Purpose, Step 04 — Verify (Termite), Steps

### Community 17 - "Step 05 — Graphify and Close (Termite)"
Cohesion: 0.29
Nodes (6): Gate, Inputs, Outputs, Purpose, Step 05 — Graphify and Close (Termite), Steps

### Community 18 - "Step 01 — Intake (Tiger)"
Cohesion: 0.29
Nodes (6): Gate, Inputs, Outputs, Purpose, Step 01 — Intake (Tiger), Steps

### Community 19 - "Step 02 — Business Rules (Tiger)"
Cohesion: 0.29
Nodes (6): Gate, Inputs, Outputs, Purpose, Step 02 — Business Rules (Tiger), Steps

### Community 20 - "Step 03 — Stories (Tiger)"
Cohesion: 0.29
Nodes (6): Gate, Inputs, Outputs, Purpose, Step 03 — Stories (Tiger), Steps

### Community 21 - "Step 04 — Use Cases (Tiger)"
Cohesion: 0.29
Nodes (6): Gate, Inputs, Outputs, Purpose, Step 04 — Use Cases (Tiger), Steps

### Community 22 - "Step 05 — Compose and Handoff (Tiger)"
Cohesion: 0.29
Nodes (6): Gate, Inputs, Outputs, Purpose, Step 05 — Compose and Handoff (Tiger), Steps

### Community 23 - "Step 01 — Preflight (Turtle)"
Cohesion: 0.29
Nodes (6): Gate, Inputs, Outputs, Purpose, Step 01 — Preflight (Turtle), Steps

### Community 24 - "Step 02 — Impact Analysis (Turtle)"
Cohesion: 0.29
Nodes (6): Gate, Inputs, Outputs, Purpose, Step 02 — Impact Analysis (Turtle), Steps

### Community 25 - "Step 03 — Tech Spec (Turtle)"
Cohesion: 0.29
Nodes (6): Gate, Inputs, Outputs, Purpose, Step 03 — Tech Spec (Turtle), Steps

### Community 26 - "Step 04 — Review (Turtle)"
Cohesion: 0.29
Nodes (6): Gate, Inputs, Outputs, Purpose, Step 04 — Review (Turtle), Steps

### Community 27 - "Step 05 — Branch (Turtle)"
Cohesion: 0.29
Nodes (6): Gate, Inputs, Outputs, Purpose, Step 05 — Branch (Turtle), Steps

### Community 28 - "Structure Guide — Backend"
Cohesion: 0.29
Nodes (6): 1. Canonical package structure, 2. Dependency direction and responsibilities, 3. Package conventions, 4. Java file conventions, 5. Database and migrations (Flyway), Structure Guide — Backend

### Community 29 - "Code Patterns — Commons"
Cohesion: 0.29
Nodes (6): 1. General naming, 2. Code writing rules, 3. Error handling, 4. Git (reusable), 5. Logs, Code Patterns — Commons

### Community 30 - "Code Patterns — Database"
Cohesion: 0.29
Nodes (6): 1. SQL naming conventions, 2. Recommended SQL types, 3. Flyway migration structure, 4. Reusable query patterns, 5. Uniqueness constraint for idempotency, Code Patterns — Database

### Community 31 - "Development Guide — Database"
Cohesion: 0.29
Nodes (6): 1. Data model — Payments, 2. Payment statuses, 3. Idempotency in the database, 4. Flyway, 5. Database environment, Development Guide — Database

### Community 32 - "Epics and stories"
Cohesion: 0.29
Nodes (6): EP-01 <epic title>, Epics and stories, Minimal example, ST-01 Cancel an appointment, ST-01 <story title>, Template: Epics, stories and functional tasks

### Community 33 - "Split: <slug> em <parte-1> e <parte-2>"
Cohesion: 0.29
Nodes (6): 1. Escopo de <parte-1>, 2. Escopo de <parte-2>, 3. Contrato entre as partes, 4. Dependências e riscos, 5. Próximos passos, Split: <slug> em <parte-1> e <parte-2>

### Community 34 - "Structure Guide — Database"
Cohesion: 0.33
Nodes (5): 1. Migrations folder, 2. SQL file conventions, 3. Database object conventions, 4. SQL types by use, Structure Guide — Database

### Community 35 - "Testing Unit Guide — Database"
Cohesion: 0.33
Nodes (5): 1. Test strategy, 2. Test database, 3. Minimum scenarios, 4. Migration validation example (pseudocode), Testing Unit Guide — Database

### Community 36 - "Use cases"
Cohesion: 0.33
Nodes (5): Minimal example, Template: Use cases, UC-01 Cancel an appointment, UC-01 <use case title>, Use cases

### Community 37 - "Template: Composition of 01-functional-stories.md"
Cohesion: 0.40
Nodes (4): Open questions, Section order, Template: Composition of 01-functional-stories.md, Traceability

### Community 38 - "Business rules"
Cohesion: 0.50
Nodes (3): Business rules, Minimal example, Template: Business rules

### Community 39 - "Workspace Payment Hub — Estrutura Agentica (BMAD Method)"
Cohesion: 0.50
Nodes (3): Convenção, Workspace Payment Hub — Estrutura Agentica (BMAD Method), Árvore de pastas

## Knowledge Gaps
- **19 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Should `EP-03 Ajuste de arquitetura de pastas para todos os pacotes` be split into smaller, more focused modules?**
  _Cohesion score 0.09090909090909091 - nodes in this community are weakly interconnected._
- **Should `Development Guide — Backend` be split into smaller, more focused modules?**
  _Cohesion score 0.11764705882352941 - nodes in this community are weakly interconnected._
- **Should `Tarefas de implementação` be split into smaller, more focused modules?**
  _Cohesion score 0.125 - nodes in this community are weakly interconnected._
- **Should `Tech Spec — Refatoração de estrutura de código e rota de healthcheck` be split into smaller, more focused modules?**
  _Cohesion score 0.13333333333333333 - nodes in this community are weakly interconnected._
- **Should `Fluxo Agentico — Agnóstico de Modelo` be split into smaller, more focused modules?**
  _Cohesion score 0.14285714285714285 - nodes in this community are weakly interconnected._