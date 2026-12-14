# Code Patterns — Backend

Code patterns specific to Java / Spring Boot backend of Payment Hub. General rules are in `knowledge/guides/commons/code-patterns.md`.
**Modular Hexagonal Architecture rules** (see `docs/arquitetura/MODULAR_STRUCTURE.md`, `docs/arquitetura/MODULE_COMMUNICATION.md`, `docs/padroes/MODULE_TEMPLATE.md`) take precedence.

---

## 1. Stack (per `docs/arquitetura/STACK.md` in the repository)

| Layer | Technology | Version | Observation |
|---|---|---|---|
| Language | Java | 21 (LTS) | `java.version` in `pom.xml` |
| Build | Maven | 3.9+ | |
| Framework | Spring Boot | 4.1.1 | Parent `spring-boot-starter-parent` |
| Web | Spring Web MVC | managed by Boot | `spring-boot-starter-webmvc` |
| Persistence | Spring Data JPA / Hibernate | managed by Boot | |
| Migrations | Flyway | managed by Boot | `spring-boot-starter-flyway` |
| Integration | Apache Camel (Spring Boot) | 4.22.0 | Versions controlled by `camel-spring-boot-bom` |
| Object conversion | MapStruct | 1.6.3 | With `lombok-mapstruct-binding` 0.2.0. Spring component model globally configured |
| Boilerplate | Lombok | managed by Boot | **Adapters only** (see code patterns by layer) |
| API documentation | springdoc-openapi | 3.1.0 | `springdoc-openapi-starter-webmvc-ui` |
| Validation | Bean Validation | managed by Boot | Border validation (payloads) |
| Database | PostgreSQL | 17 | Docker |
| Messaging | RabbitMQ | 4 (with management) | Docker |
| Cache | Redis | 7 | Docker, profile `cache`. Not used yet |
| Quality | SonarQube Community Build | `sonarqube:community` | Docker, profile `quality`, with its own DB |
| Tests | JUnit 5, AssertJ, Testcontainers | managed by Boot | In-memory fakes in core, Testcontainers in adapters |

---

## 2. Java Code Conventions (Modular)

### Naming by Element (per `docs/padroes/CODIGO.md`)

| Element | Convention | Example |
|---|---|---|
| **Module Config** | `<ModuloPascal>Config` | `PaymentsConfig` |
| **Input Port** | `<Verb><Noun>UseCase` | `ReceivePaymentUseCase` |
| **Command** | `<Verb><Noun>Command` (record) | `ReceivePaymentCommand` |
| **Result** | `<Verb><Noun>Result` (record) | `ReceivePaymentResult` |
| **Output Port (persistence)** | `<Aggregate>Repository` | `PaymentRepository` |
| **Output Port (messaging)** | `<Aggregate>EventPublisher` | `PaymentEventPublisher` |
| **Output Port (HTTP external)** | `<Destination>Notifier` or `<Destination>Client` | `MerchantNotifier` |
| **Application Service** | `<UseCase>Service` | `ReceivePaymentService` |
| **Domain Entity** | Noun | `Payment` |
| **Value Object** | Noun, `record` | `Money`, `PaymentId` |
| **Domain Enum** | Noun | `PaymentStatus` |
| **Policy** | `<Noun><Rule>Policy` | `PaymentReviewPolicy` |
| **Domain Event** | `<Noun><PastParticiple>Event` | `PaymentProcessedEvent` |
| **Domain Exception** | `<Problem>Exception` inherits `DomainException` | `InvalidMoneyException` |
| **Controller** | `<Resource>Controller` | `PaymentWebhookController` |
| **HTTP DTO** | `<Name>Request`, `<Name>Response` (records) | `ProviderAWebhookRequest` |
| **Provider Payload** | `Provider<X>Payload` | `ProviderAPayload` |
| **Provider → Command Mapper** | `Provider<X>CommandMapper` | `ProviderACommandMapper` |
| **Camel Route** | `<Subject><Direction>Route` | `ProviderAInboundRoute`, `PaymentEventPublishRoute` |
| **JPA Entity** | `<Aggregate>Entity` | `PaymentEntity` |
| **Spring Data Repository** | `SpringData<Aggregate>Repository` | `SpringDataPaymentRepository` |
| **Output Adapter** | `<Technology><Port>Adapter` | `JpaPaymentRepositoryAdapter`, `CamelPaymentEventPublisherAdapter` |
| **Persistence Mapper** | `<Aggregate>PersistenceMapper` | `PaymentPersistenceMapper` |
| **ACL Mapper (HTTP out)** | `<Destination>Mapper` | `MerchantNotifierMapper` |
| **ArchUnit Test** | `<ModuloPascal>ArchitectureTest` | `PaymentsArchitectureTest` |
| **Flyway Migration** | `V<n>__<modulo>_<desc_snake>.sql` | `V2__payments_create_tables.sql` |

### Methods

| Element | Convention | Example |
|---|---|---|
| Method | `camelCase`, starts with verb | `execute()`, `sendToReview()`, `findByProviderAndExternalId()` |
| Static factory | `of` (validates and creates), `from` (converts), `receive`/`restore` (lifecycle), `newId` | `Money.of()`, `Payment.receive()` |
| State change | Intent verb, never `setX` | `payment.confirm(now)` |
| Boolean | Prefix `is`, `has`, `can`, `requires` | `isPositive()`, `canTransitionTo()`, `requiresReview()` |
| Getter in regular class | `getX` (needed by MapStruct) | `getStatus()` |
| Accessor in `record` | Field name | `money.amount()` |

