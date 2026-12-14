# Testing Unit Guide — Backend

Unit testing patterns for Payment Hub Java backend. General rules are in `knowledge/guides/commons/testing-unit-guide.md`.
**Modular Architecture**: Tests live under `src/test/java/com/v1/paymenthub/modules/<modulo>/...` mirroring the module structure.

---

## 1. Strategy by Layer (Modular)

| Layer | Test Type | Dependencies | Location |
|---|---|---|---|
| Domain | Pure unit | None (pure Java) | `modules/<modulo>/domain/**/*Test.java` |
| Application (Ports) | Compile check / Unit | None | `modules/<modulo>/application/port/**/*Test.java` |
| Application (Service) | Pure unit | In-memory fakes | `modules/<modulo>/application/service/**/*Test.java` |
| Adapter In (Web) | Unit (`@WebMvcTest`) | Mocked UseCase | `modules/<modulo>/adapter/in/web/**/*Test.java` |
| Adapter In (Camel) | Integration (IT) | Testcontainers RabbitMQ | `modules/<modulo>/adapter/in/camel/**/*IT.java` |
| Adapter Out (Persistence) | Integration (IT) | Testcontainers PostgreSQL | `modules/<modulo>/adapter/out/persistence/**/*IT.java` |
| Adapter Out (Messaging) | Integration (IT) | Testcontainers RabbitMQ | `modules/<modulo>/adapter/out/messaging/**/*IT.java` |
| Adapter Out (HTTP/ACL) | Integration (IT) | MockWebServer / WireMock | `modules/<modulo>/adapter/out/http/**/*IT.java` |
| Config | Context load | Spring TestContext | `modules/<modulo>/config/**/*Test.java` |
| Migration | Flyway migrate | Testcontainers PostgreSQL | `modules/<modulo>/migration/**/*IT.java` |
| Architecture | ArchUnit | Compiled classes | `modules/<modulo>/architecture/**/*ArchitectureTest.java` |
| Contract (Consumer) | Pact / Spring Cloud Contract | Mock provider | `modules/<modulo>/contract/**/*Test.java` |

---

## 2. Test Structure Per Module

```
src/test/java/com/v1/paymenthub/modules/<modulo>/
├── domain/
│   ├── model/
│   │   └── <Agregado>Test.java              # Entities, VOs, Enums
│   └── policy/
│       └── <Policy>Test.java                # Business policies
├── application/
│   └── service/
│       └── <Service>Test.java               # Services with fakes
├── adapter/
│   ├── in/
│   │   ├── web/
│   │   │   └── <Controller>Test.java        # @WebMvcTest or standalone
│   │   └── camel/
│   │       └── <Route>IT.java               # Testcontainers RabbitMQ/SFTP
│   └── out/
│       ├── persistence/
│       │   └── <Adapter>IT.java             # Testcontainers PostgreSQL
│       └── messaging/
│           └── <Adapter>IT.java             # Testcontainers RabbitMQ
│       └── http/
│           └── <Adapter>IT.java             # MockWebServer (ACL mapping)
├── config/
│   └── <Modulo>ConfigTest.java              # Context loads
├── migration/
│   └── FlywayMigrationIT.java               # Flyway clean+migrate
├── architecture/
│   └── <Modulo>ArchitectureTest.java        # ArchUnit rules
└── contract/
    └── <Provider>ContractTest.java          # Consumer-driven contracts
```

---

## 3. In-Memory Fakes (Core — Domain & Application)

**Use fakes instead of mocks** for output ports in core tests.

```java
// modules/payments/domain/model/PaymentTest.java
class PaymentTest {
    
    @Test
    void shouldCreatePaymentWithPositiveAmount() {
        Money money = Money.of(BigDecimal.TEN, "BRL");
        Instant now = Instant.now();
        
        Payment payment = Payment.receive("provider-a", "ext-123", money, now);
        
        assertThat(payment.getStatus()).isEqualTo(PaymentStatus.RECEIVED);
        assertThat(payment.getMoney()).isEqualTo(money);
    }
    
    @Test
    void shouldRejectNegativeAmount() {
        Money money = Money.of(BigDecimal.valueOf(-1), "BRL");
        assertThatThrownBy(() -> Payment.receive("p", "e", money, Instant.now()))
            .isInstanceOf(InvalidPaymentException.class);
    }
}
```

