# Structure Guide — Database

File and folder structure for `database`-type demands. General structure rules are in `knowledge/guides/commons/structure-guide.md`.
**Modular Architecture**: Migrations are global but prefixed by module for traceability.

---

## 1. Migrations Folder

```
src/main/resources/db/migration/
├── V1__create_payments.sql
├── V2__add_status_index.sql
├── V3__create_outbox_table.sql
├── V4__payments_create_merchant_notification.sql
└── V5__merchants_create_preferences.sql
```

> **Module prefix convention**: `V<n>__<modulo>_<description>.sql` (e.g., `V4__payments_create_merchant_notification.sql`)

---

## 2. SQL File Conventions

| Item | Convention | Example |
|---|---|---|
| Migration | `V<n>__<modulo>_<description_snake_case>.sql` | `V2__payments_add_status_index.sql` |
| Never edit | After applied, do not modify | Create `V<n+1>__...` instead |

---

## 3. Database Object Conventions

| Object | Convention | Example |
|---|---|---|
| Table | `snake_case`, plural, optionally module-prefixed | `payments`, `merchants_notification` |
| Column | `snake_case` | `external_id`, `received_at` |
| PK | `pk_<table>` | `pk_payments` |
| UK | `uk_<table>_<columns>` | `uk_payments_provider_external_id` |
| FK | `fk_<table>_<reference>` | `fk_outbox_payment` |
| Index | `idx_<table>_<columns>` | `idx_payments_status` |

---

## 4. SQL Types by Use

| Use | Type | Observation |
|---|---|---|
| ID | `UUID` | Primary key |
| Value | `NUMERIC(19, 4)` | Monetary, no precision loss |
| Currency | `CHAR(3)` | ISO 4217 |
| Timestamp | `TIMESTAMPTZ` | With time zone |
| Status | `VARCHAR` | Domain enum values |

---

## 5. Modular Considerations

- **Single Flyway instance** for the application (global migrations folder)
- **Module prefix** in migration filename for ownership traceability
- **Cross-module FKs**: Only via outbox table or shared kernel tables (avoid direct FKs between module tables)
- **Per-module test migrations**: Use `@FlywayTest` with specific locations if needed for integration tests