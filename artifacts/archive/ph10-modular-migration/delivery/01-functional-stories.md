# PH-10: Migração para arquitetura modular (modules/, infra/, sharedkernel/)

Migrar todo o código-fonte do Payment Hub da estrutura flat atual (`com.v1.paymenthub.*`) para a arquitetura de **monolito modular** com isolamento estrito por bounded context: `modules/payments/`, `infra/` (cross-cutting: health, metrics, security, config global) e `sharedkernel/` (tipos técnicos mínimos compartilhados entre módulos). Reestruturar testes para espelhar a nova organização modular, incluindo testes de arquitetura ArchUnit por módulo.

## Business rules

| ID | Rule | Rationale | Source |
|---|---|---|---|
| BR-01 | O código deve ser organizado em `modules/<modulo>/` seguindo hexagonal interno (domain, application, adapter.in, adapter.out, <Modulo>Config). | Isolamento de bounded context; cada módulo é um hexágono independente. | demand |
| BR-02 | `infra/` contém apenas preocupações cross-cutting (health, metrics, security, config global) — **não são módulos**, não têm domain/application/adapter. | Health, metrics, security são transversais; não pertencem a nenhum bounded context. | demand |
| BR-03 | `sharedkernel/` contém **apenas** tipos técnicos mínimos compartilhados entre módulos (Money, PaymentId, Currency, ProviderType, PaymentStatus, DomainException, Payment, PaymentProcessedEvent). | Shared kernel mínimo evita acoplamento; apenas tipos estáveis e imutáveis. | demand |
| BR-04 | **Nenhum módulo importa outro módulo** (`modules.A.*` nunca importa `modules.B.*`). Comunicação só via Ports + ACL + Domain Events. | Isolamento de modelos; evolução independente; testabilidade. | demand |
| BR-05 | Anti-Corruption Layer (ACL) obrigatório em toda fronteira de módulo (adapters.out.http, adapters.in.camel consumo). | Cada módulo é dono do seu modelo; nunca vaza domínio para fora. | demand |
| BR-06 | `domain` e `application` de **qualquer módulo** não importam frameworks (Spring, Jakarta, Apache Camel, MapStruct, Lombok). | Preserva o núcleo de negócio independente de tecnologia. | demand |
| BR-07 | Healthcheck (`GET /health`) deve ficar em `infra/health/` — não em nenhum módulo. | Health é cross-cutting; infra não importa modules.* (exceto config). | demand |
| BR-08 | Testes devem espelhar a estrutura modular: `modules/<modulo>/...` + `architecture/<Modulo>ArchitectureTest.java` + globals em `architecture/`. | Consistência entre main e test; ArchUnit por módulo + global. | demand |
| BR-09 | Pacote Java deve refletir o caminho da pasta (ex: `com.v1.paymenthub.modules.payments.domain.model`). | Consistência entre estrutura de pastas e nomes de pacote. | demand |
| BR-10 | A migração deve preservar comportamento: todos os testes existentes devem passar após a migração. | Garantir que não há regressão funcional. | demand |

## Epics and stories

### EP-01 Criar estrutura base modular (infra/, sharedkernel/, modules/)

Criar a estrutura de pastas raiz da arquitetura modular e os pacotes base compartilhados.

#### ST-01 Criar pastas raiz `infra/`, `sharedkernel/`, `modules/payments/`

- As a desenvolvedor
- I want as pastas raiz da arquitetura modular existam
- So that a migração do código possa ocorrer de forma organizada

**Functional tasks**
- FT-01 Criar `src/main/java/com/v1/paymenthub/infra/health/`, `infra/metrics/`, `infra/security/`, `infra/config/`
- FT-02 Criar `src/main/java/com/v1/paymenthub/sharedkernel/model/`, `sharedkernel/enum/`, `sharedkernel/exception/`
- FT-03 Criar `src/main/java/com/v1/paymenthub/modules/payments/` com subpastas hexagonal internas

