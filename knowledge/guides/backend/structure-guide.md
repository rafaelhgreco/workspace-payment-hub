# Structure Guide — Backend

Canonical folder and package structure for Payment Hub backend demands. These
Java and **Modular Hexagonal Architecture** conventions take precedence over generic
workspace structure or file-naming rules when they conflict.

> **Mandatory Reference**: `docs/arquitetura/MODULAR_STRUCTURE.md` (module structure rules)
> **Mandatory Reference**: `docs/arquitetura/MODULE_COMMUNICATION.md` (inter-module communication)
> **Mandatory Reference**: `docs/padroes/MODULE_TEMPLATE.md` (module scaffolding template)

---

## 1. Canonical Modular Package Structure

Organize packages by **Module** (bounded context), then by Hexagonal Architecture layer.
Keep each module's core (`domain` and `application`) independent of frameworks and adapters.
**No cross-module imports allowed** (enforced by ArchUnit).

```text
src/main/java/com.v1.paymenthub/
├── modules/                          # ← Business modules (bounded contexts)
│   └── <modulo-kebab-case>/          # Ex: payments, payment-providers, merchants
│       ├── adapter/
│       │   ├── in/
│       │   │   ├── web/              # Spring MVC @RestController
│       │   │   ├── camel/            # Camel RouteBuilder (entrada)
│       │   │   └── cli/              # (opcional)
│       │   └── out/
│       │       ├── persistence/      # JPA Entities, Spring Data, Mappers, Adapters
│       │       ├── messaging/        # Camel publishers/consumers, Adapters
│       │       └── http/             # External HTTP clients, ACL Mappers, Adapters
│       ├── application/
│       │   ├── port/
│       │   │   ├── in/               # UseCase interfaces, Command, Result
│       │   │   └── out/              # Repository, EventPublisher, Notifier interfaces
│       │   ├── use-case/             # UseCase implementations (optional)
│       │   └── service/              # Application services (orchestration)
│       ├── domain/
│       │   ├── model/                # Entities, Value Objects, Enums
│       │   ├── policy/               # Business Policies (Strategy)
│       │   ├── event/                # Domain Events published by this module
│       │   └── exception/            # Domain Exceptions (extend DomainException)
│       └── config/
│           └── <ModuloPascal>Config.java  # @Configuration wiring do módulo
│
├── infra/                            # ← Cross-cutting infrastructure (NOT a module)
│   ├── health/                       # HealthController, indicators
│   ├── metrics/                      # Micrometer, Prometheus config
│   ├── security/                     # Spring Security config
│   └── config/                       # PaymentHubConfig (@Import <Modulo>Config)
│
├── sharedkernel/                     # ← Shared Kernel (MINIMAL, READ-ONLY)
│   ├── model/
│   │   ├── Money.java
│   │   └── PaymentId.java
│   ├── enum/
│   │   ├── Currency.java
│   │   ├── ProviderType.java
│   │   └── PaymentStatus.java
│   └── exception/
│       └── DomainException.java
│
└── PaymenthubApplication.java        # @SpringBootApplication
```

**Tests mirror this structure under `src/test/java/`**

---

## 2. Dependency Direction and Responsibilities (Modular)

### Within a Module

| Layer | May depend on | Framework imports | Business rules |
|---|---|---|---|
| `domain` | None | **No** | Yes: invariants, policies, domain events |
| `application/port` | `domain` types | **No** | Defines input/output contracts |
| `application/service` | `domain`, `application/port` | **No** | Yes: use-case orchestration |
| `adapter/in` | Input ports, boundary types | **Yes** (Spring MVC, Camel, MapStruct, Bean Validation) | No; translate input and delegate |
| `adapter/out` | Output ports, domain types | **Yes** (JPA, Camel, HTTP client, MapStruct, Lombok) | No; implement external interactions |
| `<Modulo>Config` | All layers of **same module** | **Yes** (Spring) | No; wire implementations |

