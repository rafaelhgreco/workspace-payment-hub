# Tech Spec — PH-10: Migração para arquitetura modular (modules/, infra/, sharedkernel/)

**Demanda:** DEM-002 (ph10-modular-migration)  
**Repositório alvo:** `repos/payment-hub`  
**Branch:** `feat/ph10-modular-migration`  
**Demand type:** backend  
**Versão da aplicação:** 0.0.1-SNAPSHOT (Java 21, Spring Boot 4.1.1)  
**Base:** `01-functional-stories.md` aprovada em `tiger_review`

---

## 1. Visão geral

Migrar o Payment Hub da estrutura flat atual (`com.v1.paymenthub.*` com pacotes hexagonal por camada) para **monolito modular** com três pilares na raiz:

| Pilar | Pacote | Responsabilidade | É módulo? |
|-------|--------|------------------|-----------|
| **sharedkernel** | `com.v1.paymenthub.sharedkernel` | Tipos técnicos mínimos compartilhados (Money, PaymentId, enums, DomainException, Payment, PaymentProcessedEvent) | **Não** — apenas tipos estáveis, imutáveis, read-only |
| **infra** | `com.v1.paymenthub.infra` | Cross-cutting concerns: health, metrics, security, config global (PaymentHubConfig) | **Não** — não têm domain/application/adapter |
| **modules** | `com.v1.paymenthub.modules.<modulo>` | Bounded contexts isolados (cada um é um hexágono completo) | **Sim** — payments é o primeiro |

**Regra de ouro:** `modules.A.*` **nunca** importa `modules.B.*`. Comunicação entre módulos **apenas** via Ports + ACL + Domain Events.

---

## 2. Estrutura de pacotes e camadas

### 2.1 Visão da raiz (src/main/java/com/v1/paymenthub/)

```
com.v1.paymenthub/
├── sharedkernel/                    # ← NOVO: tipos compartilhados (read-only)
│   ├── model/          Money, PaymentId, Payment, PaymentProcessedEvent
│   ├── enum/           Currency, ProviderType, PaymentStatus
│   └── exception/      DomainException
├── infra/                           # ← NOVO: cross-cutting
│   ├── health/         HealthController, HealthIndicator (GET /health)
│   ├── metrics/        Micrometer/Prometheus config
│   ├── security/       Spring Security config
│   └── config/         PaymentHubConfig (@Import <Modulo>Config)
├── modules/
│   └── payments/                    # ← MÓDULO: bounded context payments
│       ├── domain/
│       │   ├── model/      Payment (específico do módulo)
│       │   ├── exception/  IllegalPaymentTransitionException, InvalidMoneyException, InvalidPaymentException
│       │   ├── event/      PaymentProcessedEvent (também em sharedkernel)
│       │   └── policy/     PaymentReviewPolicy
│       ├── application/
│       │   ├── port/in/    ReceivePaymentCommand, ReceivePaymentResult, ReceivePaymentUseCase
│       │   ├── port/out/   PaymentRepository, PaymentEventPublisher, MerchantNotifier
│       │   └── service/    ReceivePaymentService
│       ├── adapter/
│       │   ├── in/
│       │   │   ├── web/    PaymentWebhookController, DTOs, ProviderXCommandMapper
│       │   │   └── camel/  ProviderAInboundRoute, ProviderBInboundRoute, mappers (ACL)
│       │   └── out/
│       │       ├── persistence/  JpaPaymentRepositoryAdapter, PaymentEntity, SpringDataPaymentRepository, PaymentPersistenceMapper
│       │       ├── messaging/    CamelPaymentEventPublisherAdapter, rotas publicação
│       │       └── http/         MerchantNotifierAdapter, NotifyMerchantCommandMapper (ACL)
│       └── PaymentsConfig.java      # @Configuration — wiring INTERNO do módulo
└── PaymenthubApplication.java       # @SpringBootApplication — component-scan raiz
```

### 2.2 Regras de dependência (validados por ArchUnit)

