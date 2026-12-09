# Development Guide — Database

Development guide for `database`-type demands (schema, migrations, SQL queries).

## 1. Data model — Payments

Proposal for migration `V1__create_payments.sql`:

```mermaid
erDiagram
    PAYMENTS {
        uuid id PK
        varchar provider UK "unique together with external_id"
        varchar external_id UK "unique together with provider"
        numeric amount "scale normalized by currency"
        char currency "ISO 4217 code"
        varchar status "RECEIVED, UNDER_REVIEW, CONFIRMED, FAILED"
        timestamptz received_at
        timestamptz updated_at
    }
```

## 2. Payment statuses

| Status | Meaning | Final state? |
|---|---|---|
| `RECEIVED` | Payment received, awaiting processing | No |
| `UNDER_REVIEW` | Under manual review (value above limit or different currency) | No |
| `CONFIRMED` | Confirmed | Yes |
| `FAILED` | Failed | Yes |

Valid transitions:
- `RECEIVED` → `CONFIRMED` (`confirm()`)
- `RECEIVED` → `UNDER_REVIEW` (`sendToReview()`)
- `RECEIVED` → `FAILED` (`fail()`)
- `UNDER_REVIEW` → `CONFIRMED` (`confirm()`)
- `UNDER_REVIEW` → `FAILED` (`fail()`)

Invalid transition throws a domain error.

## 3. Idempotency in the database

- The `findByProviderAndExternalId` query checks if a payment already exists before creating.
- The `UNIQUE (provider, external_id)` constraint guarantees uniqueness at the database level.
- Duplicate event returns the existing payment with flag `duplicate = true`.

## 4. Flyway

- Migrations versioned and immutable after application.
- History kept in `flyway_schema_history` table.
- Never edit an already applied migration; create a new version instead.

## 5. Database environment

- PostgreSQL 17 (Docker, default profile of `docker-compose.yml`).
- Port 5432.
- Configuration in `application.yml` (`kebab-case`).
- Profiles: `dev`, `test`.
