# Testing Unit Guide — Database

Testing patterns for `database`-type demands. General rules are in `knowledge/guides/commons/testing-unit-guide.md`.

## 1. Test strategy

- **Migrations:** test that each migration applies successfully on a clean PostgreSQL database (Testcontainers).
- **Schema:** verify tables, columns, keys, indexes, and constraints exist as expected.
- **Uniqueness constraint:** test that `UNIQUE (provider, external_id)` prevents duplicates.
- **Queries:** test critical queries (find by provider+external_id, insert, update status).

## 2. Test database

- Use **Testcontainers** with real PostgreSQL 17.
- Never use H2 or embedded substitute database to validate PostgreSQL-specific schema.
- Run Flyway migrations on the test container before validating.

## 3. Minimum scenarios

| Scenario | What to validate |
|---|---|
| Migration applies | `flyway migrate` runs without error on clean PostgreSQL |
| payments table | Columns, types, PK, UK, NOT NULL |
| Uniqueness | Inserting duplicate `(provider, external_id)` fails |
| Valid statuses | `RECEIVED`, `UNDER_REVIEW`, `CONFIRMED`, `FAILED` accepted |
| Timestamps | `received_at` and `updated_at` are `TIMESTAMPTZ` |

## 4. Migration validation example (pseudocode)

```java
class PaymentsMigrationIT {
    @Container
    static PostgreSQLContainer<?> postgres = new PostgreSQLContainer<>("postgres:17");

    @Test
    void shouldApplyV1CreatePayments() {
        // given: clean database with Flyway
        // when: applies migrations
        // then: payments table exists with expected columns and constraints
        //  and inserting duplicate (provider, external_id) violates uk_payments_provider_external_id
    }
}
```