| Origem → Destino | `sharedkernel` | `modules.payments.domain` | `modules.payments.application` | `modules.payments.adapter` | `infra` | Frameworks |
|------------------|:---:|:---:|:---:|:---:|:---:|:---:|
| `sharedkernel` | ✓ | **não** | **não** | **não** | **não** | **não** |
| `modules.payments.domain` | ✓ (ro) | ✓ | **não** | **não** | **não** | **não** |
| `modules.payments.application` | ✓ (ro) | ✓ | ✓ | **não** | **não** | **não** |
| `modules.payments.adapter.in` | ✓ | ✓ | ✓ | ✓ | **não** | ✓ |
| `modules.payments.adapter.out` | ✓ | ✓ | ✓ | ✓ | **não** | ✓ |
| `modules.payments.PaymentsConfig` | ✓ | ✓ | ✓ | ✓ | **não** | ✓ |
| `infra.health` | ✓ (ro) | **não** | **não** | **não** | ✓ | ✓ |
| `infra.config` (PaymentHubConfig) | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ |

> **Proibido (Build Failure):**
> - `modules.A.*` importando `modules.B.*` (qualquer camada)
> - `domain`/`application` importando frameworks (Spring, Jakarta, Camel, MapStruct, Lombok)
> - `sharedkernel` importando `modules.*` ou `infra.*`
> - `adapter.in` importando `adapter.out` (mesmo módulo)

### 2.3 Convenções de nomenclatura (packages = pastas)

| Pasta | Package Java |
|-------|--------------|
| `sharedkernel/model/` | `com.v1.paymenthub.sharedkernel.model` |
| `sharedkernel/enum/` | `com.v1.paymenthub.sharedkernel.enum` |
| `sharedkernel/exception/` | `com.v1.paymenthub.sharedkernel.exception` |
| `infra/health/` | `com.v1.paymenthub.infra.health` |
| `infra/config/` | `com.v1.paymenthub.infra.config` |
| `modules/payments/domain/model/` | `com.v1.paymenthub.modules.payments.domain.model` |
| `modules/payments/application/port/in/` | `com.v1.paymenthub.modules.payments.application.port.in` |
| `modules/payments/adapter/in/web/` | `com.v1.paymenthub.modules.payments.adapter.in.web` |
| `modules/payments/adapter/out/persistence/` | `com.v1.paymenthub.modules.payments.adapter.out.persistence` |

---

## 3. Sharedkernel — conteúdo e regras

### 3.1 Tipos incluídos

| Arquivo | Tipo | Localização | Notas |
|---------|------|-------------|-------|
| `Money.java` | Value Object (record) | `sharedkernel/model/` | BigDecimal + Currency, imutável, normaliza escala |
| `PaymentId.java` | Value Object (record) | `sharedkernel/model/` | UUID wrapper |
| `Payment.java` | Entity (record ou class) | `sharedkernel/model/` | **Referência compartilhada** — ver OQ-02 |
| `PaymentProcessedEvent.java` | Domain Event (record) | `sharedkernel/model/` | **Referência compartilhada** — ver OQ-02 |
| `Currency.java` | Enum | `sharedkernel/enum/` | ISO 4217 |
| `ProviderType.java` | Enum | `sharedkernel/enum/` | PROVIDER_A, PROVIDER_B, PROVIDER_C |
| `PaymentStatus.java` | Enum | `sharedkernel/enum/` | RECEIVED, CONFIRMED, REVIEW, REJECTED |
| `DomainException.java` | Exception (abstract) | `sharedkernel/exception/` | Base para exceções de negócio |

### 3.2 Regras do sharedkernel

- **Apenas tipos estáveis, imutáveis, sem comportamento de negócio complexo**
- **Zero dependências**: não importa `modules.*`, `infra.*`, frameworks
- **Read-only para módulos**: módulos leem, nunca escrevem no sharedkernel
- **Versionamento**: mudanças no sharedkernel = breaking change potencial → exigem coordenação

---

## 4. Módulo Payments — estrutura hexagonal interna

### 4.1 Domain (`modules/payments/domain/`)

