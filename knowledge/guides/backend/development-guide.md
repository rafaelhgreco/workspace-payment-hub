# Development Guide — Backend

Development guide for Payment Hub backend demands (Java / Spring Boot).

## 1. Architecture adopted

The project uses **Hexagonal Architecture (Ports & Adapters)**:

- **Inside (core):** business rules in pure Java, no Spring, no JPA, no Camel. Lives in `domain` and `application`.
- **Outside (adapters):** everything that talks to the real world (HTTP, queues, files, database). Lives in `adapter`.
- **Ports:** interfaces the core defines to talk to the outside.
  - Input ports (`port.in`): what the world can ask of the system.
  - Output ports (`port.out`): what the system needs from the world.

### Central rule

Inversion of dependency: the core defines interfaces and adapters implement them. Nothing in the core imports an adapter or a framework.

## 2. Layers and responsibilities

| Layer | Package | Responsibility | Can depend on | Allowed technology |
|---|---|---|---|---|
| Domain | `domain` | Entities, value objects, rules, policy, events, business exceptions | none | Pure Java |
| Application | `application` | Ports, commands, results, orchestrating services | `domain` | Pure Java |
| Input adapter | `adapter.in` | Translate HTTP/files/messages into `Command` and call input port | `application`, `domain` | Spring MVC, Camel, MapStruct, Bean Validation |
| Output adapter | `adapter.out` | Implement output ports | `application`, `domain` | JPA, Camel, HTTP client, MapStruct, Lombok |
| Configuration | `config` | Wire beans (connect core to adapters) | all | Spring |

## 2a. Estrutura de subpastas por responsabilidade (todos os pacotes)

Cada pacote de camada (`domain`, `application`, `adapter.in`, `adapter.out`, `config`) deve organizar seus arquivos em **subpastas nomeadas por responsabilidade**. Essa convenção se aplica a **todo o projeto** (código de produção e testes), e não apenas aos adaptadores.

| Pacote da camada | Subpastas típicas | Exemplo de arquivo |
|------------------|-------------------|-------------------|
| `domain` | `model/`, `exception/`, `event/`, `policy/` | `domain/model/Money.java` |
| `application` | `port/in/`, `port/out/`, `command/`, `result/`, `usecase/`, `service/` | `application/command/ReceivePaymentCommand.java`, `application/usecase/ReceivePaymentUseCase.java` |
| `adapter.in` | `controller/` | `adapter/in/controller/HealthController.java` |
| `adapter.out` | `repository/`, `event/` | `adapter/out/repository/InMemoryPaymentRepository.java` |
| `config` | (raiz, ou subpastas se necessário) | `config/AppConfig.java` |

**Regras gerais:**

1. **Subpasta por responsabilidade:** agrupe arquivos que desempenham o mesmo papel sob uma subpasta com nome descritivo (ex: `controller`, `repository`, `model`, `exception`).
2. **Pacote Java reflete o caminho da pasta:** o `package` deve corresponder ao caminho de pastas, ex: `com.v1.paymenthub.domain.model`.
3. **Aplica a testes também:** os testes em `src/test` espelham a mesma estrutura de subpastas do código de produção.
4. **Classes soltas na raiz:** classes que não se encaixam em nenhuma subpasta específica ficam na raiz do pacote da camada (ex: `PaymenthubApplication.java` na raiz de `com.v1.paymenthub`).
5. **Genérico e extensível:** sempre que surgir um novo tipo de responsabilidade, crie uma nova subpasta nomeada por essa responsabilidade, em vez de adicionar arquivos soltos na raiz.


## 3. Payment input flow

Each payment enters through a different channel but reaches the core through the same port (`ReceivePaymentUseCase`):

1. **Provider A (HTTP webhook):** `WebhookController` receives `POST /webhooks/{provider}`, validates payload and signature, maps to `ReceivePaymentCommand`, calls the use case.
2. **Provider B (CSV via SFTP):** Camel route polls SFTP, unmarshals CSV, splits line by line, maps to command, calls the use case.
3. **Provider C (message in queue):** Camel route consumes RabbitMQ, unmarshals JSON, maps to command, calls the use case.

## 4. Processing inside the use case

`ReceivePaymentService.execute(command)`:

1. Checks if a payment already exists with `provider` + `externalId`.
2. If exists: returns `Result` with `duplicate = true`.
3. If not: creates `Money.of(amount, currency)`, `Payment.receive(...)`, applies `PaymentReviewPolicy`.
4. If review required: `payment.sendToReview()` → status `UNDER_REVIEW`.
5. If not: `payment.confirm()` → status `CONFIRMED`.
6. Saves to repository and publishes `PaymentProcessedEvent`.
7. Returns `Result` with `paymentId`, `status` and `duplicate = false`.

## 5. Payment lifecycle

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

- `CONFIRMED` and `FAILED` are final states.
- Invalid transition throws `IllegalPaymentTransitionException`.

## 6. Review rule (conservative)

- Value **strictly greater** than configured limit → `UNDER_REVIEW`.
- Value equal to limit → `CONFIRMED`.
- Currency different from limit's currency → `UNDER_REVIEW`.

## 7. Error handling

| Type | Example | Retry | Destination |
|---|---|---|---|
| Business rule | `DomainException` and subclasses | No | DLQ / no reprocessing |
| Infrastructure | Database, broker, network | Yes (exponential backoff) | Retry, then DLQ |

## 8. Idempotency

- Consult before create: `findByProviderAndExternalId`.
- Database guarantee: `UNIQUE (provider, external_id)`.
- Duplicate detected → returns existing payment with `duplicate = true`.

## 9. Database and Flyway

- Tables: `snake_case`, plural (e.g. `payments`).
- Columns: `snake_case` (e.g. `external_id`, `received_at`).
- Primary key: `pk_<table>`.
- Uniqueness: `uk_<table>_<columns>` (e.g. `uk_payments_provider_external_id`).
- Migration: `V<n>__<description_in_snake_case>.sql`, never edited after applied.
- Types: `UUID` for ids, `NUMERIC` for values, `TIMESTAMPTZ` for dates.

## 10. Messaging (Camel + RabbitMQ)

| Element | Convention | Example |
|---|---|---|
| `routeId` | `kebab-case`, `<subject>-<direction>` | `provider-a-inbound` |
| Internal endpoint | `direct:<kebab-case>` | `direct:process-payment` |
| Queue and exchange | lowercase, dot separator | `payments.incoming`, `payments.dlq` |
| Routing key | `<subject>.<event>` | `payment.processed` |
| Route responsibility | Transport, format, retry, routing. Never business rules | |
| Boundary | Route ends calling input port with a `Command` | |

## 11. REST API

| Element | Convention |
|---|---|
| Path | Nouns in `kebab-case`, plural when collection: `/webhooks/{provider}` |
| JSON | Fields in `camelCase` |
| Errors | `ProblemDetail` (RFC 9457) |
| Documentation | OpenAPI via springdoc |

### Exception to HTTP mapping (planned PH-3)

| Situation | Status |
|---|---|
| Malformed or invalid payload (Bean Validation) | 400 |
| `InvalidMoneyException`, `InvalidPaymentException` | 422 |
| `IllegalPaymentTransitionException` | 409 |
| Duplicate event | 200 (`duplicate: true`) |
| Unexpected error | 500 |

## 12. Local environment

- `docker-compose.yml` starts Postgres and RabbitMQ by default.
- Profiles: `dev`, `test`, `cache` (Redis), `quality` (SonarQube).
- Properties in `application.yml`, `kebab-case`.
- Secrets outside Git: `.env` ignored, `.env.example` versioned.
