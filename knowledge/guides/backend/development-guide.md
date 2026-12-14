# Development Guide — Backend

Development guide for Payment Hub backend demands (Java / Spring Boot).
**Modular Hexagonal Architecture** — each module is an independent hexagon.

> **Mandatory References**:
> - `docs/arquitetura/MODULAR_STRUCTURE.md` — module structure, dependencies
> - `docs/arquitetura/MODULE_COMMUNICATION.md` — inter-module communication (ACL, events)
> - `docs/padroes/MODULE_TEMPLATE.md` — scaffolding template for new modules
> - `knowledge/guides/backend/structure-guide.md` — canonical package structure
> - `knowledge/guides/backend/code-patterns.md` — naming, layer rules

---

## 1. Architecture Adopted: Modular Hexagonal

The project is a **modular monolith** organized as independent bounded contexts (modules).
Each module is a complete hexagon with its own `domain`, `application`, `adapter`.

```
src/main/java/com.v1.paymenthub/
├── modules/
│   └── <modulo-kebab-case>/       # ← Independent bounded context (hexagon)
│       ├── domain/                # Pure Java: entities, VOs, policies, events
│       ├── application/           # Ports (in/out) + Services
│       ├── adapter/               # Framework-dependent: in (web/camel), out (jpa/camel/http)
│       └── config/                # <Modulo>Config wiring
│
├── infra/                         # Cross-cutting (health, metrics, security, global config)
│   └── config/PaymentHubConfig.java  # @Import all <Modulo>Config
│
├── sharedkernel/                  # MINIMAL read-only: Money, PaymentId, enums
│
└── PaymenthubApplication.java
```

### Central Rules (Build Failure if Violated)

1. **Core isolation**: `domain` + `application` = zero framework imports (Spring, Camel, JPA, MapStruct, Lombok)
2. **Dependency inversion**: Core defines ports (interfaces); adapters implement them
3. **Module isolation**: `modules.A.*` **never** imports `modules.B.*` — communication only via:
   - **Sync**: Caller's `PortOut` + ACL Mapper → Callee's `PortIn`
   - **Async**: Publisher's `DomainEvent` → Broker → Consumer's Route + ACL → Consumer's `PortIn`
4. **Shared Kernel**: Only `Money`, `PaymentId`, `Currency`, `ProviderType`, `PaymentStatus`, `DomainException` — **read-only**

---

## 2. Layers and Responsibilities (Per Module)

| Layer | Package (in module) | Responsibility | Can depend on | Allowed Technology |
|---|---|---|---|---|
| Domain | `domain/` | Entities, VOs, rules, policies, events, exceptions | **none** | Pure Java |
| Application | `application/` | Ports (in/out), Commands, Results, Services | `domain` | Pure Java |
| Input Adapter | `adapter.in/` | Translate HTTP/Camel/CLI → Command → call PortIn | `application`, `domain` | Spring MVC, Camel, MapStruct, Bean Validation |
| Output Adapter | `adapter.out/` | Implement PortOut (Repository, EventPublisher, Notifier) | `application`, `domain` | JPA, Camel, HTTP Client, MapStruct, Lombok |
| Module Config | `config/` | Wire beans (domain → app → adapters) | all of **same module** | Spring |

**Infra (cross-cutting, not a module)**: `infra/` — health, metrics, security, global config. Only `infra.config` imports module configs.

---

## 3. Canonical Subfolder Structure (Per Module)

Follow `knowledge/guides/backend/structure-guide.md`:

| Location | Responsibility | Example |
|---|---|---|
| `domain/model/` | Entities, Value Objects, Enums | `Payment.java`, `Money.java` |
| `domain/policy/` | Business Policies (Strategy) | `PaymentReviewPolicy.java` |
| `domain/event/` | Domain Events (published by this module) | `PaymentProcessedEvent.java` |
| `domain/exception/` | Domain Exceptions (extend `DomainException`) | `InvalidPaymentException.java` |
| `application/port/in/` | Input contracts: UseCase, Command, Result | `ReceivePaymentUseCase.java` |
| `application/port/out/` | Output contracts: Repository, EventPublisher, Notifier | `PaymentRepository.java` |
| `application/service/` | UseCase implementations / orchestration | `ReceivePaymentService.java` |
| `adapter.in.web/` | Spring MVC Controllers | `PaymentWebhookController.java` |
| `adapter.in.camel/` | Camel Routes (input) | `ProviderAInboundRoute.java` |
| `adapter.out.persistence/` | JPA Entity, SpringData, Mapper, Adapter | `JpaPaymentRepositoryAdapter.java` |
| `adapter.out.messaging/` | Camel Publisher/Consumer, Adapter | `CamelPaymentEventPublisherAdapter.java` |
| `adapter.out.http/` | Notifier PortOut, Adapter, ACL Mapper | `MerchantNotifierAdapter.java` |
| `config/` | Module wiring | `PaymentsConfig.java` |