| Subpasta | Conteúdo | Regras |
|----------|----------|--------|
| `model/` | `Payment` (entity específica do módulo, pode ter comportamento) | Não importa frameworks |
| `exception/` | `IllegalPaymentTransitionException`, `InvalidMoneyException`, `InvalidPaymentException` | Herdam `sharedkernel.exception.DomainException` |
| `event/` | `PaymentProcessedEvent` (também em sharedkernel) | Record imutável |
| `policy/` | `PaymentReviewPolicy` | Regras de negócio puras |

> **Nota**: `Money`, `PaymentId`, `PaymentStatus` existem em **ambos** (sharedkernel + domain do módulo). O módulo usa os do sharedkernel; a duplicação em `domain/model/` é apenas para conveniência de imports internos ou extensões específicas do módulo.

### 4.2 Application (`modules/payments/application/`)

| Subpasta | Conteúdo |
|----------|----------|
| `port/in/` | `ReceivePaymentUseCase` (interface), `ReceivePaymentCommand` (record), `ReceivePaymentResult` (record) |
| `port/out/` | `PaymentRepository` (interface), `PaymentEventPublisher` (interface), `MerchantNotifier` (interface) |
| `service/` | `ReceivePaymentService` (implementa UseCase, usa ports, **sem @Service**) |

### 4.3 Adapter In (`modules/payments/adapter/in/`)

| Subpasta | Conteúdo | Tech permitida |
|----------|----------|----------------|
| `web/` | `PaymentWebhookController` (@RestController), DTOs (records), `ProviderXCommandMapper` (Mapper) | Spring MVC, Bean Validation, MapStruct |
| `camel/` | `ProviderAInboundRoute`, `ProviderBInboundRoute` (RouteBuilder), mappers Camel→Command (ACL) | Apache Camel, MapStruct |

**ACL obrigatório em camel**: `Message` → `ReceivePaymentCommand` via mapper dedicado. `Exchange` nunca vaza.

### 4.4 Adapter Out (`modules/payments/adapter/out/`)

| Subpasta | Conteúdo | Tech permitida |
|----------|----------|----------------|
| `persistence/` | `JpaPaymentRepositoryAdapter` (impl. `PaymentRepository`), `PaymentEntity` (@Entity), `SpringDataPaymentRepository` (interface), `PaymentPersistenceMapper` (Entity↔Domain) | JPA, Hibernate, MapStruct, Spring Data |
| `messaging/` | `CamelPaymentEventPublisherAdapter` (impl. `PaymentEventPublisher`), rotas Camel publicação | Apache Camel, Spring RabbitMQ |
| `http/` | `MerchantNotifierAdapter` (impl. `MerchantNotifier`), `NotifyMerchantCommandMapper` (ACL: Domain→Command) | Spring WebClient/RestTemplate, MapStruct |

**ACL obrigatório em http**: `Payment` → `NotifyMerchantCommand` via mapper. Domínio nunca vaza.

### 4.5 PaymentsConfig (`modules/payments/PaymentsConfig.java`)

```java
@Configuration
@RequiredArgsConstructor
public class PaymentsConfig {
    
    // Wiring INTERNO apenas
    @Bean PaymentRepository paymentRepository(SpringDataPaymentRepository spring, PaymentPersistenceMapper mapper) { ... }
    @Bean PaymentEventPublisher eventPublisher(ProducerTemplate camel) { ... }
    @Bean MerchantNotifier merchantNotifier(WebClient client, NotifyMerchantCommandMapper mapper) { ... }
    @Bean ReceivePaymentUseCase receivePaymentUseCase(PaymentRepository repo, PaymentEventPublisher pub, MerchantNotifier notifier, PaymentReviewPolicy policy, Clock clock) { ... }
    
    // Fakes para testes (opcional, profile test)
    @Bean @Profile("test") PaymentRepository inMemoryPaymentRepository() { ... }
    @Bean @Profile("test") PaymentEventPublisher recordingEventPublisher() { ... }
}
```

- **Não importa beans de outros módulos**
- **Não faz component-scan** — beans explícitos
- `PaymentHubConfig` (infra/config) faz `@Import(PaymentsConfig.class)`

