# Refatoração de estrutura de código e rota de healthcheck

Refatorar a organização do código-fonte do Payment Hub para seguir as convenções de arquitetura hexagonal (Ports & Adapters) definidas no workspace, garantindo inversão de dependência entre camadas, e, em seguida, expor uma rota de healthcheck que retorne o status da aplicação.

## Business rules

| ID | Rule | Rationale | Source |
|---|---|---|---|
| BR-01 | A estrutura de pacotes deve seguir a arquitetura hexagonal (domain, application, adapter.in, adapter.out, config). | Garante separação de responsabilidades e inversão de dependência. | demand |
| BR-02 | O core (domain e application) não pode importar frameworks (Spring, Jakarta, Apache Camel). | Preserva o núcleo de negócio independente de tecnologia. | demand |
| BR-03 | Deve existir uma rota de healthcheck que retorne o status da aplicação. | Permite monitoramento e verificações de disponibilidade. | demand |
| BR-04 | A rota de healthcheck deve retornar um código de status HTTP indicando se a aplicação está saudável. | Padroniza a resposta para consumidores externos e orquestradores. | demand |
| BR-05 | Classes de domínio (entidades, value objects) devem ficar em `domain/model/`. | Agrupar objetos de domínio em subpasta própria. | demand |
| BR-06 | Exceções de domínio devem ficar em `domain/exception/`. | Separar exceções de negócio dos demais artefatos de domínio. | demand |
| BR-07 | Eventos de domínio devem ficar em `domain/event/`. | Agrupar eventos de domínio em subpasta própria. | demand |
| BR-08 | Políticas de negócio devem ficar em `domain/policy/`. | Separar regras de política das demais classes de domínio. | demand |
| BR-09 | Portas de entrada (`port.in`) devem ficar em `application/port/in/`. | Agrupar contratos de entrada da aplicação. | demand |
| BR-10 | Portas de saída (`port.out`) devem ficar em `application/port/out/`. | Agrupar contratos de saída da aplicação. | demand |
| BR-11 | Serviços de aplicação devem ficar em `application/service/`. | Agrupar orquestradores de caso de uso. | demand |
| BR-12 | Controllers REST devem ficar em `adapter/in/controller/`. | Separar pontos de entrada HTTP dos demais adaptadores. | demand |
| BR-13 | Implementações de repositório devem ficar em `adapter/out/repository/`. | Agrupar persistência e acesso a dados. | demand |
| BR-14 | Implementações de publisher de evento devem ficar em `adapter/out/event/`. | Agrupar publicação de eventos. | demand |
| BR-15 | Classes de configuração Spring devem ficar em `config/`. | Centralizar wiring de beans. | demand |
| BR-16 | O pacote Java deve refletir o caminho da pasta (ex: `application.service`). | Consistência entre estrutura de pastas e nomes de pacote. | demand |
| BR-17 | A convenção se aplica a testes (espelhar estrutura de produção). | Manter consistência entre main e test. | demand |

## Epics and stories

### EP-01 Refatoração de estrutura de código

Reorganizar pacotes e dependências do código existente conforme as convenções do workspace.

#### ST-01 Reorganizar estrutura de pacotes

- As a desenvolvedor
- I want a estrutura de pacotes siga a arquitetura hexagonal definida no workspace
- So that o código esteja organizado por camadas com inversão de dependência

**Functional tasks**
- FT-01 Mover classes de domínio para o pacote `domain`
- FT-02 Mover portas e serviços de aplicação para o pacote `application`
- FT-03 Mover adaptadores de entrada para o pacote `adapter.in`
- FT-04 Mover adaptadores de saída para o pacote `adapter.out`
- FT-05 Mover configuração de wiring para o pacote `config`

**Acceptance criteria**

```gherkin
@AC-01 @BR-01
Scenario: Pacotes seguem a arquitetura hexagonal
  Given o código-fonte do repositório
  When a estrutura de pacotes é inspecionada
  Then existem os pacotes domain, application, adapter.in, adapter.out e config
```