**Tests mirror this under `src/test/java/`** — see `docs/padroes/TESTES.md`

---

## 4. Payment Input Flow (Module: `payments`)

Each provider enters through different channel but reaches core through **same port** (`ReceivePaymentUseCase`):

1. **Provider A (HTTP webhook)**: `PaymentWebhookController` receives `POST /webhooks/payments/{provider}`, validates payload/signature, maps to `ReceivePaymentCommand`, calls use case.
2. **Provider B (CSV via SFTP)**: Camel route (`ProviderBInboundRoute`) polls SFTP, unmarshals CSV, splits lines, maps to command, calls use case.
3. **Provider C (message in queue)**: Camel route (`ProviderCInboundRoute`) consumes RabbitMQ, unmarshals JSON, maps to command, calls use case.

**All adapters delegate to `ReceivePaymentUseCase`** — no business logic in adapters.

---

## 5. Processing Inside Use Case (`ReceivePaymentService`)

```java
public ReceivePaymentResult execute(ReceivePaymentCommand command) {
    // 1. Idempotency check
    Optional<Payment> existing = repository.findByProviderAndExternalId(command.provider(), command.externalId());
    if (existing.isPresent()) {
        return new ReceivePaymentResult(existing.get().getId(), existing.get().getStatus(), true);
    }

    // 2. Create domain objects
    Money money = Money.of(command.amount(), command.currency());
    Instant now = clock.instant();
    Payment payment = Payment.receive(command.provider(), command.externalId(), money, now);

    // 3. Apply business policy
    if (reviewPolicy.requiresReview(money)) {
        payment.sendToReview(now);    // UNDER_REVIEW
    } else {
        payment.confirm(now);         // CONFIRMED
    }

    // 4. Persist and publish event
    repository.save(payment);
    publisher.publish(PaymentProcessedEvent.from(payment));

    return new ReceivePaymentResult(payment.getId(), payment.getStatus(), false);
}
```

---

## 6. Payment Lifecycle (State Machine)

```
[*] --> RECEIVED: Payment.receive()
RECEIVED --> CONFIRMED: confirm()
RECEIVED --> UNDER_REVIEW: sendToReview()
RECEIVED --> FAILED: fail()
UNDER_REVIEW --> CONFIRMED: confirm()
UNDER_REVIEW --> FAILED: fail()
CONFIRMED --> [*]
FAILED --> [*]
```

- `CONFIRMED` and `FAILED` are final states
- Invalid transition throws `IllegalPaymentTransitionException`

---

## 7. Review Rule (Conservative)

- Value **strictly greater** than configured limit → `UNDER_REVIEW`
- Value **equal** to limit → `CONFIRMED`
- Currency **different** from limit's currency → `UNDER_REVIEW`
- Limit configured via `PaymentReviewPolicy(Money limit)` in `<Modulo>Config`

---

## 8. Inter-Module Communication

### Synchronous (Caller defines PortOut + ACL)

```java
// Module A (payments) needs to notify Module B (merchants)
// A defines ITS OWN PortOut interface
public interface MerchantNotifier {
    void notify(NotifyMerchantCommand command);
}

// A's adapter implements PortOut, delegates to B's PortIn
@Component
class MerchantNotifierAdapter implements MerchantNotifier {
    private final NotifyMerchantUseCase merchantUseCase; // B's PortIn
    private final MerchantNotifierMapper mapper;         // ACL: A's model → B's Command
    
    public void notify(NotifyMerchantCommand cmd) {
        merchantUseCase.execute(cmd);
    }
}
```

### Asynchronous (Domain Events)

