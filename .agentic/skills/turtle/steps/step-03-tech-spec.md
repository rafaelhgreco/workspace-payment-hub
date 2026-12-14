# Step 03 — Tech Spec (Turtle)

## Purpose
Write `delivery/02-tech-spec.md` with complete technical specification including mandatory modular structure.

## Inputs
- Impact analysis from step 02 (with Module Impact Table + Cross-Module Dependencies)
- `delivery/01-functional-stories.md` (with `Module` field on each ST-xx)
- `design/` if present (frontend demands)
- `docs/arquitetura/MODULAR_STRUCTURE.md`
- `docs/arquitetura/MODULE_COMMUNICATION.md`
- `docs/padroes/MODULE_TEMPLATE.md`

## Steps
1. Write `delivery/02-tech-spec.md` with **mandatory sections**:

   **A. Context** — Business context, module(s) involved

   **B. Sources** — Links to stories, ADRs, graphify output

   **C. Module Structure** (MANDATORY) — For each affected module:
   ```
   ## Module: <modulo-kebab-case>
   
   ### Package Tree
   com.v1.paymenthub.modules.<modulo>
   ├── domain/model/<Agregado>.java
   ├── domain/policy/<Policy>.java
   ├── domain/event/<Event>.java
   ├── domain/exception/<Exception>.java
   ├── application/port/in/<UseCase>.java
   ├── application/port/in/<Command>.java
   ├── application/port/in/<Result>.java
   ├── application/port/out/<Repository>.java
   ├── application/port/out/<EventPublisher>.java
   ├── application/port/out/<Notifier>.java (se sync)
   ├── application/service/<Service>.java
   ├── adapter/in/web/<Controller>.java
   ├── adapter/in/camel/<Route>.java
   ├── adapter/out/persistence/<Entity>.java
   ├── adapter/out/persistence/<Mapper>.java
   ├── adapter/out/persistence/<Adapter>.java
   ├── adapter/out/messaging/<Adapter>.java
   ├── adapter/out/http/<Notifier>.java (PortOut)
   ├── adapter/out/http/<Adapter>.java
   ├── adapter/out/http/<Mapper>.java (ACL)
   └── config/<Modulo>Config.java
   ```

   **D. Port Contracts** — For each module:
   - `PortIn`: Interface + Command + Result (exact signatures)
   - `PortOut`: Interfaces (Repository, EventPublisher, Notifier)
   - `DomainEvents`: Published events with schema (version, fields)

   **E. Cross-Module Communication** — For each `[INF-xx]` from impact analysis:
   - Sync: Caller Module → PortOut (interface) → ACL Mapper → Callee Module PortIn
   - Async: Publisher Module → DomainEvent (schema, version, routing) → Consumer Module Route → ACL Mapper → PortIn
   - Shared Kernel: Any changes to `Money`, `PaymentId`, enums

   **F. Sequence Diagrams (Mermaid)** — Showing:
   - Intra-module flow (controller → usecase → domain → ports → adapters)
   - Inter-module sync flow (with ACL)
   - Inter-module async flow (with event, broker, consumer)

   **G. Work Decomposition** — Tasks grouped by module, then by layer (domain → application → adapter.in → adapter.out → config)

   **H. Risks** — Including: module boundary violations, ACL mapping errors, event schema evolution, shared kernel changes

   **I. Inferences (`[INF-xx]`)** — From step 02, with highlight on those needing human confirmation

2. Highlight inferences that need human confirmation.

3. Set status to `turtle_review`.

## Outputs
- `delivery/02-tech-spec.md` with all mandatory sections above
- `demand-context.json` (status: `turtle_review`)

## Gate
Human reviews the spec and records `approvals[].stage: turtle_review`. Branch is created only after approval.