```java
// modules/payments/application/service/ReceivePaymentServiceTest.java
class ReceivePaymentServiceTest {
    
    private InMemoryPaymentRepository repository;
    private RecordingPaymentEventPublisher publisher;
    private PaymentReviewPolicy policy;
    private ReceivePaymentService service;
    
    @BeforeEach
    void setUp() {
        repository = new InMemoryPaymentRepository();
        publisher = new RecordingPaymentEventPublisher();
        policy = new PaymentReviewPolicy(Money.of(BigDecimal.valueOf(10000), "BRL"));
        service = new ReceivePaymentService(repository, publisher, policy, Clock.systemUTC());
    }
    
    @Test
    void shouldReceiveNewPaymentAndPublishEvent() {
        var command = new ReceivePaymentCommand("provider-a", "ext-1", BigDecimal.TEN, "BRL");
        
        var result = service.execute(command);
        
        assertThat(result.duplicate()).isFalse();
        assertThat(result.status()).isEqualTo(PaymentStatus.CONFIRMED);
        assertThat(repository.findAll()).hasSize(1);
        assertThat(publisher.publishedEvents()).hasSize(1);
    }
    
    @Test
    void shouldReturnDuplicateWhenSameProviderAndExternalId() {
        var command = new ReceivePaymentCommand("provider-a", "ext-1", BigDecimal.TEN, "BRL");
        service.execute(command);
        
        var result = service.execute(command);
        
        assertThat(result.duplicate()).isTrue();
    }
}
```

**Rules:**
- **Zero Spring**, **zero container**, **zero mocks** in domain/application tests
- Fakes only for `PortOut` (Repository, EventPublisher, Notifier)
- `Clock` injected for determinism
- Coverage: invariants, state transitions, factory `restore`, policies, idempotency, exceptions

---

## 4. Adapter In Tests

### Web Controller — `@WebMvcTest` (Unit)

```java
// modules/payments/adapter/in/web/PaymentWebhookControllerTest.java
@WebMvcTest(PaymentWebhookController.class)
class PaymentWebhookControllerTest {
    
    @Autowired MockMvc mvc;
    @MockBean ReceivePaymentUseCase useCase;
    
    @Test
    void shouldReturn200AndDelegateToUseCase() throws Exception {
        when(useCase.execute(any()))
            .thenReturn(new ReceivePaymentResult("pay-1", CONFIRMED, false));
        
        mvc.perform(post("/webhooks/payments/provider-a")
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"externalId\":\"ext-1\",\"amount\":10.00,\"currency\":\"BRL\"}"))
           .andExpect(status().isOk())
           .andExpect(jsonPath("$.paymentId").value("pay-1"));
    }
    
    @Test
    void shouldReturn400ForInvalidPayload() throws Exception {
        mvc.perform(post("/webhooks/payments/provider-a")
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"externalId\":\"\"}"))
           .andExpect(status().isBadRequest());
    }
}
```

- **No full Spring context** — `@WebMvcTest` or standalone `MockMvc`
- UseCase **mocked** — tests only HTTP → Command translation
- Bean Validation on DTO tested here

### Camel Route (Input) — Testcontainers (IT)

```java
// modules/payments/adapter/in/camel/ProviderAInboundRouteIT.java
@SpringBootTest
@Testcontainers
class ProviderAInboundRouteIT {
    
    @Container static RabbitMQContainer rabbit = new RabbitMQContainer("rabbitmq:4-management");
    @Autowired ProducerTemplate producer;
    @Autowired ReceivePaymentUseCase useCase; // Real use case with fakes
    
    @Test
    void shouldConsumeMessageAndCallUseCase() {
        String json = "{\"provider\":\"provider-a\",\"externalId\":\"ext-1\",\"amount\":10.00,\"currency\":\"BRL\"}";
        producer.sendBody("spring-rabbitmq:payment.in.provider-a", json);
        
        await().untilAsserted(() -> {
            // Verify useCase was called (via fake repo or spy)
        });
    }
    
    @Test
    void shouldRouteInvalidMessageToDLQ() {
        producer.sendBody("spring-rabbitmq:payment.in.provider-a", "invalid json");
        
        await().untilAsserted(() -> {
            // Verify message in DLQ
        });
    }
}
```

- **Testcontainers** for real RabbitMQ
- UseCase real (with fakes) or spy for verification
- Tests: unmarshal, mapping, error handling, DLQ routing

---

## 5. Adapter Out Tests (Integration — Testcontainers)

### Persistence (JPA)