```gherkin
@AC-02 @BR-02
Scenario: Core não importa frameworks
  Given as classes em domain e application
  When os imports são verificados
  Then nenhuma classe importa Spring, Jakarta ou Apache Camel
```

#### ST-02 Ajustar dependências entre camadas

- As a desenvolvedor
- I want as dependências entre camadas respeitem a inversão de dependência
- So that o core não conheça adaptadores nem frameworks

**Functional tasks**
- FT-06 Remover imports inadequados de adapters em domain e application
- FT-07 Definir interfaces de porta no core e implementá-las nos adaptadores

**Acceptance criteria**

```gherkin
@AC-03 @BR-01 @BR-02
Scenario: Dependências apontam para dentro
  Given as dependências entre pacotes
  When analisadas as regras de importação
  Then domain não depende de nenhum outro pacote interno
  E application depende apenas de domain
```

### EP-02 Rota de healthcheck

Expor um endpoint que informe o status da aplicação.

#### ST-03 Criar rota de healthcheck

- As a operador de sistemas
- I want consultar uma rota de healthcheck
- So que eu saiba se a aplicação está rodando e saudável

**Functional tasks**
- FT-08 Implementar endpoint `/health` que retorne status da aplicação
- FT-09 Retornar HTTP 200 quando a aplicação estiver saudável
- FT-09 Retornar corpo com informações de status (ex: aplicação, versão, timestamp)

**Acceptance criteria**

```gherkin
@AC-04 @BR-03 @BR-04
Scenario: Healthcheck retorna aplicação saudável
  Given a aplicação está em execução
  When o endpoint /health é chamado
  Then o status HTTP é 200
  E o corpo indica que a aplicação está saudável
```

```gherkin
@AC-05 @BR-03 @BR-04
Scenario: Healthcheck disponível sem autenticação
  Given a aplicação está em execução
  When o endpoint /health é chamado sem credenciais
  Then o status HTTP é 200
```

### EP-03 Ajuste de arquitetura de pastas para todos os pacotes

Organizar todos os arquivos Java do projeto em subpastas nomeadas por responsabilidade, conforme convenção definida em `knowledge/guides/backend/development-guide.md`. A regra se aplica a `domain`, `application`, `adapter.in`, `adapter.out`, `config` e aos respectivos testes.

#### ST-04 Organizar domain em subpastas por responsabilidade

- As a desenvolvedor
- I want as classes de domain estejam em subpastas por responsabilidade (model, exception, event, policy)
- So that o domínio esteja organizado e fácil de navegar

**Functional tasks**
- FT-10 Manter entidades e value objects em `domain/model/` (Money, PaymentId, Payment, PaymentStatus)
- FT-11 Manter exceções de domínio em `domain/exception/` (DomainException e filhas)
- FT-12 Manter eventos de domínio em `domain/event/` (PaymentProcessedEvent)
- FT-13 Manter políticas de negócio em `domain/policy/` (PaymentReviewPolicy)

**Acceptance criteria**

```gherkin
@AC-06 @BR-05 @BR-06 @BR-07 @BR-08 @BR-16
Scenario: Domain está organizado em subpastas por responsabilidade
  Given a estrutura de pastas de domain
  When inspecionadas as subpastas
  Then existem model/, exception/, event/ e policy/
  E os pacotes Java refletem os caminhos das pastas
```

#### ST-05 Organizar application em subpastas por responsabilidade

- As a desenvolvedor
- I want as classes de application estejam em subpastas por responsabilidade (port/in, port/out, service)
- So that a camada de aplicação esteja organizada por tipo de artefato

**Functional tasks**
- FT-14 Manter portas de entrada em `application/port/in/`
- FT-15 Manter portas de saída em `application/port/out/`
- FT-16 Manter serviços de aplicação em `application/service/`

**Acceptance criteria**

