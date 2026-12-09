# Testing Unit Guide — Backend

Unit testing patterns for Payment Hub Java backend. General rules are in `knowledge/guides/commons/testing-unit-guide.md`.

## 1. Strategy by layer

| Layer | Test type | Dependencies | Observation |
|---|---|---|---|
| Domain | Pure unit | None (pure Java) | No Spring, no container |
| Application | Pure unit | In-memory fakes | No Spring, no container |
| Input adapter | Unit + integration | Framework mocks | Camel routes, controllers |
| Output adapter | Integration | Testcontainers (PostgreSQL, RabbitMQ) | Never H2 |

## 2. In-memory fakes (core)

In the core, use in-memory fakes instead of mocks:

- `InMemoryPaymentRepository` — implements `PaymentRepository` (output port).
- `RecordingPaymentEventPublisher` — implements `PaymentEventPublisher` (output port), records published events for assertion.

## 3. Integration tests (adapters)

- Use **Testcontainers** with real PostgreSQL and RabbitMQ.
- Never use a substitute embedded database (H2) to test PostgreSQL-specific behavior.
- Flyway migrations run automatically in the test container.

## 4. Minimum scenarios

Each payment flow must cover:

- Happy path (new payment, confirmed or under review).
- Duplicates (same `provider` + `externalId` → `duplicate = true`).
- Invalid input (unknown currency, zero/negative value, empty field).
- Review boundary (value equal to limit → confirmed; above → review).
- Invalid status transition → `IllegalPaymentTransitionException`.

## 5. Java test naming

| Element | Convention | Example |
|---|---|---|
| Unit test class | `<ClassUnderTest>Test` | `PaymentTest`, `ReceivePaymentServiceTest` |
| Integration test class | `<ClassUnderTest>IT` | `JpaPaymentRepositoryAdapterIT` |
| Method | `should<Result>[When<Condition>]` | `shouldSendToReviewWhenAboveThreshold` |
| Package | Mirrors `src/main` | `com.v1.paymenthub.domain` → `src/test/java/com/v1/paymenthub/domain` |

## 6. Determinism

- Inject `java.time.Clock`. No bare `Instant.now()` or `LocalDate.now()`.
- Never `Thread.sleep()` in unit tests.
- Use AssertJ for assertions.
