# Structure Guide — Backend

Folder and file structure for Payment Hub backend demands. General structure rules are in `knowledge/guides/commons/structure-guide.md`.

## 1. Java package structure

```
com.v1.paymenthub
├── PaymentHubApplication.java          (@SpringBootApplication)
├── config/                              (@Configuration that wires core beans)
├── domain/                              (pure Java, no framework)
│   ├── model/                           Money, PaymentId, PaymentStatus, Payment
│   ├── policy/                          PaymentReviewPolicy
│   ├── event/                           PaymentProcessedEvent
│   └── exception/                       DomainException and subclasses
├── application/
│   ├── port/in/                         ReceivePaymentUseCase, ReceivePaymentCommand, ReceivePaymentResult
│   ├── port/out/                        PaymentRepository, PaymentEventPublisher, MerchantNotifier
│   └── service/                         ReceivePaymentService
└── adapter/
    ├── in/web/                          WebhookController, DTOs, error handling
    ├── in/camel/                        routes per provider and mappers (ProviderAInboundRoute, etc.)
    ├── out/persistence/                 PaymentEntity, SpringDataPaymentRepository, mapper, JpaPaymentRepositoryAdapter
    ├── out/messaging/                   CamelPaymentEventPublisherAdapter
    └── out/http/                        MerchantNotifier (merchant HTTP client)
```

## 2. Package conventions

- Packages lowercase, no underscores, singular (`policy`, not `policies`).
- Root: `com.v1.paymenthub`.
- Layer before technology: `adapter.out.persistence`, never `jpa.adapter`.
- Test packages mirror `src/main` packages.

## 3. Code rules by layer (summary)

| Layer | Can import framework? | Lombok? | Can contain business rules? |
|---|---|---|---|
| `domain` | No | No | Yes |
| `application` | No | No | Yes (orchestration) |
| `adapter.in` | Yes (Spring, Camel) | Yes | No |
| `adapter.out` | Yes (JPA, Camel) | Yes | No |
| `config` | Yes (Spring) | No | No |

## 4. Java file conventions

| Item | Convention | Example |
|---|---|---|
| Class | `PascalCase.java` | `Payment.java`, `ReceivePaymentService.java` |
| Interface | `PascalCase.java` | `PaymentRepository.java` |
| Record | `PascalCase.java` | `ReceivePaymentCommand.java` |
| Enum | `PascalCase.java` | `PaymentStatus.java` |
| Exception | `<Problem>Exception.java` | `InvalidMoneyException.java` |
| Unit test | `<Class>Test.java` | `PaymentTest.java` |
| Integration test | `<Class>IT.java` | `PaymentRepositoryIT.java` |

## 5. Database and migrations (Flyway)

| Item | Convention | Example |
|---|---|---|
| Migrations folder | `src/main/resources/db/migration` | |
| File name | `V<n>__<description_snake_case>.sql` | `V1__create_payments.sql` |
| Never edit | After applied, never modify | |
| Table | `snake_case`, plural | `payments` |
| Column | `snake_case` | `external_id`, `received_at` |
| PK | `pk_<table>` | `pk_payments` |
| UK | `uk_<table>_<columns>` | `uk_payments_provider_external_id` |