```gherkin
@AC-07 @BR-09 @BR-10 @BR-11 @BR-16
Scenario: Application está organizado em subpastas por responsabilidade
  Given a estrutura de pastas de application
  When inspecionadas as subpastas
  Then existem port/in/, port/out/ e service/
  E os pacotes Java refletem os caminhos das pastas
```

#### ST-06 Organizar adapter.in em subpastas por responsabilidade

- As a desenvolvedor
- I want os adaptadores de entrada estejam em subpastas por responsabilidade (controller)
- So that controllers estejam isolados de outros tipos de entrada

**Functional tasks**
- FT-17 Manter controllers em `adapter/in/controller/`

**Acceptance criteria**

```gherkin
@AC-08 @BR-12 @BR-16
Scenario: Adapter.in está organizado em subpastas por responsabilidade
  Given a estrutura de pastas de adapter.in
  When inspecionadas as subpastas
  Then existe controller/
  E os pacotes Java refletem os caminhos das pastas
```

#### ST-07 Organizar adapter.out em subpastas por responsabilidade

- As a desenvolvedor
- I want os adaptadores de saída estejam em subpastas por responsabilidade (repository, event)
- So that repositories e event publishers estejam isolados

**Functional tasks**
- FT-18 Manter repositories em `adapter/out/repository/`
- FT-19 Manter event publishers em `adapter/out/event/`

**Acceptance criteria**

```gherkin
@AC-09 @BR-13 @BR-14 @BR-16
Scenario: Adapter.out está organizado em subpastas por responsabilidade
  Given a estrutura de pastas de adapter.out
  When inspecionadas as subpastas
  Then existem repository/ e event/
  E os pacotes Java refletem os caminhos das pastas
```

#### ST-08 Organizar config e classe de raiz

- As a desenvolvedor
- I want as classes de configuração estejam em config/ e as demais classes de raiz estejam no pacote base
- So that o wiring Spring esteja centralizado e as classes de aplicação fiquem visíveis

**Functional tasks**
- FT-20 Manter AppConfig em `config/`
- FT-21 Manter PaymenthubApplication na raiz do pacote base

**Acceptance criteria**

```gherkin
@AC-10 @BR-15 @BR-16
Scenario: Config e classes de raiz estão no lugar correto
  Given a estrutura de pastas do projeto
  When inspecionados config/ e o pacote base
  Then AppConfig está em config/
  E PaymenthubApplication está na raiz do pacote com.v1.paymenthub
```

#### ST-09 Organizar testes espelhando a produção

- As a desenvolvedor
- I want os testes estejam em subpastas que espelham a estrutura de produção
- So que testes e produção sejam consistentes

**Functional tasks**
- FT-22 Manter testes de controller em `adapter/in/controller/`
- FT-23 Manter testes de service em `application/service/`
- FT-24 Manter testes de domain model em `domain/model/`
- FT-25 Manter fakes em `support/`
- FT-26 Manter testes de arquitetura em `architecture/`
- FT-27 Manter classes de teste de raiz no pacote base de teste

**Acceptance criteria**

```gherkin
@AC-11 @BR-17 @BR-16
Scenario: Testes espelham a estrutura de produção
  Given a estrutura de pastas de teste
  When inspecionadas as subpastas de teste
  Then existem adapter/in/controller/, application/service/, domain/model/, support/ e architecture/
  E os pacotes de teste refletem os caminhos das pastas
```

## Use cases

### UC-01 Verificar status da aplicação

- **Actor:** Operador de sistemas / orquestrador de container
- **Preconditions:** A aplicação está em execução.
- **Postconditions:** O status da aplicação é retornado ao chamador.
- **Main flow:**
  1. O chamador envia uma requisição GET para `/health`.
  2. O sistema verifica se está saudável.
  3. O sistema retorna HTTP 200 com o status da aplicação.
- **Alternative flows:**
  - 2a. Se houver falha interna, o sistema retorna HTTP 503.
