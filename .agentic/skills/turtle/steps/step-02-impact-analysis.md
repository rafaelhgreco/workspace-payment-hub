# Step 02 — Impact Analysis (Turtle)

## Purpose
Analyze impact by module and layer, record inferences including cross-module dependencies.

## Inputs
- `delivery/01-functional-stories.md` (with `Module` field on each ST-xx)
- `knowledge/guides/commons/` and `knowledge/guides/<demandType>/`
- Graphify output of target repos (with module analysis)
- `docs/arquitetura/MODULAR_STRUCTURE.md`
- `docs/arquitetura/MODULE_COMMUNICATION.md`

## Steps
1. **Module Impact Table**: For each module mentioned in stories, create a table:

   | Module | Domain Impact | Application Impact | Adapter In Impact | Adapter Out Impact | Config Impact | Migration |
   |---|---|---|---|---|---|---|
   | payments | New VO, Policy | New UseCase, PortOut | New Controller/Route | New Repository Adapter | PaymentsConfig | V<next>__payments_... |

2. **Cross-Module Dependencies**: Analyze and record `[INF-xx]` for:
   - Synchronous calls: Module A → Module B via PortOut + ACL (requires new PortOut in A, ACL mapper)
   - Asynchronous events: Module A publishes DomainEvent → Module B consumes (requires event versioning, consumer route)
   - Shared Kernel changes: Any modification to `Money`, `PaymentId`, enums (affects ALL modules)

3. **ACL Requirements**: For each cross-module sync call, infer required ACL mapper (location: caller's `adapter.out.http` or `adapter.in.camel`).

4. **Domain Event Contracts**: For each async flow, infer event schema, version, routing key, DLQ strategy.

5. Record all inferences as `[INF-xx]` with: description, module(s) affected, layer(s), needs-human-confirmation (boolean).

6. Mark inferences that need human confirmation.

## Outputs
- Impact analysis content for `02-tech-spec.md` with Module Impact Table + Cross-Module Dependencies section
- List of `[INF-xx]` inferences

## Gate
Proceed to step 03. Status remains `turtle_in_progress`.