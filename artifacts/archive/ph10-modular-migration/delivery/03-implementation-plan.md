# Implementation Plan — PH-10: Migração para arquitetura modular

**Demanda:** DEM-002 (ph10-modular-migration)  
**Repositório:** `repos/payment-hub`  
**Branch:** `feat/ph10-modular-migration` (criada pelo Turtle)  
**Agente:** Termite  
**Base:** `02-tech-spec.md` aprovada em `turtle_review`  
**OQs resolvidas:** OQ-01 a OQ-05 (ver tech spec seção 11)

---

## Objetivo

Implementar a migração completa do Payment Hub da estrutura flat (`com.v1.paymenthub.*`) para monolito modular com três pilares: `sharedkernel/`, `infra/`, `modules/payments/`. Reestruturar testes para espelhar a organização modular. Garantir `mvn verify` verde com 0 violações ArchUnit.

---

## Tarefas de implementação (ordem de execução)

### T-01 — Criar estrutura base de pastas raiz

Criar a estrutura de diretórios (pacotes Java) sob `src/main/java/com/v1/paymenthub/`:

```
sharedkernel/
  model/
  enum/
  exception/
infra/
  health/
  metrics/
  security/
  config/
modules/
  payments/
    domain/
      model/
      exception/
      event/
      policy/
    application/
      port/in/
      port/out/
      service/
    adapter/
      in/
        web/
        camel/
      out/
        persistence/
        messaging/
        http/
  merchants/          # vazio (OQ-01: Sim)
  providers/          # vazio (OQ-01: Sim)
```

**Critério de aceitação:** Pastas existem no filesystem; `package-info.java` opcional em cada raiz de módulo vazio.

---

### T-02 — Popular sharedkernel/

Mover tipos técnicos compartilhados para `sharedkernel/`:

| Arquivo origem | Destino | Notas |
|----------------|---------|-------|
| `domain/model/Money.java` | `sharedkernel/model/Money.java` | Record imutável |
| `domain/model/PaymentId.java` | `sharedkernel/model/PaymentId.java` | Record imutável |
| `domain/model/Payment.java` | `sharedkernel/model/Payment.java` | **Record imutável** (OQ-02) |
| `domain/event/PaymentProcessedEvent.java` | `sharedkernel/model/PaymentProcessedEvent.java` | **Record imutável** (OQ-02) |
| `domain/enum/Currency.java` | `sharedkernel/enum/Currency.java` | Enum |
| `domain/enum/ProviderType.java` | `sharedkernel/enum/ProviderType.java` | Enum |
| `domain/enum/PaymentStatus.java` | `sharedkernel/enum/PaymentStatus.java` | Enum |
| `domain/exception/DomainException.java` | `sharedkernel/exception/DomainException.java` | Abstract base |

**Ações necessárias:**
- Atualizar `package` declarations em cada arquivo movido
- Atualizar **todos os imports** no projeto (usar IDE refactoring "Move")
- Verificar que `sharedkernel/` não importa `modules.*` nem `infra.*`

**Critério de aceitação:** `mvn compile` verde; sharedkernel isolado (ArchUnit).

---

### T-03 — Migrar domain do módulo payments

Mover classes de domínio específicas do payments para `modules/payments/domain/`:

| Origem | Destino | Notas |
|--------|---------|-------|
| `domain/model/Payment.java` | `modules/payments/domain/model/Payment.java` | **Manter no módulo** (pode ter comportamento específico); sharedkernel tem apenas record de referência |
| `domain/exception/IllegalPaymentTransitionException.java` | `modules/payments/domain/exception/` | Herda `sharedkernel.exception.DomainException` |
| `domain/exception/InvalidMoneyException.java` | `modules/payments/domain/exception/` | Herda `DomainException` |
| `domain/exception/InvalidPaymentException.java` | `modules/payments/domain/exception/` | Herda `DomainException` |
| `domain/event/PaymentProcessedEvent.java` | `modules/payments/domain/event/` | **Manter no módulo** (pode estender); sharedkernel tem record base |
| `domain/policy/PaymentReviewPolicy.java` | `modules/payments/domain/policy/` | Regras de negócio puras |
| `domain/model/Money.java` | **NÃO MOVER** — usa `sharedkernel.model.Money` | Import do sharedkernel |
| `domain/model/PaymentId.java` | **NÃO MOVER** — usa `sharedkernel.model.PaymentId` | Import do sharedkernel |
| `domain/model/PaymentStatus.java` | **NÃO MOVER** — usa `sharedkernel.enum.PaymentStatus` | Import do sharedkernel |