| Publisher (Module A) | Consumer (Module B) |
|---|---|
| Defines event in `domain/event/` | Camel route in `adapter.in.camel/` |
| Publishes via `EventPublisher` (PortOut) | Unmarshals → ACL Mapper → calls PortIn |
| Event: `eventId`, `version`, `occurredAt` + payload | Route: `routeId`, retry, DLQ |

**Event Contract**: Immutable, versioned, includes metadata for tracing.

### Shared Kernel (Read-Only)

Only: `Money`, `PaymentId`, `Currency`, `ProviderType`, `PaymentStatus`, `DomainException`.
**Never modify** from module code. **Never add** domain entities/policies.

---

## 9. Error Handling

| Type | Example | Retry | Destination |
|---|---|---|---|
| Business rule | `DomainException` subclasses | No | DLQ / no reprocessing |
| Infrastructure | Database, broker, network | Yes (exponential backoff) | Retry, then DLQ |

**Adapters handle infra errors** (retry, circuit breaker, DLQ). Core only throws `DomainException`.

---

## 10. Idempotency

- **Application level**: `findByProviderAndExternalId` before create
- **Database level**: `UNIQUE (provider, external_id)` constraint
- **Duplicate detected** → returns existing payment with `duplicate = true`

---

## 11. Database and Flyway

| Item | Convention | Example |
|---|---|---|
| Tables | `snake_case`, plural, module-prefixed | `payments`, `merchants_notification` |
| Columns | `snake_case` | `external_id`, `received_at` |
| Primary key | `pk_<table>` | `pk_payments` |
| Uniqueness | `uk_<table>_<columns>` | `uk_payments_provider_external_id` |
| Migration file | `V<n>__<modulo>_<desc_snake>.sql` | `V2__payments_create_tables.sql` |
| Never edit | After applied, never modify | — |
| Types | `UUID` for ids, `NUMERIC` for values, `TIMESTAMPTZ` for dates | — |

---

## 12. Messaging (Camel + RabbitMQ)

| Element | Convention | Example |
|---|---|---|
| `routeId` | `kebab-case`, `<subject>-<direction>` | `provider-a-inbound`, `payment-event-publish` |
| Internal endpoint | `direct:<kebab-case>` | `direct:process-payment` |
| Queue and exchange | lowercase, dot separator | `payments.incoming`, `payments.dlq` |
| Routing key | `<subject>.<event>` | `payment.processed` |
| Route responsibility | Transport, format, retry, routing. **Never business rules** | — |
| Boundary | Route ends calling input port with a `Command` | — |

---

## 13. REST API

| Element | Convention |
|---|---|
| Path | Nouns in `kebab-case`, plural when collection: `/webhooks/payments/{provider}` |
| JSON | Fields in `camelCase` |
| Errors | `ProblemDetail` (RFC 9457) |
| Documentation | OpenAPI via springdoc |

### Exception to HTTP Mapping

| Situation | Status |
|---|---|
| Malformed/invalid payload (Bean Validation) | 400 |
| `InvalidMoneyException`, `InvalidPaymentException` | 422 |
| `IllegalPaymentTransitionException` | 409 |
| Duplicate event | 200 (`duplicate: true`) |
| Unexpected error | 500 |

---

## 14. Local Environment

- `docker-compose.yml` starts Postgres and RabbitMQ by default
- Profiles: `dev`, `test`, `cache` (Redis), `quality` (SonarQube)
- Properties in `application.yml`, `kebab-case`
- Secrets outside Git: `.env` ignored, `.env.example` versioned
- **Run tests**: `mvn verify` (unit + integration + ArchUnit)

---

## 15. Creating a New Module (Termite Task 0)

Follow `docs/padroes/MODULE_TEMPLATE.md`:

1. Create `src/main/java/com.v1.paymenthub.modules.<modulo>/` with full tree
2. Implement `<Modulo>Config.java` with wiring
3. Domain: Entity, VO, Enum, Policy, Event, Exception
4. Application: PortIn (UseCase, Command, Result), PortOut (Repository, EventPublisher, Notifier)
5. Application Service implementing UseCase
6. Adapters: In (web/camel), Out (persistence, messaging, http + ACL)
7. `<Modulo>ArchitectureTest.java` with ArchUnit rules
8. Flyway migration `V<next>__<modulo>_<desc>.sql`
9. Register `<Modulo>Config` in `infra.config.PaymentHubConfig` via `@Import`
10. Run `mvn verify` — **must pass with 0 ArchUnit violations**