---

## 3. Code Rules by Layer (Modular)

### Domain and Application (ALL Modules)

- **No Spring, Jakarta, Camel, MapStruct, Lombok imports** — enforced by ArchUnit
- Private constructor, static factories that validate (`of`, `from`, `receive`, `restore`, `newId`)
- Immutable `record` value objects; entities with `final` fields, no public setters
- State changes only via intent methods (`confirm()`, `sendToReview()`, `fail()`)
- Money: `BigDecimal` + `Currency`. Never `double`/`float`. Compare with `compareTo`
- `Clock` injected. No bare `Instant.now()`
- Constructor injection, `final` fields. No field injection
- Business exceptions inherit `DomainException`
- Ports return `Optional` when result may not exist. Never `null`

### Adapters (ALL Modules)

- **Lombok allowed**: `@RequiredArgsConstructor`, `@Slf4j`, `@Getter`. Avoid `@Data` on JPA entities
- **MapStruct for conversions**. One mapper per boundary (provider→command, entity↔domain, event↔command)
- Controllers and routes: **no business rules**. Only translate and delegate to input port
- Camel `Exchange` never leaves the route class
- Every Camel route has `routeId` and explicit error handling (retry, DLQ)

### Anti-Corruption Layer (ACL) — **Mandatory for Cross-Module Calls**

| Boundary | Location | Responsibility |
|---|---|---|
| **Sync out (caller → callee)** | Caller's `adapter.out.http/<Destino>Mapper.java` | Translates caller's domain model → callee's Command/DTO |
| **Async in (event consumer)** | Consumer's `adapter.in.camel/<Event>Mapper.java` | Translates DomainEvent → consumer's Command |
| **Shared Kernel types** | `sharedkernel/model/`, `sharedkernel/enum/` | `Money`, `PaymentId`, `Currency`, `ProviderType`, `PaymentStatus` — **read-only** |

**ACL Rules:**
- Dedicated mapper class per boundary (never inline in adapter)
- Mapper uses `sharedkernel` types or primitive wrappers
- **Never** leaks domain entities/VOs/policies across module boundary
- **Never** imports another module's domain types

### Module Configuration

- Each module has **exactly one** `<Modulo>Config.java` with `@Configuration`
- Wires **only** internal beans: domain → application → adapters
- **No** imports of other modules' beans
- Global `infra.config.PaymentHubConfig` uses `@Import` to compose modules

### Infra Cross-Cutting (`infra/`)

- Health, Metrics, Security, Global Config — **not modules**
- No `domain/`, `application/`, `adapter/` structure
- Can use Spring, Micrometer, Security freely
- Only `infra.config` imports `<Modulo>Config`

---

## 4. Modular Package Structure (Canonical)

```text
src/main/java/com.v1.paymenthub/
├── modules/
│   └── <modulo-kebab-case>/
│       ├── adapter/
│       │   ├── in/
│       │   │   ├── web/          # Controllers
│       │   │   ├── camel/        # Routes (entrada)
│       │   │   └── cli/          # (opcional)
│       │   └── out/
│       │       ├── persistence/   # Entity, SpringData, Mapper, Adapter
│       │       ├── messaging/     # Camel Publisher/Consumer, Adapter
│       │       └── http/          # Notifier PortOut, Adapter, ACL Mapper
│       ├── application/
│       │   ├── port/
│       │   │   ├── in/           # UseCase, Command, Result
│       │   │   └── out/          # Repository, EventPublisher, Notifier
│       │   ├── use-case/         # (opcional) UseCase impls
│       │   └── service/          # Application Services
│       ├── domain/
│       │   ├── model/            # Entity, VO, Enum
│       │   ├── policy/           # Policy
│       │   ├── event/            # Domain Events
│       │   └── exception/        # DomainException subclasses
│       └── config/
│           └── <ModuloPascal>Config.java
│
├── infra/
│   ├── health/
│   ├── metrics/
│   ├── security/
│   └── config/
│       └── PaymentHubConfig.java   # @Import PaymentsConfig, MerchantsConfig...
│
├── sharedkernel/
│   ├── model/          # Money, PaymentId
│   ├── enum/           # Currency, ProviderType, PaymentStatus
│   └── exception/      # DomainException
│
└── PaymenthubApplication.java
```

**Tests mirror this under `src/test/java/`**

---

## 5. Dependency Rules (ArchUnit Enforced)

### Within Module
```
domain → (nothing)
application → domain
adapter.in → application, domain
adapter.out → application, domain
<Modulo>Config → all layer of same module
```

### Cross-Module (PROHIBITED — Build Failure)
- `modules.A.*` → `modules.B.*` (any layer)
- `modules.*.domain/application` → frameworks
- `sharedkernel` → `modules.*` or `infra.*`

### Allowed Cross-Cutting
- `modules.*.domain` → `sharedkernel` (read-only)
- `infra.config` → `modules.*.config` (via `@Import`)