**Ações:**
- Atualizar packages e imports
- Remover quaisquer imports de framework (Spring, Jakarta, Camel, MapStruct, Lombok) — ArchUnit valida
- Garantir que `domain` só importa `sharedkernel` (read-only) e nada de `modules.*`, `infra.*`

**Critério de aceitação:** `mvn compile` verde; ArchUnit: domain puro, sem frameworks, sem imports cross-module.

---

### T-04 — Migrar application do módulo payments

Mover ports e services para `modules/payments/application/`:

| Origem | Destino |
|--------|---------|
| `application/port/in/ReceivePaymentCommand.java` | `modules/payments/application/port/in/` |
| `application/port/in/ReceivePaymentResult.java` | `modules/payments/application/port/in/` |
| `application/port/in/ReceivePaymentUseCase.java` | `modules/payments/application/port/in/` |
| `application/port/out/PaymentRepository.java` | `modules/payments/application/port/out/` |
| `application/port/out/PaymentEventPublisher.java` | `modules/payments/application/port/out/` |
| `application/port/out/MerchantNotifier.java` | `modules/payments/application/port/out/` (NOVO — interface para ACL http) |
| `application/service/ReceivePaymentService.java` | `modules/payments/application/service/` |

**Ações:**
- Atualizar packages e imports
- `ReceivePaymentService`: remover `@Service` se houver; manter constructor injection puro
- Garantir que `application` importa apenas: `domain` (mesmo módulo) + `sharedkernel` (read-only)
- **NÃO** importar `adapter.*`, `modules.*` (outros), `infra.*`, frameworks

**Critério de aceitação:** `mvn compile` verde; ArchUnit: application sem adapters, sem frameworks.

---

### T-05 — Migrar adapter.in do módulo payments

Mover adaptadores de entrada para `modules/payments/adapter/in/`:

| Origem | Destino | Notas |
|--------|---------|-------|
| `adapter/in/web/HealthController.java` | **NÃO** — vai para `infra/health/` (T-09) | |
| `adapter/in/web/PaymentWebhookController.java` | `modules/payments/adapter/in/web/` | NOVO — criar se não existe |
| `adapter/in/web/*DTO*.java` | `modules/payments/adapter/in/web/` | DTOs records + Bean Validation |
| `adapter/in/web/*CommandMapper.java` | `modules/payments/adapter/in/web/` | MapStruct: DTO → Command |
| `adapter/in/camel/ProviderAInboundRoute.java` | `modules/payments/adapter/in/camel/` | NOVO — criar se não existe |
| `adapter/in/camel/ProviderBInboundRoute.java` | `modules/payments/adapter/in/camel/` | NOVO — criar se não existe |
| `adapter/in/camel/*Mapper.java` | `modules/payments/adapter/in/camel/` | **ACL**: Camel Message → `ReceivePaymentCommand` |

**ACL obrigatório (OQ-05 related):**
- Mappers Camel dedicados: `ProviderAMessageToCommandMapper`, `ProviderBMessageToCommandMapper`
- `Exchange` do Camel **nunca** sai da classe da rota
- `routeId` explícito + error handling (retry/DLQ)

**Critério de aceitação:** `mvn compile` verde; adapter.in importa application + domain + sharedkernel + frameworks permitidos (Spring MVC, Camel, MapStruct).

---

### T-06 — Migrar adapter.out do módulo payments