**Acceptance criteria**

```gherkin
@AC-01 @BR-01 @BR-02 @BR-03 @BR-09
Scenario: Estrutura raiz modular criada
  Given o projeto Payment Hub
  When a estrutura de pastas é inspecionada
  Then existem infra/health/, infra/metrics/, infra/security/, infra/config/
  E existem sharedkernel/model/, sharedkernel/enum/, sharedkernel/exception/
  E existe modules/payments/ com domain/, application/, adapter.in/, adapter.out/, <Modulo>Config
  E os pacotes Java refletem os caminhos das pastas
```

#### ST-02 Mover tipos para sharedkernel/

- As a desenvolvedor
- I want os tipos técnicos compartilhados estejam em sharedkernel/
- So that módulos possam depender apenas do sharedkernel sem acoplamento

**Functional tasks**
- FT-04 Mover `Money`, `PaymentId` para `sharedkernel/model/`
- FT-05 Mover `Currency`, `ProviderType`, `PaymentStatus` para `sharedkernel/enum/`
- FT-06 Mover `DomainException` para `sharedkernel/exception/`
- FT-07 Mover `Payment`, `PaymentProcessedEvent` para `sharedkernel/model/` (entidades compartilhadas)
- FT-08 Atualizar imports em todo o projeto para apontar para sharedkernel

**Acceptance criteria**

```gherkin
@AC-02 @BR-03 @BR-09
Scenario: Sharedkernel populado com tipos compartilhados
  Given a estrutura sharedkernel/
  When inspecionadas as subpastas
  Then sharedkernel/model/ contém Money, PaymentId, Payment, PaymentProcessedEvent
  E sharedkernel/enum/ contém Currency, ProviderType, PaymentStatus
  E sharedkernel/exception/ contém DomainException
  E nenhum módulo importa tipos de outro módulo (apenas sharedkernel)
  E sharedkernel não importa modules.* nem infra.*
```

### EP-02 Migrar módulo payments para modules/payments/

Mover todo o código do bounded context "payments" da estrutura flat para `modules/payments/` mantendo a arquitetura hexagonal interna.

#### ST-03 Migrar domain do payments

- As a desenvolvedor
- I want as classes de domínio do payments estejam em modules/payments/domain/
- So that o domínio esteja isolado no seu módulo

**Functional tasks**
- FT-09 Mover entidades/value objects para `modules/payments/domain/model/` (Payment, Money, PaymentId, PaymentStatus) — **NOTA**: Money, PaymentId, PaymentStatus também em sharedkernel; Payment fica apenas no módulo
- FT-10 Mover exceções para `modules/payments/domain/exception/` (IllegalPaymentTransitionException, InvalidMoneyException, InvalidPaymentException) — DomainException vai para sharedkernel
- FT-11 Mover eventos para `modules/payments/domain/event/` (PaymentProcessedEvent) — **NOTA**: também em sharedkernel
- FT-12 Mover políticas para `modules/payments/domain/policy/` (PaymentReviewPolicy)
- FT-13 Garantir que domain não importa frameworks nem outros módulos

**Acceptance criteria**

```gherkin
@AC-03 @BR-01 @BR-06 @BR-09
Scenario: Domain do payments migrado e isolado
  Given modules/payments/domain/
  When inspecionadas as subpastas
  Then existem model/, exception/, event/, policy/
  E model/ contém Payment (apenas), exception/ contém exceções específicas do payments
  E event/ contém PaymentProcessedEvent, policy/ contém PaymentReviewPolicy
  E ArchUnit confirma: domain não importa Spring, Jakarta, Camel, MapStruct, Lombok
  E domain não importa modules.* nem infra.* (apenas sharedkernel read-only)
```

#### ST-04 Migrar application do payments

- As a desenvolvedor
- I want as portas e serviços do payments estejam em modules/payments/application/
- So that a camada de aplicação esteja isolada no seu módulo

