# Code Patterns — Backend

Code patterns specific to Java / Spring Boot backend of Payment Hub. General rules are in `knowledge/guides/commons/code-patterns.md`.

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
| Boilerplate | Lombok | managed by Boot | Adapters only (see code patterns by layer) |
| API documentation | springdoc-openapi | 3.1.0 | `springdoc-openapi-starter-webmvc-ui` |
| Validation | Bean Validation | managed by Boot | Border validation (payloads) |
| Database | PostgreSQL | 17 | Docker |
| Messaging | RabbitMQ | 4 (with management) | Docker |
| Cache | Redis | 7 | Docker, profile `cache`. Not used yet |
| Quality | SonarQube Community Build | `sonarqube:community` | Docker, profile `quality`, with its own DB |
| Tests | JUnit 5, AssertJ, Testcontainers | managed by Boot | In-memory fakes in core, Testcontainers in adapters |

## 2. Java code conventions

| Element | Convention | Example |
|---|---|---|
| Input port | `<Verb><Noun>UseCase` | `ReceivePaymentUseCase` |
| Command | `<Verb><Noun>Command` (record) | `ReceivePaymentCommand` |
| Result | `<Verb><Noun>Result` (record) | `ReceivePaymentResult` |
| Output port (persistence) | `<Aggregate>Repository` | `PaymentRepository` |
| Output port (messaging) | `<Aggregate>EventPublisher` | `PaymentEventPublisher` |
| Output port (HTTP external) | `<Destination>Notifier` or `<Destination>Client` | `MerchantNotifier` |
| Application service | `<UseCase>Service` | `ReceivePaymentService` |
| Domain entity | Noun | `Payment` |
| Value object | Noun, `record` | `Money`, `PaymentId` |
| Domain enum | Noun | `PaymentStatus` |
| Policy | `<Noun><Rule>Policy` | `PaymentReviewPolicy` |
| Event | `<Noun><PastParticiple>Event` | `PaymentProcessedEvent` |
| Domain exception | `<Problem>Exception` inherits `DomainException` | `InvalidMoneyException` |
| Controller | `<Resource>Controller` | `WebhookController` |
| HTTP DTO | `<Name>Request`, `<Name>Response` (records) | `ProviderAWebhookRequest` |
| Provider payload | `Provider<X>Payload` | `ProviderAPayload` |
| Provider → command mapper | `Provider<X>CommandMapper` | `ProviderACommandMapper` |
| Camel route | `<Subject><Direction>Route` | `ProviderAInboundRoute`, `PaymentEventPublishRoute` |
| JPA entity | `<Aggregate>Entity` | `PaymentEntity` |
| Spring Data repository | `SpringData<Aggregate>Repository` | `SpringDataPaymentRepository` |
| Output adapter | `<Technology><Port>Adapter` | `JpaPaymentRepositoryAdapter`, `CamelPaymentEventPublisherAdapter` |
| Persistence mapper | `<Aggregate>PersistenceMapper` | `PaymentPersistenceMapper` |
| Configuration | `<Subject>Config` | `PaymentConfig` |

### Methods

| Element | Convention | Example |
|---|---|---|
| Method | `camelCase`, starts with verb | `execute()`, `sendToReview()`, `findByProviderAndExternalId()` |
| Static factory | `of` (validates and creates), `from` (converts), `receive`/`restore` (lifecycle), `newId` | `Money.of()`, `Payment.receive()` |
| State change | Intent verb, never `setX` | `payment.confirm(now)` |
| Boolean | Prefix `is`, `has`, `can`, `requires` | `isPositive()`, `canTransitionTo()`, `requiresReview()` |
| Getter in regular class | `getX` (needed by MapStruct) | `getStatus()` |
| Accessor in `record` | Field name | `money.amount()` |

## 3. Code rules by layer

### Domain and application

- No Spring, Jakarta, or Camel imports.
- Private constructor, static factories that validate.
- Immutable `record` value objects.
- Money: `BigDecimal` + `Currency`. Never `double` or `float`. Compare with `compareTo`.
- `Clock` injected. No bare `Instant.now()`.
- Constructor injection, `final` fields. No field injection.
- Business exceptions inherit `DomainException`.

### Adapters

- Lombok allowed: `@RequiredArgsConstructor`, `@Slf4j`, `@Getter`. Avoid `@Data` on JPA entities.
- MapStruct for conversions. One mapper per boundary.
- Controllers and routes contain no business rules. Only translate and delegate to input port.
- Camel `Exchange` never leaves the route class.
- Every Camel route has a `routeId` and explicit error handling.

## 4. Package structure

Use this canonical Hexagonal Architecture structure. `port/` contains core
contracts, `service/` contains their application implementations, and
`repository/` contains outbound repository adapters.

```
com.v1.paymenthub
├── <class @SpringBootApplication>
├── config/
├── domain/
│   ├── model/          Money, PaymentId, PaymentStatus, Payment
│   ├── policy/         PaymentReviewPolicy
│   ├── event/          PaymentProcessedEvent
│   └── exception/      DomainException and subclasses
├── application/
│   ├── port/
│   │   ├── in/         ReceivePaymentUseCase, ReceivePaymentCommand, ReceivePaymentResult
│   │   └── out/        PaymentRepository, PaymentEventPublisher
│   └── service/        ReceivePaymentService
└── adapter/
    ├── in/web/         webhook controller, DTOs, error handling
    ├── in/camel/       routes per provider and mappers
    ├── out/repository/ repository adapters, persistence entities and mappers
    ├── out/messaging/   event publisher via Camel
    └── out/http/       merchant notifier client
```