**Dependency flow within module:**
1. Input adapter invokes input port (interface)
2. Use case implements input port, coordinates domain behavior
3. Use case calls output ports (interfaces)
4. Output adapters implement ports; `<Modulo>Config` wires implementations

### Between Modules (Strictly Prohibited → Use Communication Patterns)

| Source | Target | Allowed? | Correct Pattern |
|---|---|---|---|
| `modules.A.domain` | `modules.B.*` | ❌ **Build Failure** | Domain Events (async) or PortOut + ACL (sync) |
| `modules.A.application` | `modules.B.*` | ❌ **Build Failure** | PortOut (A) → ACL → PortIn (B) |
| `modules.A.adapter` | `modules.B.*` | ❌ **Build Failure** | ACL in A's `adapter.out.http` or `adapter.in.camel` |
| `modules.*.domain` | `sharedkernel` | ✅ **Read-only** | Only `Money`, `PaymentId`, enums |
| `infra.*` | `modules.*` | ✅ Only `infra.config` imports `<Modulo>Config` | Global wiring only |

---

## 3. Module Communication Patterns (Mandatory)

### Synchronous (PortOut + ACL in Caller)
```java
// Module A (payments) needs to notify Module B (merchants)
// A defines ITS OWN PortOut
public interface MerchantNotifier {
    void notify(NotifyMerchantCommand command);
}

// A's adapter implements PortOut, delegates to B's PortIn
@Component
class MerchantNotifierAdapter implements MerchantNotifier {
    private final NotifyMerchantUseCase merchantUseCase; // B's PortIn
    private final MerchantNotifierMapper mapper;         // ACL: A's model → B's Command
    
    public void notify(NotifyMerchantCommand cmd) {
        merchantUseCase.execute(cmd); // Direct call
    }
}
```

### Asynchronous (Domain Events)
- **Publisher**: Defines event in `domain/event/`, publishes via `EventPublisher` (PortOut)
- **Consumer**: Camel route in `adapter.in.camel/` → ACL Mapper → PortIn
- **Contract**: Event schema with `eventId`, `version`, `occurredAt` (immutable, versioned)

### Shared Kernel (Minimal)
Only: `Money`, `PaymentId`, `Currency`, `ProviderType`, `PaymentStatus`, `DomainException`.
**Never modify** from module code. **Never add** domain entities/policies.

---

## 4. Package Conventions (Modular)

- **Module name**: `kebab-case`, plural noun: `payments`, `payment-providers`, `merchants`
- **Package base**: `com.v1.paymenthub.modules.<modulo>`
- **Layers inside module**: `domain`, `application`, `adapter.in`, `adapter.out`, `config`
- **Adapter subpackages by technology**: `web`, `camel`, `cli` (in); `persistence`, `messaging`, `http` (out)
- **Root package for non-module code**: `com.v1.paymenthub.infra.*`, `com.v1.paymenthub.sharedkernel.*`
- **Packages lowercase, no underscores, singular responsibility**: `service`, `repository`, `policy`, `model`
- **Architectural layer before technology**: `adapter.out.persistence`, never `jpa.adapter`
- **Tests mirror production package** under `src/test/java`

---

## 5. Java File Conventions (Modular)

| Item | Convention | Example |
|---|---|---|
| Module Config | `<ModuloPascal>Config.java` | `PaymentsConfig.java` |
| ArchUnit Test | `<ModuloPascal>ArchitectureTest.java` | `PaymentsArchitectureTest.java` |
| Flyway Migration | `V<n>__<modulo>_<desc_snake>.sql` | `V2__payments_create_tables.sql` |
| Domain Event | `<Agregado><Particípio>Event.java` | `PaymentProcessedEvent.java` |
| ACL Mapper | `<Destino>Mapper.java` (in adapter) | `MerchantNotifierMapper.java` |
| PortOut HTTP | `<Destino>Notifier.java` (interface) | `MerchantNotifier.java` |
| Adapter HTTP | `<Destino>NotifierAdapter.java` | `MerchantNotifierAdapter.java` |

