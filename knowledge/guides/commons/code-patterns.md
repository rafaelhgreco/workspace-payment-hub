# Code Patterns — Commons

Reusable code patterns for any demand in the workspace. Applies regardless of demand type (backend, database, fullstack).

## 1. General naming

| Element | Convention | Example |
|---|---|---|
| Classes and interfaces | `PascalCase`, nouns | `Payment`, `ReceivePaymentUseCase` |
| Methods and variables | `camelCase` | `execute()`, `externalId`, `sendToReview()` |
| Constants | `UPPER_SNAKE_CASE` | `MAX_RETRIES` |
| Packages / namespaces | lowercase, no underscores, singular | `domain`, `adapter.out.persistence` |
| Files | `<name>.<kind>.<ext>` (see `structure-guide.md`) | `Payment.domain.java` |
| Commits | Conventional Commits: `type(scope): description` | `feat(domain): create Payment entity` |
| Branches | `<type>/<slug>` | `feat/payment-domain` |

## 2. Code writing rules

- **Code language:** English (classes, methods, variables, comments, commits, branches, tests).
- **Documentation language:** Portuguese (or the `output_language` configured on the demand).
- **Comments:** only when explaining the **why**. Code should explain the **what**.
- **No wildcard imports** and no unused imports.
- **4 spaces** indentation, lines up to 120 columns.

## 3. Error handling

- Business exceptions inherit from a base domain exception (`DomainException` or equivalent).
- Never return `null` where an `Optional` or empty type can be used.
- Validate input early (`Objects.requireNonNull` or equivalent).
- Business errors do not improve with retry; infrastructure errors (database, broker, network) can improve with backoff.

## 4. Git (reusable)

| Element | Convention | Example |
|---|---|---|
| Commit | `type(scope): description` | `fix(persistence): handle duplicate payment` |
| Types | `feat`, `fix`, `refactor`, `test`, `docs`, `chore`, `build`, `ci` | |
| Scope | layer or system area | `domain`, `application`, `persistence`, `web`, `camel`, `infra`, `database` |
| Branch | `<type>/<slug>` | `fix/duplicate-payment-handling` |

## 5. Logs

- Use SLF4J (or platform equivalent).
- Log business identifiers (`provider`, `externalId`, `paymentId`).
- Never log sensitive data (passwords, tokens, cards, personal data).