Mover adaptadores de saída para `modules/payments/adapter/out/`:

#### 6.1 Persistence (`adapter/out/persistence/`)

| Origem | Destino |
|--------|---------|
| `adapter/out/repository/InMemoryPaymentRepository.java` | `modules/payments/adapter/out/persistence/` (renomear para `InMemoryPaymentRepository` — fake para testes) |
| **NOVO** `JpaPaymentRepositoryAdapter.java` | Implementa `PaymentRepository` |
| **NOVO** `PaymentEntity.java` | `@Entity` JPA |
| **NOVO** `SpringDataPaymentRepository.java` | Interface `extends JpaRepository` |
| **NOVO** `PaymentPersistenceMapper.java` | MapStruct: Entity ↔ Domain |

#### 6.2 Messaging (`adapter/out/messaging/`)

| Origem | Destino |
|--------|---------|
| `adapter/out/messaging/RecordingPaymentEventPublisher.java` | `modules/payments/adapter/out/messaging/` (fake para testes) |
| **NOVO** `CamelPaymentEventPublisherAdapter.java` | Implementa `PaymentEventPublisher` |
| **NOVO** Rotas Camel publicação | `PaymentEventPublishRoute.java` |

#### 6.3 HTTP / ACL (`adapter/out/http/`) — **NOVO**

| Arquivo | Responsabilidade |
|---------|------------------|
| `MerchantNotifierAdapter.java` | Implementa `MerchantNotifier` (port.out) |
| `NotifyMerchantCommandMapper.java` | **ACL**: `Payment` (domain) → `NotifyMerchantCommand` (record para API externa) |
| `NotifyMerchantCommand.java` | Record imutável — contrato da API do lojista |

**ACL obrigatório:**
- `NotifyMerchantCommandMapper` traduz **apenas** campos necessários para API externa
- Domain `Payment` **nunca** serializado diretamente para fora
- MapStruct ou mapper manual dedicado

**Critério de aceitação:** `mvn compile` verde; adapter.out importa application + domain + sharedkernel + frameworks (JPA, Camel, WebClient); **não** importa adapter.in.

---

### T-07 — Criar PaymentsConfig (wiring interno do módulo)

Criar `modules/payments/PaymentsConfig.java`:

```java
@Configuration
@RequiredArgsConstructor
public class PaymentsConfig {
    
    // Ports out → Adapters (produção)
    @Bean PaymentRepository paymentRepository(SpringDataPaymentRepository spring, PaymentPersistenceMapper mapper) { ... }
    @Bean PaymentEventPublisher eventPublisher(ProducerTemplate camel) { ... }
    @Bean MerchantNotifier merchantNotifier(WebClient client, NotifyMerchantCommandMapper mapper) { ... }
    
    // UseCase wiring
    @Bean ReceivePaymentUseCase receivePaymentUseCase(
            PaymentRepository repo,
            PaymentEventPublisher pub,
            MerchantNotifier notifier,
            PaymentReviewPolicy policy,
            Clock clock) {
        return new ReceivePaymentService(repo, pub, notifier, policy, clock);
    }
    
    // Fakes para testes (profile test)
    @Bean @Profile("test") PaymentRepository inMemoryPaymentRepository() { return new InMemoryPaymentRepository(); }
    @Bean @Profile("test") PaymentEventPublisher recordingEventPublisher() { return new RecordingPaymentEventPublisher(); }
    @Bean @Profile("test") MerchantNotifier recordingMerchantNotifier() { return new RecordingMerchantNotifier(); }
}
```

**Regras:**
- **Apenas** wiring interno do módulo payments
- **Não** importa beans de outros módulos
- **Não** usa `@ComponentScan` amplo
- Beans explícitos, constructor injection

**Critério de aceitação:** Aplicação sobe com `@Import(PaymentsConfig.class)`; `mvn test` verde.

---

### T-08 — Criar módulos vazios merchants e providers (OQ-01)

Criar estrutura mínima em `modules/merchants/` e `modules/providers/`:

```
modules/
  merchants/
    domain/
    application/
    adapter/
    MerchantsConfig.java  # @Configuration vazio por enquanto
  providers/
    domain/
    application/
    adapter/
    ProvidersConfig.java  # @Configuration vazio por enquanto
```

Cada um com `package-info.java` explicando: "Módulo vazio — aguardando implementação futura".

**Critério de aceitação:** Pastas existem; `mvn compile` verde; ArchUnit não falha (módulos vazios não violam regras).

---

### T-09 — Migrar HealthController para infra/health/

Mover healthcheck cross-cutting:

| Origem | Destino |
|--------|---------|
| `adapter/in/web/HealthController.java` | `infra/health/HealthController.java` |

**Alterações no HealthController:**
- Package: `com.v1.paymenthub.infra.health`
- Remover dependências de `modules.*` (apenas `sharedkernel` se necessário)
- Manter endpoint `GET /health` → HTTP 200 + `{status: "UP", version, uptime}`
- Uptime via `ApplicationStartup` (Spring Boot 3+) ou `Instant` capturado no startup
- Versão lida do `pom.xml` / `MANIFEST.MF`

**Critério de aceitação:** `GET /health` retorna 200 com campos esperados; `infra/health` não importa `modules.*`.

---

### T-10 — Criar/atualizar PaymentHubConfig (infra/config)

Criar `infra/config/PaymentHubConfig.java`:

```java
@Configuration
@Import({ PaymentsConfig.class, MerchantsConfig.class, ProvidersConfig.class })
@ComponentScan(basePackages = "com.v1.paymenthub.infra") // health, metrics, security
public class PaymentHubConfig {
    // Config global: Security, OpenAPI, Metrics, etc.
    // NÃO faz wiring de domínio — delega para <Modulo>Config
}
```

**Alterar `PaymenthubApplication.java`:**
- Garantir `@SpringBootApplication` faz component-scan da raiz (`com.v1.paymenthub`)
- Remover `@ComponentScan` específicos antigos se houver

**Critério de aceitação:** Aplicação sobe; todos os módulos wired; healthcheck responde.

---

### T-11 — Reestruturar testes para arquitetura modular

#### 11.1 Testes do módulo payments (`modules/payments/...`)

Mover testes existentes para espelhar `src/main`:

