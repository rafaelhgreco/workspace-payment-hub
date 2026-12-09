# Project Structure — General (Commons)

Standing premise for every demand that creates or moves files. Applies to all demand types (backend, database, fullstack).

## Rules

1. **Kind folders.** Organize files by kind (e.g. `domain/`, `adapter/`, `port/`, `config/`, `migration/`), not by layer alone.
2. **One item per file.** Each file contains a single top-level item (class, interface, function, migration, config).
3. **File naming.** `<name>.<kind>.<ext>` — lowercase, kebab-case `<name>`, kind token in the middle, real extension at the end.
   - Examples: `Account.domain.java`, `PaymentRepository.adapter.java`, `create_payments_table.migration.sql`, `application.config.yaml`.
4. **Unit tests.** Place unit tests in `__tests__/` next to the source tree they cover. A test file mirrors the source file name with `.test` before the extension.
   - Example: `src/main/java/.../Account.domain.java` → `src/main/java/__tests__/Account.domain.test.java`.
5. **No business implementation in this workspace.** This file is a structural placeholder; concrete rules for Spring/Payment Hub live in `knowledge/guides/backend/structure-guide.md`.