**Functional tasks**
- FT-14 Mover portas de entrada para `modules/payments/application/port/in/` (ReceivePaymentCommand, ReceivePaymentResult, ReceivePaymentUseCase)
- FT-15 Mover portas de saída para `modules/payments/application/port/out/` (PaymentRepository, PaymentEventPublisher, MerchantNotifier)
- FT-16 Mover serviços para `modules/payments/application/service/` (ReceivePaymentService)
- FT-17 Garantir que application importa apenas domain (do mesmo módulo) e sharedkernel

**Acceptance criteria**

```gherkin
@AC-04 @BR-01 @BR-06 @BR-09
Scenario: Application do payments migrado e isolado
  Given modules/payments/application/
  When inspecionadas as subpastas
  Then existem port/in/, port/out/, service/
  E port/in/ contém ReceivePaymentUseCase, Command, Result
  E port/out/ contém PaymentRepository, PaymentEventPublisher, MerchantNotifier
  E service/ contém ReceivePaymentService
  E ArchUnit confirma: application não importa adapter.*, frameworks
  E application não importa modules.* (exceto próprio domain) nem infra.* (apenas sharedkernel read-only)
```

#### ST-05 Migrar adapter.in do payments

- As a desenvolvedor
- I want os adaptadores de entrada do payments estejam em modules/payments/adapter.in/
- So that a entrada HTTP/Camel esteja isolada no módulo

**Functional tasks**
- FT-18 Mover controllers/webhooks para `modules/payments/adapter/in/web/` (PaymentWebhookController, DTOs, mappers)
- FT-19 Mover rotas Camel de entrada para `modules/payments/adapter/in/camel/` (ProviderAInboundRoute, ProviderBInboundRoute, mappers)
- FT-20 Garantir ACL nos mappers Camel (Event/Message → Command)

**Acceptance criteria**

```gherkin
@AC-05 @BR-01 @BR-05 @BR-09
Scenario: Adapter.in do payments migrado com ACL
  Given modules/payments/adapter/in/
  When inspecionadas as subpastas
  Then existem web/ e camel/
  E web/ contém PaymentWebhookController, DTOs, ProviderXCommandMapper
  E camel/ contém ProviderAInboundRoute, ProviderBInboundRoute, mappers
  E mappers Camel implementam ACL (Message → ReceivePaymentCommand)
  E adapter.in não importa adapter.out nem modules.* (exceto próprio application/domain)
```

#### ST-06 Migrar adapter.out do payments

- As a desenvolvedor
- I want os adaptadores de saída do payments estejam em modules/payments/adapter.out/
- So that a persistência, messaging e HTTP estejam isolados no módulo

**Functional tasks**
- FT-21 Mover persistência para `modules/payments/adapter/out/persistence/` (JpaPaymentRepositoryAdapter, PaymentEntity, SpringDataPaymentRepository, PaymentPersistenceMapper)
- FT-22 Mover messaging para `modules/payments/adapter/out/messaging/` (CamelPaymentEventPublisherAdapter, rotas de publicação)
- FT-23 Mover HTTP (ACL) para `modules/payments/adapter/out/http/` (MerchantNotifierAdapter, NotifyMerchantCommandMapper)
- FT-24 Garantir ACL em adapters.out.http (Domain → NotifyMerchantCommand)

**Acceptance criteria**

```gherkin
@AC-06 @BR-01 @BR-05 @BR-09
Scenario: Adapter.out do payments migrado com ACL
  Given modules/payments/adapter/out/
  When inspecionadas as subpastas
  Then existem persistence/, messaging/, http/
  E persistence/ contém JpaPaymentRepositoryAdapter, PaymentEntity, mapper
  E messaging/ contém CamelPaymentEventPublisherAdapter, rotas
  E http/ contém MerchantNotifierAdapter, NotifyMerchantCommandMapper (ACL)
  E adapter.out não importa adapter.in nem modules.* (exceto próprio application/domain)
```

