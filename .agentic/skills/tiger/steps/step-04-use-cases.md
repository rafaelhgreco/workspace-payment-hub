# Step 04 — Use Cases (Tiger)

## Purpose
Write use cases (UC-xx) in simplified Cockburn format.

## Inputs
- Stories from step 03 (with `Module` field)
- `knowledge/templates/template-use-cases.md`
- `docs/arquitetura/MODULE_COMMUNICATION.md` (port contracts, ACL, domain events)

## Steps
1. One block per use case, IDs sequential: UC-01, UC-02, ...
2. **MANDATORY FIELDS** (in addition to standard Cockburn):
   - `Module: <module-name>` — module that owns this use case
   - `PortIn: <UseCaseInterface>` — exact interface name (e.g., `ReceivePaymentUseCase`)
   - `Command: <CommandRecord>` — input record (e.g., `ReceivePaymentCommand`)
   - `Result: <ResultRecord>` — output record (e.g., `ReceivePaymentResult`)
   - `PortsOut: [<PortOutInterface>, ...]` — list of output ports used (e.g., `PaymentRepository`, `PaymentEventPublisher`, `MerchantNotifier`)
   - `DomainEventsPublished: [<Event>, ...]` — domain events emitted (e.g., `PaymentProcessedEvent`)
   - `ACLsRequired: [<Mapper>, ...]` — if calling another module synchronously, list the ACL mapper (e.g., `MerchantNotifierMapper`)
3. Standard fields: Actor, Preconditions, Postconditions, Main flow (numbered steps), Alternative flows (reference main flow step, e.g. "3a"), Exceptions (failure paths), Related (BR-xx, ST-xx).
4. **VALIDATION**: Use case must only reference domain concepts (entities, VOs, policies) from its own `Module`. Cross-module interaction must go through `PortsOut` + `ACLsRequired` (sync) or `DomainEventsPublished` (async).
5. Field labels in English; text in `output_language`.

## Outputs
- Use cases section content for `01-functional-stories.md` with all mandatory fields

## Gate
Proceed to step 05. Status remains `tiger_in_progress`.