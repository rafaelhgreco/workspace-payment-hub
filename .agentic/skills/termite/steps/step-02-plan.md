# Step 02 — Plan (Termite)

## Purpose
Write `delivery/03-implementation-plan.md` with tasks organized by module and layer, including mandatory scaffolding task.

## Inputs
- `delivery/02-tech-spec.md` (with Module Structure, Port Contracts, Cross-Module Communication sections)
- `delivery/01-functional-stories.md` (with `Module` field)
- `demand-context.json`
- `docs/padroes/MODULE_TEMPLATE.md` (scaffolding reference)

## Steps
1. Write `delivery/03-implementation-plan.md` with tasks including:

   **TASK 0 (MANDATORY FOR NEW MODULES)**: Scaffold module structure per `MODULE_TEMPLATE.md`
   - Module: `<modulo>`
   - Layer: `scaffold`
   - Repo: target repository
   - Dependencies: none
   - AC/BR: N/A (structural)
   - `test_scope`: architecture (ArchUnit test)

   **Subsequent tasks per module, ordered by layer**:
   - Domain: Entities, VOs, Enums, Policies, Events, Exceptions
   - Application Ports: In (UseCase, Command, Result), Out (Repository, EventPublisher, Notifier)
   - Application Service: UseCase implementation
   - Adapter In: Web Controller / Camel Route
   - Adapter Out: Persistence (Entity, Mapper, Adapter), Messaging (Adapter, Route), HTTP (PortOut, Adapter, ACL Mapper)
   - Config: `<Modulo>Config.java`
   - Migration: Flyway SQL (if new tables)
   - Architecture Test: `<Modulo>ArchitectureTest.java`

   For each task:
   - Module: `<modulo-kebab-case>`
   - Layer: `domain | application.port.in | application.port.out | application.service | adapter.in.web | adapter.in.camel | adapter.out.persistence | adapter.out.messaging | adapter.out.http | config | migration | architecture`
   - Repo: target repository
   - Dependencies: other task IDs (domain before application before adapters)
   - AC/BR coverage: list of AC-xx, BR-xx
   - `test_scope`: `unit` (domain, application, ports) | `unit+integration` (adapters) | `architecture` (ArchUnit)

2. **VALIDATION**: Tasks for a module MUST follow layer order: domain → application.port → application.service → adapter.in → adapter.out → config → migration → architecture. No skipping layers.

3. Set status to `termite_plan` (ready for human approval).

## Outputs
- `delivery/03-implementation-plan.md` with Task 0 (scaffold) + layered tasks per module
- `demand-context.json` (status: `termite_plan`)

## Gate
Human approves the plan (`approvals[].stage: termite_plan`) before proceeding to CODE.