---

## 5. Infra — Healthcheck cross-cutting

### 5.1 HealthController (`infra/health/HealthController.java`)

```java
@RestController
@RequestMapping("/health")
@RequiredArgsConstructor
public class HealthController {
    
    private final ApplicationStartup startup; // Spring Boot 3+ para uptime
    
    @GetMapping
    public ResponseEntity<HealthResponse> health() {
        var uptime = Duration.between(startup.getStartupTime(), Instant.now());
        return ResponseEntity.ok(new HealthResponse("UP", version(), uptime.toString()));
    }
    
    private String version() { /* lê do pom.xml / Manifest */ }
}
```

- **Package**: `com.v1.paymenthub.infra.health`
- **Não importa** `modules.*` (apenas `sharedkernel` se precisar de tipos)
- **Endpoint**: `GET /health` → HTTP 200, JSON `{ status, version, uptime }`
- **Sem autenticação** (conforme OQ-02 anterior: apenas liveness)
- **Não verifica PG/RabbitMQ** (apenas processo vivo) — ver OQ-05

### 5.2 PaymentHubConfig (`infra/config/PaymentHubConfig.java`)

```java
@Configuration
@Import({ PaymentsConfig.class /*, MerchantsConfig.class, ProvidersConfig.class */ })
@ComponentScan(basePackages = "com.v1.paymenthub.infra") // health, metrics, security
public class PaymentHubConfig {
    // Config global: security, metrics, openapi, etc.
}
```

---

## 6. Estratégia de migração (flat → modular)

### 6.1 Ordem de execução (T-01 a T-11 do implementation plan)

| Fase | Tarefas | Descrição |
|------|---------|-----------|
| **1. Estrutura base** | T-01, T-02 | Criar pastas `sharedkernel/`, `infra/`, `modules/payments/` com subpastas hexagonal |
| **2. Sharedkernel** | T-03 | Mover `Money`, `PaymentId`, enums, `DomainException`, `Payment`, `PaymentProcessedEvent` para sharedkernel; atualizar imports |
| **3. Domain payments** | T-04 | Mover `Payment` (específico), exceções, event, policy para `modules/payments/domain/`; remover imports de framework |
| **4. Application payments** | T-05 | Mover ports e service para `modules/payments/application/`; garantir imports apenas domain + sharedkernel |
| **5. Adapter In payments** | T-06 | Mover controllers/webhooks para `adapter.in.web/`, rotas Camel para `adapter.in.camel/`; implementar ACL nos mappers |
| **6. Adapter Out payments** | T-07 | Mover persistence, messaging, http para `adapter.out.*`; implementar ACL em http |
| **7. PaymentsConfig** | T-08 | Criar `PaymentsConfig` com wiring interno; remover `@ComponentScan` amplo |
| **8. Healthcheck** | T-09 | Mover `HealthController` para `infra/health/`; atualizar package; ajustar `PaymentHubConfig` |
| **9. Testes modulares** | T-10 | Reestruturar testes para `modules/payments/...` + `sharedkernel/.../test` + `infra/health/.../test`; criar `PaymentsArchitectureTest` + atualizar `HexagonalArchitectureTest` global |
| **10. Validação** | T-11 | `mvn clean compile` → `mvn test` → `mvn verify` (Testcontainers PG/RabbitMQ) → commit |

### 6.2 Cuidados durante migração

- **Commits pequenos e atômicos**: uma tarefa = um commit (ex: "refactor: move Money to sharedkernel")
- **Compilação a cada passo**: `mvn compile` deve passar antes de prosseguir
- **Imports**: usar IDE (IntelliJ "Move Refactoring") para atualizar imports automaticamente
- **Testes**: mover junto com código de produção; ajustar `@MockBean` → fakes onde necessário
- **ArchUnit**: rodar após cada fase de domain/application para pegar violações cedo

---

## 7. Testes — estratégia modular

### 7.1 Estrutura de testes (src/test/java/com/v1/paymenthub/)