```java
// modules/payments/adapter/out/persistence/JpaPaymentRepositoryAdapterIT.java
@SpringBootTest
@Testcontainers
class JpaPaymentRepositoryAdapterIT {
    
    @Container static PostgreSQLContainer<?> pg = new PostgreSQLContainer<>("postgres:17");
    @Autowired JpaPaymentRepositoryAdapter adapter;
    @Autowired SpringDataPaymentRepository springRepo; // For cleanup
    
    @Test
    void shouldSaveAndFindPayment() {
        Payment payment = Payment.receive("provider-a", "ext-1", Money.of(BigDecimal.TEN, "BRL"), Instant.now());
        
        adapter.save(payment);
        Optional<Payment> found = adapter.findByProviderAndExternalId("provider-a", "ext-1");
        
        assertThat(found).isPresent();
        assertThat(found.get().getMoney()).isEqualTo(payment.getMoney());
    }
    
    @Test
    void shouldEnforceUniqueConstraint() {
        Payment p1 = Payment.receive("provider-a", "ext-1", Money.of(BigDecimal.TEN, "BRL"), Instant.now());
        Payment p2 = Payment.receive("provider-a", "ext-1", Money.of(BigDecimal.valueOf(20), "BRL"), Instant.now());
        
        adapter.save(p1);
        assertThatThrownBy(() -> adapter.save(p2))
            .isInstanceOf(DataIntegrityViolationException.class);
    }
}
```

- **Testcontainers PostgreSQL** (never H2)
- Flyway runs migrations automatically
- Tests: mapper Entity↔Domain, custom queries, unique constraints

### Messaging (Camel Publisher)

```java
// modules/payments/adapter/out/messaging/CamelPaymentEventPublisherAdapterIT.java
@SpringBootTest
@Testcontainers
class CamelPaymentEventPublisherAdapterIT {
    
    @Container static RabbitMQContainer rabbit = new RabbitMQContainer("rabbitmq:4-management");
    @Autowired CamelPaymentEventPublisherAdapter adapter;
    @Autowired ConsumerTemplate consumer;
    
    @Test
    void shouldPublishEventToRabbitMQ() {
        PaymentProcessedEvent event = PaymentProcessedEvent.from(payment);
        
        adapter.publish(event);
        
        String received = consumer.receiveBody("spring-rabbitmq:payment.events", String.class);
        assertThat(received).contains("payment.processed");
    }
}
```

- **Testcontainers RabbitMQ** real
- Tests: JSON marshal, exchange/routing key, retry/DLQ config

### HTTP / ACL Adapter

```java
// modules/payments/adapter/out/http/MerchantNotifierAdapterIT.java
@SpringBootTest
@Testcontainers
class MerchantNotifierAdapterIT {
    
    @Container static MockWebServer server = new MockWebServer(); // OkHttp
    @Autowired MerchantNotifierAdapter adapter;
    
    @Test
    void shouldTranslateAndCallMerchantAPI() {
        server.enqueue(new MockResponse().setResponseCode(200));
        var command = NotifyMerchantCommand.from(payment); // ACL mapper
        
        adapter.notify(command);
        
        assertThat(server.getRequestCount()).isEqualTo(1);
        // Verify JSON sent = correct ACL mapping
    }
    
    @Test
    void shouldRetryOn5xxAndFailAfterMaxAttempts() {
        server.enqueue(new MockResponse().setResponseCode(500));
        server.enqueue(new MockResponse().setResponseCode(500));
        server.enqueue(new MockResponse().setResponseCode(200));
        
        adapter.notify(command);
        
        assertThat(server.getRequestCount()).isEqualTo(3);
    }
}
```

- **MockWebServer** (OkHttp) or WireMock for external API
- Tests: ACL mapping correctness, timeout, retry, circuit breaker

---

## 6. Contract Tests (Inter-Module)

### Consumer-Driven Contract (Pact / Spring Cloud Contract)

**Consumer (payments) defines contract:**

```yaml
# modules/payments/src/test/resources/contracts/notify-merchant.yml
consumer: payments
provider: merchants
interactions:
  - description: "Notify merchant of payment processed"
    request:
      method: POST
      path: /api/merchants/notify
      headers:
        Content-Type: application/json
      body:
        paymentId: "pay-123"
        provider: "provider-a"
        amount: 10.00
        currency: "BRL"
        status: "CONFIRMED"
    response:
      status: 200
```

**Provider (merchants) validates contract:**