| Teste origem | Destino | Tipo |
|--------------|---------|------|
| `domain/model/MoneyTest.java` | **sharedkernel/test/model/** (OQ-03) | Unit |
| `domain/model/PaymentTest.java` | `modules/payments/domain/model/` | Unit |
| `application/service/ReceivePaymentServiceTest.java` | `modules/payments/application/service/` | Unit (fakes) |
| `adapter/in/web/HealthControllerTest.java` | **infra/health/** (T-11.3) | Unit |
| `adapter/in/web/PaymentWebhookControllerTest.java` | `modules/payments/adapter/in/web/` | @WebMvcTest |
| `adapter/in/camel/ProviderAInboundRouteIT.java` | `modules/payments/adapter/in/camel/` | IT (Testcontainers) |
| `adapter/out/persistence/JpaPaymentRepositoryAdapterIT.java` | `modules/payments/adapter/out/persistence/` | IT (Testcontainers PG) |
| `adapter/out/messaging/CamelPaymentEventPublisherAdapterIT.java` | `modules/payments/adapter/out/messaging/` | IT (Testcontainers RabbitMQ) |
| `adapter/out/http/MerchantNotifierAdapterIT.java` | `modules/payments/adapter/out/http/` | IT (MockWebServer) |
| `architecture/HexagonalArchitectureTest.java` | **architecture/** (global) + `modules/payments/architecture/PaymentsArchitectureTest.java` | ArchUnit |

#### 11.2 Testes do sharedkernel (`sharedkernel/test/`)

Criar `sharedkernel/test/model/` com:
- `MoneyTest.java` (movido de domain/model)
- `PaymentIdTest.java` (novo)
- `PaymentTest.java` (record do kernel)
- `PaymentProcessedEventTest.java` (record do kernel)

#### 11.3 Testes do infra/health (`infra/health/`)

Mover `HealthControllerTest.java` para `infra/health/HealthControllerTest.java`.

#### 11.4 Testes de arquitetura

**Global:** `architecture/HexagonalArchitectureTest.java` — regras:
- No module-to-module imports
- Sharedkernel isolado (não importa modules.*, infra.*)
- Infra só config acessa modules.domain

**Por módulo:** `modules/payments/architecture/PaymentsArchitectureTest.java` — regras:
- Domain puro (sem frameworks, sem adapter, sem modules.*)
- Application sem adapter
- Adapter.in não importa adapter.out

**Critério de aceitação:** `mvn verify` verde (0 violações ArchUnit); todos os testes unitários e IT passando.

---

### T-12 — Validação completa e commit

Executar pipeline completa:

```bash
# 1. Compilação limpa
mvn clean compile

# 2. Testes unitários (rápidos, sem containers)
mvn test

# 3. Testes integração + ArchUnit (Testcontainers PG + RabbitMQ)
mvn verify

# 4. Verificar healthcheck manualmente
curl -s http://localhost:8080/health | jq .
# Esperado: {"status":"UP","version":"0.0.1-SNAPSHOT","uptime":"PT..."}

# 5. Commit na branch
git add -A
git commit -m "feat(ph10): migrar para arquitetura modular (sharedkernel, infra, modules/payments)

- sharedkernel: Money, PaymentId, Payment, PaymentProcessedEvent, enums, DomainException
- infra: health, metrics, security, config (PaymentHubConfig com @Import)
- modules/payments: domain, application, adapter.in (web+camel+ACL), adapter.out (persistence+messaging+http+ACL), PaymentsConfig
- modules/merchants, modules/providers: estrutura vazia pronta
- Testes reestruturados por módulo + ArchUnit global/por módulo
- Healthcheck em infra/health (GET /health liveness only)
"
git push origin feat/ph10-modular-migration
```

**Critério de aceitação (Definition of Done):**
- [ ] `mvn clean compile` → BUILD SUCCESS
- [ ] `mvn test` → 0 falhas (unitários)
- [ ] `mvn verify` → 0 falhas (IT + ArchUnit)
- [ ] `GET /health` → HTTP 200 + `{status, version, uptime}`
- [ ] 0 violações ArchUnit (global + por módulo)
- [ ] Commit na branch `feat/ph10-modular-migration` com mensagem convencional
- [ ] Branch pushada para origin

---

## Ordem de execução resumida

```
T-01 → T-02 → T-03 → T-04 → T-05 → T-06 → T-07 → T-08 → T-09 → T-10 → T-11 → T-12
```

### Paralelização possível (após T-04)
- T-05 (adapter.in) e T-06 (adapter.out) podem ser feitos em paralelo
- T-07 (PaymentsConfig) depende de T-05 e T-06
- T-09 (health) e T-10 (PaymentHubConfig) podem ser feitos em paralelo após T-02
- T-11 (testes) deve vir após código de produção correspondente

---

## Notas importantes

- **Commits atômicos**: Uma task = um commit (ex: "refactor: move Money to sharedkernel")
- **ArchUnit a cada fase**: Rodar `mvn test -Dtest=*ArchitectureTest` após T-03, T-04, T-05, T-06
- **Testes movem junto**: Não deixar testes para depois — mover junto com código de produção
- **Fakes vs Mocks**: Core (domain/application) usa **fakes em memória**; adapters usam **mocks** (@WebMvcTest) ou **Testcontainers** (IT)
- **Nenhuma nova dependência Maven**: Tudo já está no pom.xml
- **OQs já resolvidas**: Seguir decisões da tech spec seção 11

---

## Próximo passo após T-12

1. Humano aprova `termite_verify` (gate)
2. Termite roda `graphify` no repo alterado
3. Humano confirma graphify → `done` → `archived`