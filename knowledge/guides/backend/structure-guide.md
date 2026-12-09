# Structure Guide — Backend

Canonical folder and package structure for Payment Hub backend demands. These
Java and Hexagonal Architecture conventions take precedence over generic
workspace structure or file-naming rules when they conflict.

## 1. Canonical package structure

Organize packages by Hexagonal Architecture layer, then by responsibility.
Keep the core (`domain` and `application`) independent of frameworks and
adapters.

```text
com.v1.paymenthub
├── PaymentHubApplication.java
├── config/
├── domain/
│   ├── model/
│   ├── policy/
│   ├── event/
│   └── exception/
├── application/
│   ├── port/
│   │   ├── in/
│   │   └── out/
│   └── service/
└── adapter/
    ├── in/
    │   ├── web/
    │   └── camel/
    └── out/
        ├── repository/
        ├── messaging/
        └── http/
```

Examples:

- `application/port/in/`: input port interfaces and their command/result types,
  such as `ReceivePaymentUseCase`, `ReceivePaymentCommand`, and
  `ReceivePaymentResult`.
- `application/port/out/`: interfaces the core needs from external systems,
  such as `PaymentRepository` and `PaymentEventPublisher`.
- `application/service/`: use-case implementations/orchestrators that
  implement input ports, such as `ReceivePaymentService`.
- `adapter/out/repository/`: implementations of repository output ports,
  including persistence-specific entities, mappers, and Spring Data interfaces
  when needed.

Create additional responsibility subpackages only when there are enough files
to justify them; retain the layer boundary and do not create duplicate paths
such as `adapter/out/persistence/repository/` for the same repository role.

## 2. Dependency direction and responsibilities

| Layer | May depend on | Framework imports | Business rules |
|---|---|---|---|
| `domain` | None | No | Yes: invariants, policies, domain events |
| `application/port` | `domain` types when required | No | Defines input/output contracts |
| `application/service` | `domain`, `application/port` | No | Yes: use-case orchestration |
| `adapter/in` | Input ports and boundary types | Yes | No; translate input and delegate |
| `adapter/out` | Output ports and domain types | Yes | No; implement external interactions |
| `config` | All layers and frameworks | Yes | No; wire implementations |

Dependency flow:

1. An input adapter invokes an input port.
2. The use case implements that input port and coordinates domain behavior.
3. The use case calls output ports defined by the application core.
4. Output adapters implement those ports; configuration wires implementations.

The core must never import an adapter or framework. Adapters depend inward;
the application must not depend on concrete adapter implementations.

## 3. Package conventions

- Packages are lowercase, have no underscores, and use singular responsibility
  names (`service`, `repository`, `port`).
- Root package: `com.v1.paymenthub`.
- Put the architectural layer before technology/responsibility:
  `adapter/out/repository`, never `jpa/adapter`.
- Java package names must match the directory path.
- Tests mirror the production package path under `src/test/java`.

## 4. Java file conventions

| Item | Convention | Example |
|---|---|---|
| Class | `PascalCase.java` | `Payment.java`, `ReceivePaymentService.java` |
| Interface | `PascalCase.java` | `PaymentRepository.java` |
| Record | `PascalCase.java` | `ReceivePaymentCommand.java` |
| Enum | `PascalCase.java` | `PaymentStatus.java` |
| Exception | `<Problem>Exception.java` | `InvalidMoneyException.java` |
| Unit test | `<Class>Test.java` | `PaymentTest.java` |
| Integration test | `<Class>IT.java` | `PaymentRepositoryIT.java` |

## 5. Database and migrations (Flyway)

| Item | Convention | Example |
|---|---|---|
| Migrations folder | `src/main/resources/db/migration` | |
| File name | `V<n>__<description_snake_case>.sql` | `V1__create_payments.sql` |
| Never edit | After applied, never modify | |
| Table | `snake_case`, plural | `payments` |
| Column | `snake_case` | `external_id`, `received_at` |
| PK | `pk_<table>` | `pk_payments` |
| UK | `uk_<table>_<columns>` | `uk_payments_provider_external_id` |
