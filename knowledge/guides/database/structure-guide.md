# Structure Guide — Database

File and folder structure for `database`-type demands. General structure rules are in `knowledge/guides/commons/structure-guide.md`.

## 1. Migrations folder

```
src/main/resources/db/migration/
├── V1__create_payments.sql
├── V2__add_status_index.sql
└── V3__create_outbox_table.sql
```

## 2. SQL file conventions

| Item | Convention | Example |
|---|---|---|
| Migration | `V<n>__<description_snake_case>.sql` | `V1__create_payments.sql` |
| Never edit | After applied, do not modify | Create `V2__...` instead |

## 3. Database object conventions

| Object | Convention | Example |
|---|---|---|
| Table | `snake_case`, plural | `payments` |
| Column | `snake_case` | `external_id`, `received_at` |
| PK | `pk_<table>` | `pk_payments` |
| UK | `uk_<table>_<columns>` | `uk_payments_provider_external_id` |
| FK | `fk_<table>_<reference>` | `fk_outbox_payment` |
| Index | `idx_<table>_<columns>` | `idx_payments_status` |

## 4. SQL types by use

| Use | Type | Observation |
|---|---|---|
| ID | `UUID` | Primary key |
| Value | `NUMERIC(19, 4)` | Monetary, no precision loss |
| Currency | `CHAR(3)` | ISO 4217 |
| Timestamp | `TIMESTAMPTZ` | With time zone |
| Status | `VARCHAR` | Domain values |
