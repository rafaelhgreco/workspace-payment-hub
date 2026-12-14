# Step 03 — Code TDD (Termite)

## Purpose
Implement tasks with TDD (RED -> GREEN -> REFACTOR) following strict modular layer order, one Conventional Commit per task.

## Inputs
- `delivery/03-implementation-plan.md` (with modular tasks ordered by layer)
- `delivery/02-tech-spec.md` (with Module Structure, Port Contracts)
- `docs/padroes/MODULE_TEMPLATE.md` (code templates)
- `docs/padroes/CODIGO.md` (naming, dependency rules)
- `docs/padroes/TESTES.md` (test patterns per layer)

## Steps
1. For each task in the plan **in order** (Task 0 scaffold first, then domain → application → adapters → config → migration → architecture):

   a. **Write a failing test (RED)** — Following `TESTES.md` for the task's layer:
      - Domain: Pure unit test, no Spring, no mocks
      - Application Ports: Interface exists (compile check) or fake test
      - Application Service: Unit test with fakes for PortOut
      - Adapter In Web: `@WebMvcTest` with mocked UseCase
      - Adapter In Camel: Testcontainers IT with real RabbitMQ
      - Adapter Out Persistence: Testcontainers IT with real PostgreSQL
      - Adapter Out Messaging: Testcontainers IT with real RabbitMQ
      - Adapter Out HTTP: MockWebServer IT testing ACL mapping
      - Config: `@SpringBootTest` context loads
      - Migration: Flyway migrate test
      - Architecture: ArchUnit test runs

   b. **Implement code to pass the test (GREEN)** — Following `MODULE_TEMPLATE.md` and `CODIGO.md`:
      - **Strict package structure**: `com.v1.paymenthub.modules.<modulo>.<layer>.<tech>`
      - **Dependency rules**: Zero framework imports in domain/application; ACL in adapters.out.http and adapter.in.camel (consumer)
      - **Naming conventions**: Exact suffixes per `CODIGO.md` tables
      - **ACL Mappers**: Dedicated mapper class per cross-module boundary (never inline)

   c. **Refactor while keeping tests passing (REFACTOR)**:
      - Run `mvn test` (unit) and `mvn verify` (full) after each task
      - **ArchUnit must pass** — zero violations for module boundaries and layer rules
      - No cross-module imports introduced

2. **Commit with Conventional Commits format**, one per task, using `LEFTHOOK=0`:
   - Format: `<type>(<modulo>): <description>` — e.g., `feat(payments): add Payment entity with Money VO`
   - Types: `feat`, `fix`, `refactor`, `test`, `chore`, `docs`, `build`, `ci`, `perf`
   - Scope = module name (kebab-case)

3. Update `demand-context.json` status to `termite_code` as tasks are completed.

## Critical Rules During Implementation

| Rule | Enforcement |
|---|---|
| **Layer order** | Cannot implement adapter before domain/application ports exist |
| **No cross-module imports** | ArchUnit fails build if `modules.A` imports `modules.B` |
| **ACL required for sync calls** | Caller's `adapter.out.http` must have Mapper + PortOut interface |
| **Domain events for async** | Publisher defines event in `domain/event/`; consumer has Route + Mapper |
| **Shared kernel read-only** | Never modify `sharedkernel` from module code |
| **Config per module** | Each module has exactly one `<Modulo>Config.java` |
| **Health/Metrics in infra/** | Never in modules |

## Outputs
- Source code changes in `repos/<name>/src/main/java/com/v1/paymenthub/modules/<modulo>/...`
- Tests in `repos/<name>/src/test/java/com/v1/paymenthub/modules/<modulo>/...`
- Conventional Commits (one per task, scope = module)
- `demand-context.json` (status: `termite_code`)

## Gate
All tasks implemented and committed. `mvn verify` passes with 0 ArchUnit violations. Proceed to VERIFY.