```
src/test/
├── modules/
│   └── payments/
│       ├── domain/model/           PaymentTest, MoneyTest (se não for sharedkernel/test)
│       ├── application/service/    ReceivePaymentServiceTest (com fakes)
│       ├── adapter/
│       │   ├── in/
│       │   │   ├── web/            PaymentWebhookControllerTest (@WebMvcTest)
│       │   │   └── camel/          ProviderAInboundRouteIT (Testcontainers RabbitMQ)
│       │   └── out/
│       │       ├── persistence/    JpaPaymentRepositoryAdapterIT (Testcontainers PG)
│       │       ├── messaging/      CamelPaymentEventPublisherAdapterIT (Testcontainers RabbitMQ)
│       │       └── http/           MerchantNotifierAdapterIT (MockWebServer)
│       └── architecture/           PaymentsArchitectureTest.java (ArchUnit do módulo)
├── sharedkernel/
│   └── model/                      MoneyTest, PaymentIdTest (se decidido em OQ-03)
├── infra/
│   └── health/                     HealthControllerTest
└── architecture/
    └── HexagonalArchitectureTest.java  # Regras GLOBAIS: no module-to-module, sharedkernel isolado, infra só config acessa modules.domain
```

### 7.2 Regras de teste por camada (igual à demanda anterior, agora por módulo)

| Camada | Tipo | Ferramentas | Princípios |
|--------|------|-------------|------------|
| Domain | Unit (pure Java) | JUnit, AssertJ | Zero Spring, zero mocks, invariantes 100% |
| Application Service | Unit (fakes) | JUnit, AssertJ | Fakes em memória para ports out, Clock injetado |
| Adapter In (Web) | Unit (@WebMvcTest) | MockMvc, @MockBean UseCase | Testa tradução HTTP→Command, validação DTO |
| Adapter In (Camel) | Integration (IT) | Testcontainers RabbitMQ, ProducerTemplate | Testa unmarshal, mapping ACL, error handling, DLQ |
| Adapter Out (Persistence) | Integration (IT) | Testcontainers PG, Flyway | Testa mapper Entity↔Domain, queries, constraints |
| Adapter Out (Messaging) | Integration (IT) | Testcontainers RabbitMQ | Testa marshal, exchange/routing key, retry/DLQ |
| Adapter Out (HTTP/ACL) | Integration (IT) | MockWebServer (OkHttp) | Testa ACL mapping, timeout, retry, circuit breaker |
| Architecture | Unit (ArchUnit) | ArchUnit | Regras por módulo + globais, build failure se violado |

### 7.3 Contract Tests (futuro, módulos merchants/providers)

- Consumer-driven contracts (Pact/Spring Cloud Contract)
- `modules/payments/src/test/resources/contracts/notify-merchant.yml`
- Validado no CI do módulo consumidor e provedor

---

## 8. Dependências e integrações

### 8.1 Maven (pom.xml) — nenhuma nova dependência

Todas já existem no projeto:
- `spring-boot-starter-webmvc` — controllers web
- `spring-boot-starter-actuator` — health/metrics base (não usado para /health custom)
- `spring-boot-starter-validation` — Bean Validation
- `org.apache.camel:camel-spring-boot-starter` — rotas Camel
- `org.apache.camel:camel-rabbitmq-starter` — messaging
- `org.springframework.boot:spring-boot-starter-data-jpa` — persistence
- `org.mapstruct:mapstruct` — mappers
- `org.testcontainers:postgresql, rabbitmq` — testes integração
- `com.tngtech.archunit:archunit-junit5` — testes arquitetura

### 8.2 Integrações externas (inalteradas)

| Integração | Adapter | Porta |
|------------|---------|-------|
| PostgreSQL | `JpaPaymentRepositoryAdapter` | `PaymentRepository` |
| RabbitMQ (eventos) | `CamelPaymentEventPublisherAdapter` | `PaymentEventPublisher` |
| RabbitMQ (entrada) | `ProviderAInboundRoute`, `ProviderBInboundRoute` | `ReceivePaymentUseCase` |
| API Lojista | `MerchantNotifierAdapter` | `MerchantNotifier` |

