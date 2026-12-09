# Development Guide — Commons

Reusable development practices for any demand type.

## 1. Hexagonal Architecture (Ports & Adapters)

The system is divided into **inside** (core) and **outside** (adapters):

- **Core (domain and application):** pure business rules, no framework. Defines ports (interfaces) that adapters implement.
- **Input adapters:** translate external requests (HTTP, queue, file) into commands for the core.
- **Output adapters:** implement output ports (database, messaging, external HTTP).
- **Configuration:** wires beans and connects core to adapters.

### Dependency rule

Everything points toward the domain. Domain imports nothing. Application imports domain. Adapters import application and domain. Configuration imports everything.

| Who imports | `domain` | `application` | `adapter.in` | `adapter.out` | Frameworks |
|---|---|---|---|---|---|
| `domain` | — | no | no | no | no |
| `application` | yes | — | no | no | no |
| `adapter.in` | yes | yes | — | no | yes |
| `adapter.out` | yes | yes | no | — | yes |
| `config` | yes | yes | yes | yes | yes |

Adapters never depend on each other. If an input adapter needs something from persistence, it goes through the core.

### Core principles

1. **The core knows no framework.** No framework imports (Spring, JPA, Camel, etc.) in domain or application.
2. **State changes only through intent methods.** No public setters. Use `confirm()`, `sendToReview()`, `fail()`.
3. **Private constructor and static factories that validate.** Nobody creates invalid objects.
4. **Value objects are immutable** (`record` or equivalent). Fields `final` whenever possible.
5. **Time is injected** (`Clock` or equivalent). No bare `now()`.
6. **Ports return `Optional`** when the result may not exist. Never `null`.

## 2. Responsibility separation by layer

| Layer | Responsibility | Can contain business rules? |
|---|---|---|
| Domain | Entities, value objects, rules, policy, events, business exceptions | Yes (this is their place) |
| Application | Ports, commands, results, services that orchestrate flow | Yes (orchestration) |
| Input adapter | Translate transport → command, call input port | No (transport and format only) |
| Output adapter | Implement output port (JPA, broker, HTTP) | No |
| Configuration | Wire core to adapters | No |

## 3. Idempotency

- Consult before create (check if already exists by business identifier).
- Uniqueness guarantee in the database (e.g. `UNIQUE (provider, external_id)`).
- Duplicate event returns existing payment with `duplicate = true`.

## 4. Error handling by type

| Type | Example | Retry? | Destination |
|---|---|---|---|
| Business rule | `InvalidPaymentException`, `IllegalPaymentTransitionException` | No | No reprocessing |
| Infrastructure | Database, broker, network failure | Yes (exponential backoff) | DLQ after exhausting attempts |

## 5. Quality and tooling (planned)

- ArchUnit (or equivalent) to enforce the dependency rule via tests.
- Automatic formatting (Spotless/Checkstyle/prettier).
- Minimum coverage: happy path, boundaries, duplicates, invalid input.