#### ST-07 Criar PaymentsConfig (wiring do módulo)

- As a desenvolvedor
- I want o wiring interno do módulo payments em PaymentsConfig
- So that o módulo seja auto-contido e PaymentHubConfig apenas importe

**Functional tasks**
- FT-25 Criar `modules/payments/PaymentsConfig.java` com @Configuration
- FT-26 Registrar beans: ReceivePaymentService, adapters, fakes para testes
- FT-27 Garantir que PaymentsConfig NÃO importa beans de outros módulos

**Acceptance criteria**

```gherkin
@AC-07 @BR-01 @BR-09
Scenario: PaymentsConfig faz wiring interno do módulo
  Given modules/payments/PaymentsConfig.java
  When a aplicação inicia
  Then PaymentsConfig expõe ReceivePaymentUseCase, PaymentRepository, PaymentEventPublisher, MerchantNotifier como beans
  E PaymentsConfig não referencia modules.* (exceto próprio) nem infra.*
  E PaymentHubConfig (infra/config) faz @Import(PaymentsConfig.class)
```

### EP-03 Migrar healthcheck para infra/health/

Mover o endpoint de healthcheck da estrutura flat para `infra/health/` como preocupação cross-cutting.

#### ST-08 Migrar HealthController para infra/health/

- As a operador de sistemas
- I want o healthcheck em infra/health/
- So that ele seja cross-cutting e não pertença a nenhum módulo

**Functional tasks**
- FT-28 Mover `HealthController` de `adapter.in.web` para `infra/health/HealthController.java`
- FT-29 Atualizar package para `com.v1.paymenthub.infra.health`
- FT-30 Garantir que infra/health não importa modules.* (apenas sharedkernel se necessário)
- FT-31 Manter endpoint `GET /health` retornando status, version, uptime

**Acceptance criteria**

```gherkin
@AC-08 @BR-02 @BR-07 @BR-09
Scenario: Healthcheck em infra/health
  Given infra/health/HealthController.java
  When GET /health é chamado
  Then retorna HTTP 200 com status=UP, version, uptime
  E HealthController está em infra.health package
  E infra/health não importa modules.* nem adapter.*
  E PaymentHubConfig (infra/config) faz component-scan de infra.health
```

### EP-04 Reestruturar testes para arquitetura modular

Reorganizar todos os testes para espelhar a nova estrutura modular, incluindo testes de arquitetura ArchUnit por módulo.

#### ST-09 Reestruturar testes do módulo payments

- As a desenvolvedor
- I want os testes do payments em modules/payments/... espelhando main
- So that a estrutura de testes seja consistente com a produção modular

**Functional tasks**
- FT-32 Mover testes de domain para `modules/payments/domain/model/` (PaymentTest, MoneyTest — MoneyTest pode ir para sharedkernel/test/model/)
- FT-33 Mover testes de application/service para `modules/payments/application/service/` (ReceivePaymentServiceTest)
- FT-34 Mover testes de adapter.in/web para `modules/payments/adapter/in/web/` (PaymentWebhookControllerTest)
- FT-35 Mover testes de adapter.in/camel para `modules/payments/adapter/in/camel/` (ProviderAInboundRouteIT)
- FT-36 Mover testes de adapter.out/persistence para `modules/payments/adapter/out/persistence/` (JpaPaymentRepositoryAdapterIT)
- FT-37 Mover testes de adapter.out/messaging para `modules/payments/adapter/out/messaging/` (CamelPaymentEventPublisherAdapterIT)
- FT-38 Mover testes de adapter.out/http para `modules/payments/adapter/out/http/` (MerchantNotifierAdapterIT)
- FT-39 Criar `modules/payments/architecture/PaymentsArchitectureTest.java` com regras ArchUnit do módulo

**Acceptance criteria**