---

## 9. Definition of Done

- [ ] Pastas `sharedkernel/`, `infra/`, `modules/payments/` criadas com subpastas hexagonal
- [ ] Sharedkernel populado: `Money`, `PaymentId`, `Payment`, `PaymentProcessedEvent`, enums, `DomainException`
- [ ] Módulo payments migrado 100%: domain, application, adapter.in, adapter.out, PaymentsConfig
- [ ] `domain` e `application` do payments **sem imports de framework** (ArchUnit confirma)
- [ ] **Zero imports entre módulos** (ArchUnit global confirma)
- [ ] Healthcheck em `infra/health/` respondendo `GET /health` → 200 + `{status, version, uptime}`
- [ ] Testes reestruturados para espelhar modular: `modules/payments/...`, `sharedkernel/.../test`, `infra/health/.../test`
- [ ] `PaymentsArchitectureTest` (por módulo) + `HexagonalArchitectureTest` (global) passando
- [ ] `mvn clean compile` → sucesso
- [ ] `mvn test` → testes unitários verdes
- [ ] `mvn verify` → testes integração (Testcontainers) + ArchUnit verdes
- [ ] Commit na branch `feat/ph10-modular-migration` com mensagem convencional

---

## 10. Riscos e considerações

| Risco | Mitigação |
|-------|-----------|
| **Quebra de compilação em massa** ao mover pacotes | Mover em pequenos passos (uma subpasta por commit); `mvn compile` a cada passo; usar refactoring da IDE |
| **Imports circulares** detectados tardiamente | Rodar ArchUnit após cada fase (domain → application → adapters) |
| **Testes quebrados** por mocks/fakes desatualizados | Mover testes **junto** com código de produção; ajustar `@MockBean` → fakes in-memory |
| **Sharedkernel vaza comportamento** (OQ-02) | Definir claramente: sharedkernel = apenas records/enums imutáveis; comportamento fica no domain do módulo |
| **Healthcheck não sobe** por component-scan faltando | `PaymentHubConfig` faz `@ComponentScan("com.v1.paymenthub.infra")` explícito |
| **Duplicação Payment/PaymentProcessedEvent** (sharedkernel + domain) | Documentar: sharedkernel = referência compartilhada (record); domain = pode estender com comportamento específico do módulo |
| **OQ-05**: healthcheck verifica PG/RabbitMQ? | Decisão: apenas liveness (processo vivo). Readiness separado se necessário no futuro. |

---

## 11. Open Questions — **RESOLVIDAS** (aprovadas no turtle_review)

| ID | Pergunta | Decisão | Justificativa |
|----|----------|---------|---------------|
| OQ-01 | Criar `modules/merchants/` e `modules/providers/` vazios agora? | **Sim** | Estrutura raiz pronta para futuros bounded contexts; pastas vazias com `package-info.java` |
| OQ-02 | `Payment` e `PaymentProcessedEvent` em sharedkernel: records imutáveis apenas ou com comportamento? | **Records imutáveis apenas** | Sharedkernel = apenas dados estáveis; comportamento de domínio fica no `modules/payments/domain/` |
| OQ-03 | `MoneyTest`/`PaymentIdTest` em `sharedkernel/test/` ou `modules/payments/domain/model/`? | **`sharedkernel/test/model/`** | São tipos do kernel; testes de value objects compartilhados pertencem ao kernel |
| OQ-04 | `PaymentHubConfig` usa `@Import(PaymentsConfig)` ou component-scan? | **`@Import(PaymentsConfig.class)`** | Explícito, declarativo, evita scans amplos; facilita adicionar módulos futuros |
| OQ-05 | Healthcheck verifica PG/RabbitMQ ou só liveness? | **Só liveness (processo vivo)** | Alinhado com demanda anterior (OQ-02); readiness separado se necessário no futuro |

> **Status**: Todas resolvidas → Tech spec finalizada → Aguardando aprovação humana (`turtle_review`) para avançar a `termite_plan`.