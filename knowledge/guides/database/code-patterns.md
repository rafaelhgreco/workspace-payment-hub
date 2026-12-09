# Code Patterns — Database

Reusable SQL and database code patterns for `database`-type demands. General rules are in `knowledge/guides/commons/code-patterns.md`.

## 1. SQL naming conventions

| Element | Convention | Example |
|---|---|---|
| Table | `snake_case`, plural | `payments`, `payment_events` |
| Column | `snake_case` | `external_id`, `received_at`, `updated_at` |
| Primary key | `pk_<table>` | `pk_payments` |
| Uniqueness | `uk_<table>_<columns>` | `uk_payments_provider_external_id` |
| Foreign key | `fk_<table>_<reference>` | `fk_payments_provider` |
| Index | `idx_<table>_<columns>` | `idx_payments_status` |
| Migration | `V<n>__<description_snake_case>.sql` | `V1__create_payments.sql` |

## 2. Recommended SQL types

| Use | SQL type | Observation |
|---|---|---|
| Identifier | `UUID` | Primary keys and foreign keys |
| Monetary value | `NUMERIC(19, 4)` | Precision for cents and currencies with more decimals |
| Currency | `CHAR(3)` | ISO 4217 code (e.g. `BRL`, `USD`) |
| Timestamp with zone | `TIMESTAMPTZ` | Always with time zone |
| Status | `VARCHAR` | Domain values (e.g. `RECEIVED`, `CONFIRMED`) |
| Free text | `VARCHAR` | With adequate size |

## 3. Flyway migration structure

```sql
-- V1__create_payments.sql
CREATE TABLE payments (
    id UUID PRIMARY KEY,
    provider VARCHAR NOT NULL,
    external_id VARCHAR NOT NULL,
    amount NUMERIC(19, 4) NOT NULL,
    currency CHAR(3) NOT NULL,
    status VARCHAR NOT NULL,
    received_at TIMESTAMPTZ NOT NULL,
    updated_at TIMESTAMPTZ NOT NULL,
    CONSTRAINT uk_payments_provider_external_id UNIQUE (provider, external_id)
);
```

Rules:
- File name: `V<n>__<description_in_snake_case>.sql`.
- Double underscore between version and description.
- Never edit a migration after it has been applied.
- Location: `src/main/resources/db/migration`.

## 4. Reusable query patterns

```sql
-- Find by business identifier (idempotency)
SELECT * FROM payments WHERE provider = ? AND external_id = ?;

-- Insert new payment
INSERT INTO payments (id, provider, external_id, amount, currency, status, received_at, updated_at)
VALUES (?, ?, ?, ?, ?, ?, ?, ?);

-- Update status
UPDATE payments SET status = ?, updated_at = ? WHERE id = ?;
```

## 5. Uniqueness constraint for idempotency

The `UNIQUE (provider, external_id)` constraint closes the race between simultaneous duplicate events. If two identical events arrive at the same time, the second insert fails the constraint and is treated as duplicate.