```gherkin
@AC-09 @BR-08 @BR-09
Scenario: Testes do payments espelham estrutura modular
  Given src/test/java/com/v1/paymenthub/modules/payments/
  When inspecionadas as subpastas
  Then existem domain/model/, application/service/, adapter/in/web/, adapter/in/camel/
  E adapter/out/persistence/, adapter/out/messaging/, adapter/out/http/
  E architecture/PaymentsArchitectureTest.java com regras: domain puro, application sem adapter, adapters não cross-dependem
  E todos os testes passam (mvn test verde)
```

#### ST-10 Reestruturar testes de arquitetura global e sharedkernel/infra

- As a desenvolvedor
- I want testes ArchUnit globais validem regras entre módulos, sharedkernel e infra
- So that o isolamento modular seja garantido em build

**Functional tasks**
- FT-40 Atualizar `architecture/HexagonalArchitectureTest.java` (global) com regras: no module-to-module, sharedkernel isolado, infra só config acessa modules.domain
- FT-41 Criar testes para sharedkernel (se aplicável) em `sharedkernel/.../test`
- FT-42 Criar testes para infra/health em `infra/health/.../test` (HealthControllerTest movido para lá)
- FT-43 Garantir `mvn verify` passa com 0 violações ArchUnit

**Acceptance criteria**

```gherkin
@AC-10 @BR-04 @BR-08 @BR-09
Scenario: Testes de arquitetura global validam isolamento modular
  Given architecture/HexagonalArchitectureTest.java
  When mvn verify é executado
  Then 0 violações ArchUnit
  E Regras validadas: modules.A.* não importa modules.B.*
  E sharedkernel não importa modules.* nem infra.*
  E infra.* só acessa modules.domain via infra.config (PaymentHubConfig)
  E HealthControllerTest em infra/health/ passa
```

### EP-05 Validação completa e build verde

Garantir que a migração completa compila, testes passam e não há regressão.

#### ST-11 Build completo e validação

- As a desenvolvedor
- I want mvn verify verde após migração
- So that a migração seja considerada completa sem regressão

**Functional tasks**
- FT-44 Executar `mvn clean compile` — sem erros de compilação
- FT-45 Executar `mvn test` — testes unitários verdes
- FT-46 Executar `mvn verify` — testes integração + ArchUnit verdes (Testcontainers para PG/RabbitMQ)
- FT-47 Verificar que healthcheck `GET /health` responde 200
- FT-48 Commit na branch `feat/ph10-modular-migration`

**Acceptance criteria**

```gherkin
@AC-11 @BR-10
Scenario: Build completo verde após migração modular
  Given o código migrado para arquitetura modular
  When mvn verify é executado
  Then BUILD SUCCESS
  E 0 erros de compilação
  E 0 falhas em testes unitários
  E 0 falhas em testes de integração (Testcontainers)
  E 0 violações ArchUnit
  E GET /health retorna 200 com status, version, uptime
  E commit existe na branch feat/ph10-modular-migration
```

## Use cases

### UC-01 Migrar código para arquitetura modular

- **Actor:** Desenvolvedor
- **Preconditions:** Código atual em estrutura flat (`com.v1.paymenthub.*`) com hexagonal por pacotes; testes passando
- **Postconditions:** Código em `modules/payments/`, `infra/`, `sharedkernel/`; testes reestruturados e passando; ArchUnit verde
- **Main flow:**
  1. Criar estrutura de pastas raiz (infra/, sharedkernel/, modules/payments/)
  2. Mover tipos compartilhados para sharedkernel/
  3. Migrar domain, application, adapter.in, adapter.out do payments para modules/payments/
  4. Criar PaymentsConfig
  5. Migrar HealthController para infra/health/
  6. Reestruturar testes para espelhar modular
  7. Atualizar testes ArchUnit globais
  8. Rodar mvn verify e corrigir falhas
- **Alternative flows:**
  - 2a. Se sharedkernel precisar de tipo não previsto, adicionar em sharedkernel/model/ ou sharedkernel/enum/
  - 3a. Se houver dependência circular detectada, refatorar para ACL ou mover para sharedkernel