- **Exceptions:**
  - E1. Endpoint inexistente: o sistema retorna HTTP 404.
- **Related:** BR-03, BR-04, ST-03

### UC-02 Manter consistência de pastas em todo o projeto

- **Actor:** Desenvolvedor
- **Preconditions:** O projeto tem pacotes domain, application, adapter.in, adapter.out e config criados.
- **Postconditions:** Cada classe Java (main e test) está na subpasta correta conforme sua responsabilidade.
- **Main flow:**
  1. O desenvolvedor identifica cada classe Java no projeto.
  2. Verifica se a classe está na subpasta correta conforme sua responsabilidade.
  3. Move a classe para a subpasta correta, se necessário.
  4. Atualiza declarações de package e imports.
  5. Compila e testa para validar.
- **Alternative flows:**
  - 2a. Se não houver subpasta definida para o tipo de classe, cria-se uma nova subpasta nomeada por essa responsabilidade.
- **Exceptions:**
  - E1. Classe não tem responsabilidade clara: fica na raiz do pacote da camada.
- **Related:** BR-05 a BR-12

## Traceability

| BR | AC | UC | ST |
|---|---|---|---|
| BR-01 | AC-01 | UC-01 | ST-01 |
| BR-01 | AC-03 | - | ST-02 |
| BR-02 | AC-02 | - | ST-01 |
| BR-02 | AC-03 | - | ST-02 |
| BR-03 | AC-04 | UC-01 | ST-03 |
| BR-03 | AC-05 | UC-01 | ST-03 |
| BR-04 | AC-04 | UC-01 | ST-03 |
| BR-04 | AC-05 | UC-01 | ST-03 |
| BR-05 | AC-06 | UC-02 | ST-04 |
| BR-06 | AC-07 | UC-02 | ST-05 |
| BR-07 | AC-08 | UC-02 | ST-06 |
| BR-08 | AC-09 | UC-02 | ST-07 |
| BR-09 | AC-10 | UC-02 | ST-08 |
| BR-10 | AC-11 | UC-02 | ST-09 |
| BR-11 | AC-12 | UC-02 | ST-10 |
| BR-12 | AC-06 | UC-02 | ST-04 |
| BR-12 | AC-07 | UC-02 | ST-05 |
| BR-12 | AC-08 | UC-02 | ST-06 |
| BR-12 | AC-09 | UC-02 | ST-07 |
| BR-12 | AC-10 | UC-02 | ST-08 |
| BR-12 | AC-11 | UC-02 | ST-09 |
| BR-12 | AC-12 | UC-02 | ST-10 |

## Open questions

| ID | Question | Related | Status |
|---|---|---|---|
| OQ-01 | Qual caminho exato (path) deve ser usado para o healthcheck: `/health`, `/healthz` ou `/actuator/health`? | BR-03 | answered |
| OQ-02 | O healthcheck deve verificar dependências externas (PostgreSQL, RabbitMQ) ou apenas se o processo está vivo? | BR-04 | answered |
| OQ-03 | Quais campos o corpo da resposta deve conter além do status (ex: versão, timestamp, uptime)? | BR-04 | answered |
| OQ-04 | A refatoração de pacotes afeta classes já existentes da PH-1 ou apenas o que será adicionado? | BR-01 | answered |
| OQ-05 | Há outras classes em domain ou application que também devem ser movidas para subpastas por responsabilidade? | BR-05 a BR-07 | answered |

### Respostas das Open Questions

| ID | Resposta |
|---|---|
| OQ-01 | `/health` |
| OQ-02 | Somente se o processo está vivo (não verifica dependências externas como PostgreSQL ou RabbitMQ). |
| OQ-03 | Versão e uptime. |
| OQ-04 | Todo o projeto, incluindo o que já existe (classes da PH-1 e seguintes). |
| OQ-05 | Sim, todas as classes de domain e application já estão em suas subpastas por responsabilidade (model/, exception/, event/, policy/, port/in/, port/out/, service/). |
