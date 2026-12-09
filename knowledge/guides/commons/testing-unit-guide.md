# Testing Unit Guide — Commons

Reusable unit testing patterns for any demand type.

## 1. Test naming

| Element | Convention | Example |
|---|---|---|
| Unit test class | `<ClassUnderTest>Test` | `PaymentTest`, `ReceivePaymentServiceTest` |
| Integration test class | `<ClassUnderTest>IT` | `PaymentRepositoryIT` |
| Test method | `should<ExpectedResult>[When<Condition>]` | `shouldSendToReviewWhenAboveThreshold` |
| Test package | Mirrors `src/main` package | `com.v1.paymenthub.domain` → `com.v1.paymenthub.domain` in `src/test` |

## 2. Test structure

Use **Arrange, Act, Assert**:

1. **Arrange:** prepare input data, mocks/fakes, initial state.
2. **Act:** call the method under test once.
3. **Assert:** verify expected result (return value, state, exception, interactions).

## 3. Fakes vs Mocks

- In the core: use **in-memory fakes** (e.g. `InMemoryPaymentRepository`, `RecordingPaymentEventPublisher`) instead of mocks.
- Fakes are simpler, more readable, and do not depend on a mock library.

## 4. Minimum coverage scenarios

Each flow should have tests for:

- Happy path (success).
- Boundaries (value equal to limit, value one above/below).
- Duplicates (entity already exists).
- Invalid input (null fields, negative values, unknown currency).

## 5. Determinism

- Inject `Clock` (or equivalent) for deterministic time tests.
- Never use `Thread.sleep()` or real dates in unit tests.

## 6. Where to place

- Unit tests go in `__tests__/` next to the source tree they cover (see `structure-guide.md`).
- Integration tests use real containers (Testcontainers or equivalent), never a substitute embedded database (e.g. do not use H2 to test PostgreSQL).