```java
// modules/merchants/adapter/in/web/MerchantContractTest.java
@SpringBootTest
@AutoConfigureMockMvc
@PactTestFor(providerName = "merchants", port = "8080")
class MerchantContractTest {
    // Spring Cloud Contract validates automatically
}
```

**Rules:**
- Contracts versioned in `modules/<consumer>/src/test/resources/contracts/`
- CI runs consumer tests (generate pact) + provider tests (verify)
- Contract break = **build failure** in both modules

---

## 7. Architecture Tests (ArchUnit — Build Failure)

### Per Module (`<Modulo>ArchitectureTest.java`)

```java
// modules/payments/architecture/PaymentsArchitectureTest.java
@AnalyzeClasses(packages = "com.v1.paymenthub.modules.payments")
class PaymentsArchitectureTest {
    
    @ArchTest
    static final ArchRule domainPure = noClasses().that().resideInAPackage("..domain..")
        .should().dependOnClassesThat().resideInAnyPackage(
            "..application..", "..adapter..",
            "org.springframework..", "jakarta..", "org.apache.camel..",
            "org.mapstruct..", "lombok..");
    
    @ArchTest
    static final ArchRule applicationNoAdapters = noClasses().that().resideInAPackage("..application..")
        .should().dependOnClassesThat().resideInAPackage("..adapter..");
    
    @ArchTest
    static final ArchRule adaptersNotCrossDepend = noClasses().that().resideInAPackage("..adapter.in..")
        .should().dependOnClassesThat().resideInAPackage("..adapter.out..");
}
```

### Global (`HexagonalArchitectureTest.java`)

```java
// architecture/HexagonalArchitectureTest.java
@AnalyzeClasses(packages = "com.v1.paymenthub")
class HexagonalArchitectureTest {
    
    @ArchTest
    static final ArchRule noModuleToModuleDependency =
        noClasses().that().resideInAPackage("..modules..")
            .should().dependOnClassesThat()
            .resideInAPackage("..modules..")
            .andShould().notBeInSameModule(); // Custom predicate: same module
    
    @ArchTest
    static final ArchRule sharedKernelIsolated =
        noClasses().that().resideInAPackage("..sharedkernel..")
            .should().dependOnClassesThat()
            .resideInAnyPackage("..modules..", "..infra..");
    
    @ArchTest
    static final ArchRule infraOnlyConfigAccessesModules =
        noClasses().that().resideInAPackage("..infra..")
            .should().dependOnClassesThat()
            .resideInAPackage("..modules..domain..")
            .andShould().resideInAPackage("..infra.config..");
}
```

---

## 8. Coverage Requirements (JaCoCo)

| Test Type | Minimum Coverage | Enforced By |
|---|---|---|
| Domain (entities, VOs, policies, events) | 100% lines, 100% branches | JaCoCo |
| Application Services | 100% lines, 100% branches | JaCoCo |
| Adapter In (Web) | Happy path + validation + 4xx/5xx errors | JaCoCo |
| Adapter In (Camel) | Consume happy + error + DLQ | JaCoCo (IT) |
| Adapter Out (Persistence) | Save, find, exists, constraints | JaCoCo (IT) |
| Adapter Out (Messaging) | Publish, marshal, routing | JaCoCo (IT) |
| Adapter Out (HTTP/ACL) | Mapping, timeout, retry, CB | JaCoCo (IT) |
| Contract Tests | 100% interactions defined | Pact/Spring Cloud Contract |
| ArchUnit | 0 violations | ArchUnit (build failure) |

---

## 9. Execution Commands

```bash
# All tests (unit + integration + archunit + contracts)
mvn verify

# Only unit tests (fast, no containers)
mvn test

# Only integration tests (Testcontainers)
mvn failsafe:integration-test

# Only architecture tests
mvn test -Dtest=*ArchitectureTest

# With JaCoCo report
mvn verify jacoco:report

# Specific module tests
mvn test -pl :payment-hub -Dtest="com.v1.paymenthub.modules.payments.*"
```

> **Gate**: `mvn verify` **must pass** with 0 ArchUnit violations and minimum coverage achieved. CI fails otherwise.

---

## 10. Determinism Rules

- Inject `java.time.Clock` — **no bare `Instant.now()` or `LocalDate.now()`**
- No `Thread.sleep()` in unit tests — use `Awaitility` for async
- Use AssertJ for assertions
- Testcontainers: reuse containers across tests (`@Container static`)
- Fakes: reset state in `@BeforeEach` or use new instance per test