*All other conventions from original guide still apply (Class, Interface, Record, Enum, Exception, Test naming)*

---

## 6. Database and Migrations (Flyway) — Per Module

| Item | Convention | Example |
|---|---|---|
| Migrations folder | `src/main/resources/db/migration` (global) or module-specific via config | |
| File name | `V<n>__<modulo>_<description_snake_case>.sql` | `V2__payments_create_tables.sql` |
| Never edit | After applied, never modify | |
| Table | `snake_case`, plural, optionally prefixed by module | `payments`, `merchants_notification` |
| Column | `snake_case` | `external_id`, `received_at` |
| PK | `pk_<table>` | `pk_payments` |
| UK | `uk_<table>_<columns>` | `uk_payments_provider_external_id` |

> **Note**: Migrations are global (single Flyway) but named with module prefix for traceability.

---

## 7. ArchUnit Rules (Build Failure — Mandatory)

Every module **must** have `<Modulo>ArchitectureTest.java` enforcing:

```java
@AnalyzeClasses(packages = "com.v1.paymenthub.modules.<modulo>")
class <Modulo>ArchitectureTest {
    
    @ArchTest
    static final ArchRule domainPure = noClasses().that().resideInAPackage("..domain..")
        .should().dependOnClassesThat().resideInAnyPackage(
            "..application..", "..adapter..",
            "org.springframework..", "jakarta..", "org.apache.camel..",
            "org.mapstruct..", "lombok..");
    
    @ArchTest
    static final ArchRule applicationNoAdapters = noClasses().that().resideInAPackage("..application..")
        .should().dependOnClassesThat().resideInAPackage("..adapter..");
    
    @ArchTest
    static final ArchRule noCrossModuleDeps = noClasses().that().resideInAPackage("..modules.<modulo>..")
        .should().dependOnClassesThat().resideInAPackage("..modules..")
        .andShould().notBeInSameModule(); // Custom predicate
}
```

Global `HexagonalArchitectureTest.java` enforces:
- Zero `modules.A` → `modules.B` dependencies
- `sharedkernel` has zero dependencies on `modules.*` or `infra.*`
- `infra.*` only accesses `modules.*` via `infra.config`

---

## 8. File Naming (Modular Extension)

The general rule `<name>.<kind>.<ext>` applies with module-aware kinds:

| Kind Token | Use For | Example |
|---|---|---|
| `domain` | Entities, VOs, Enums, Policies, Events, Exceptions | `Payment.domain.java` |
| `port.in` | UseCase, Command, Result | `ReceivePaymentUseCase.port.in.java` |
| `port.out` | Repository, EventPublisher, Notifier interfaces | `PaymentRepository.port.out.java` |
| `service` | Application Service (UseCase impl) | `ReceivePaymentService.service.java` |
| `adapter.in.web` | Controllers | `PaymentWebhookController.adapter.in.web.java` |
| `adapter.in.camel` | Camel Routes | `ProviderAInboundRoute.adapter.in.camel.java` |
| `adapter.out.persistence` | JPA Entity, Mapper, Adapter | `PaymentEntity.adapter.out.persistence.java` |
| `adapter.out.messaging` | Camel Publisher Adapter, Route | `CamelPaymentEventPublisherAdapter.adapter.out.messaging.java` |
| `adapter.out.http` | Notifier PortOut, Adapter, ACL Mapper | `MerchantNotifier.adapter.out.http.java` |
| `config` | Module Config | `PaymentsConfig.config.java` |
| `migration` | Flyway SQL | `V2__payments_create_tables.migration.sql` |
| `arch` | ArchUnit Test | `PaymentsArchitectureTest.arch.java` |

> **Test files**: Mirror with `.test` before extension: `Payment.domain.test.java` in `__tests__/` next to source.