- **Exceptions:**
  - E1. Compilação falha: corrigir imports e packages
  - E2. Teste falha: ajustar mocks/fakes para nova estrutura
  - E3. ArchUnit falha: remover import proibido
- **Related:** BR-01 a BR-10, ST-01 a ST-11

### UC-02 Verificar healthcheck cross-cutting

- **Actor:** Operador de sistemas / orquestrador
- **Preconditions:** Aplicação rodando com nova estrutura modular
- **Postconditions:** Healthcheck responde em `/health` sem autenticação
- **Main flow:**
  1. Chamador envia GET /health
  2. Infra/health controller processa
  3. Retorna HTTP 200 com status, version, uptime
- **Exceptions:**
  - E1. Aplicação não iniciou: orquestrador recebe timeout/connection refused
- **Related:** BR-02, BR-07, ST-08

## Traceability

| BR | AC | UC | ST |
|---|---|---|---|
| BR-01 | AC-01 | UC-01 | ST-01 |
| BR-01 | AC-03 | UC-01 | ST-03 |
| BR-01 | AC-04 | UC-01 | ST-04 |
| BR-01 | AC-05 | UC-01 | ST-05 |
| BR-01 | AC-06 | UC-01 | ST-06 |
| BR-01 | AC-07 | UC-01 | ST-07 |
| BR-02 | AC-01 | UC-01 | ST-01 |
| BR-02 | AC-08 | UC-02 | ST-08 |
| BR-03 | AC-02 | UC-01 | ST-02 |
| BR-04 | AC-10 | UC-01 | ST-10 |
| BR-05 | AC-05 | UC-01 | ST-05 |
| BR-05 | AC-06 | UC-01 | ST-06 |
| BR-06 | AC-03 | UC-01 | ST-03 |
| BR-06 | AC-04 | UC-01 | ST-04 |
| BR-07 | AC-08 | UC-02 | ST-08 |
| BR-08 | AC-09 | UC-01 | ST-09 |
| BR-08 | AC-10 | UC-01 | ST-10 |
| BR-09 | AC-01 | UC-01 | ST-01 |
| BR-09 | AC-02 | UC-01 | ST-02 |
| BR-09 | AC-03 | UC-01 | ST-03 |
| BR-09 | AC-04 | UC-01 | ST-04 |
| BR-09 | AC-05 | UC-01 | ST-05 |
| BR-09 | AC-06 | UC-01 | ST-06 |
| BR-09 | AC-07 | UC-01 | ST-07 |
| BR-09 | AC-08 | UC-01 | ST-08 |
| BR-09 | AC-09 | UC-01 | ST-09 |
| BR-09 | AC-10 | UC-01 | ST-10 |
| BR-10 | AC-11 | UC-01 | ST-11 |

## Open questions

| ID | Question | Related | Status |
|---|---|---|---|
| OQ-01 | O módulo `merchants` e `providers` devem ser criados (vazios) nesta demanda ou ficam para demandas futuras? | BR-01 | open |
| OQ-02 | `Payment` e `PaymentProcessedEvent` em sharedkernel: são apenas referências (records imutáveis) ou incluem comportamento? | BR-03 | open |
| OQ-03 | `MoneyTest` e `PaymentIdTest` vão para `sharedkernel/test/model/` ou ficam em `modules/payments/domain/model/`? | BR-08 | open |
| OQ-04 | O `PaymentHubConfig` (infra/config) deve fazer `@Import(PaymentsConfig.class)` ou usar component-scan? | BR-01 | open |
| OQ-05 | Healthcheck em infra/health deve verificar dependências externas (PG, RabbitMQ) ou apenas liveness do processo? | BR-07 | open |

### Respostas das Open Questions (pendentes — serão preenchidas na tiger_review)

| ID | Resposta |
|---|---|
| OQ-01 |  |
| OQ-02 |  |
| OQ-03 |  |
| OQ-04 |  |
| OQ-05 |  |