# Testing Unit Guide — Database

Testing patterns for `database`-type demands. General rules are in `knowledge/guides/commons/testing-unit-guide.md`.
**Modular Architecture**: Migration tests validate module-prefixed migrations.

---

## 1. Test Strategy

- **Migrations**: Test each migration applies successfully on clean PostgreSQL (Testcontainers)
- **Schema**: Verify tables, columns, keys, indexes, constraints match module's domain model
- **Uniqueness constraints**: Test `UNIQUE (provider, external_id)` per module
- **Queries**: Test critical queries (find by natural key, insert, update status) per module
- **Module isolation**: Migrations for module A don't create objects for module B

---

## 2. Test Database

- Use **Testcontainers** with real PostgreSQL 17
- Never use H2 or embedded substitute for PostgreSQL-specific validation
- Run Flyway migrations on test container before validating
- **Global Flyway** applies all migrations; test can filter by module prefix if needed

---

## 3. Minimum Scenarios (Per Module)

| Scenario | What to Validate |
|---|---|
| Migration applies | `flyway migrate` runs without error on clean PostgreSQL |
| Module table exists | Table name follows `snake_case`, plural, optionally module-prefixed |
| Columns & types | Match entity fields: `UUID` id, `NUMERIC(19,4)` value, `CHAR(3)` currency, `TIMESTAMPTZ` timestamps |
| PK | `pk_<table>` exists |
| UK | `uk_<table>_<columns>` — e.g., `uk_payments_provider_external_id` |
| Valid statuses | Enum values accepted: `RECEIVED`, `UNDER_REVIEW`, `CONFIRMED`, `FAILED` |
| Timestamps | `received_at` and `updated_at` are `TIMESTAMPTZ` with defaults |
| Uniqueness | Inserting duplicate natural key fails with expected constraint |

---

## 4. Migration Validation Example (Modular)

```java
// modules/payments/migration/PaymentsMigrationIT.java
@SpringBootTest
@Testcontainers
class PaymentsMigrationIT {
    
    @Container
    static PostgreSQLContainer<?> postgres = new PostgreSQLContainer<>("postgres:17");
    
    @Autowired
    DataSource dataSource;
    
    @Test
    void shouldApplyPaymentsMigrations() {
        // given: Flyway configured with all migrations
        // when: flyway.migrate()
        // then: payments table exists with expected structure
        
        try (Connection conn = dataSource.getConnection()) {
            // Verify table exists
            DatabaseMetaData meta = conn.getMetaData();
            try (ResultSet tables = meta.getTables(null, null, "payments", null)) {
                assertThat(tables.next()).isTrue();
            }
            
            // Verify UK constraint
            try (ResultSet uks = meta.getIndexInfo(null, null, "payments", true, false)) {
                boolean hasUk = false;
                while (uks.next()) {
                    if ("uk_payments_provider_external_id".equals(uks.getString("INDEX_NAME"))) {
                        hasUk = true;
                        break;
                    }
                }
                assertThat(hasUk).isTrue();
            }
            
            // Verify duplicate insert fails
            try (PreparedStatement ps = conn.prepareStatement(
                    "INSERT INTO payments (id, provider, external_id, amount, currency, status, received_at, updated_at) VALUES (?, ?, ?, ?, ?, ?, ?, ?)")) {
                UUID id1 = UUID.randomUUID();
                UUID id2 = UUID.randomUUID();
                Instant now = Instant.now();
                
                ps.setObject(1, id1); ps.setString(2, "provider-a"); ps.setString(3, "ext-1");
                ps.setBigDecimal(4, new BigDecimal("10.00")); ps.setString(5, "BRL");
                ps.setString(6, "RECEIVED"); ps.setObject(7, now); ps.setObject(8, now);
                ps.executeUpdate();
                
                ps.setObject(1, id2);
                assertThatThrownBy(ps::executeUpdate)
                    .isInstanceOf(PSQLException.class)
                    .hasMessageContaining("uk_payments_provider_external_id");
            }
        }
    }
}
```

---

## 5. Per-Module Migration Test (Optional)

For faster feedback, run only module-specific migrations:

```java
@SpringBootTest
@Testcontainers
@FlywayTest(locations = "db/migration", locationsToMigrate = "V*__payments_*.sql")
class PaymentsOnlyMigrationIT {
    // Only runs payments-prefixed migrations
}
```

---

## 6. Outbox Table (PH-9)

When outbox pattern is implemented:

| Object | Convention | Example |
|---|---|---|
| Table | `outbox` (shared) or `<modulo>_outbox` | `outbox`, `payments_outbox` |
| Columns | `id`, `event_type`, `payload`, `created_at`, `processed_at` | — |
| Index | `idx_outbox_processed` on `processed_at` | — |

Test: publishing event creates outbox record; processor marks processed; no data loss.