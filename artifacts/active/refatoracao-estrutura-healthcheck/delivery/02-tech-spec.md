# Tech Spec — Refatoração de estrutura de código e rota de healthcheck

**Demanda:** DEM-001 (refatoracao-estrutura-healthcheck)  
**Repositório alvo:** `repos/payment-hub`  
**Branch:** `refactor/estrutura-healthcheck`  
**Demand type:** backend  
**Versão da aplicação:** 0.0.1-SNAPSHOT (Java 21, Spring Boot 4.1.1)

## 1. Visão geral

O Payment Hub possui o core de domínio (PH-1) implementado seguindo arquitetura hexagonal (Ports & Adapters), mas ainda não possui os pacotes de adaptadores de entrada (`adapter.in`), adaptadores de saída (`adapter.out`) nem a camada de configuração (`config`). Além disso, não existe qualquer endpoint para consulta de status da aplicação.

Esta spec define a refatoração da estrutura de pacotes para consolidar a arquitetura hexagonal em todo o projeto (incluindo as classes já existentes da PH-1) e a criação de uma rota de healthcheck `GET /health` que informe se o processo está vivo, retornando versão e uptime.

## 2. Estrutura de pacotes e camadas

A organização segue as camadas definidas em `knowledge/guides/backend/development-guide.md`:

| Camada | Pacote | Responsabilidade | Pode depender de | Tecnologia permitida |
|--------|--------|------------------|------------------|----------------------|
| Domain | `domain` | Entities, value objects, rules, exceptions | none | Pure Java |
| Application | `application` | Ports, commands, results, services | `domain` | Pure Java |
| Input adapter | `adapter.in` | Traduz HTTP/mensagens em `Command` e chama input port | `application`, `domain` | Spring MVC, Bean Validation |
| Output adapter | `adapter.out` | Implementa output ports | `application`, `domain` | JPA, MapStruct |
| Configuration | `config` | Wiring de beans (liga core a adaptadores) | all | Spring |

### Mudanças previstas na estrutura

- **`domain`**: mantido (classes PH-1 já estão aqui).
- **`application`**: mantido (portas e `ReceivePaymentService` já estão aqui).
- **`adapter.in`**: novo pacote. Receberá adaptadores de entrada (webhook HTTP na PH-3). Para esta demanda, permanece vazio ou com placeholder.
- **`adapter.out`**: novo pacote. Receberá adaptadores de saída (JPA na PH-2). Para esta demanda, permanece vazio ou com placeholder.
- **`config`**: novo pacote. Receberá a classe de configuração Spring que injeta as dependências entre core e adaptadores (incluindo os fakes ou implementações reais).

### Regra de dependência

- `domain` não importa nenhum pacote interno nem framework.
- `application` importa apenas `domain`.
- `adapter.in` e `adapter.out` importam `application` e `domain`.
- `config` importa todas as camadas e frameworks (Spring).

### 2a. Estrutura de subpastas por responsabilidade (todos os pacotes)

Cada pacote de camada (`domain`, `application`, `adapter.in`, `adapter.out`, `config`) organiza seus arquivos em **subpastas nomeadas por responsabilidade**, conforme definido em `knowledge/guides/backend/development-guide.md`. Essa convenção se aplica a **todo o projeto** (código de produção e testes).

| Pacote da camada | Subpastas | Conteúdo | Exemplos |
|------------------|-----------|----------|----------|
| `domain` | `model/`, `exception/`, `event/`, `policy/` | Entidades, value objects, exceções, eventos, políticas | `domain/model/Money.java`, `domain/exception/DomainException.java` |
| `application` | `port/in/`, `port/out/`, `service/` | Portas de entrada, portas de saída, serviços de aplicação | `application/port/in/ReceivePaymentUseCase.java`, `application/service/ReceivePaymentService.java` |
| `adapter.in` | `controller/` | Controllers REST e endpoints de entrada | `adapter/in/controller/HealthController.java` |
| `adapter.out` | `repository/`, `event/` | Implementações de repositório, publishers de evento | `adapter/out/repository/InMemoryPaymentRepository.java` |
| `config` | (raiz) | Classes de configuração e wiring Spring | `config/AppConfig.java` |
| Pacote base `com.v1.paymenthub` | (raiz) | Classe principal da aplicação | `PaymenthubApplication.java` |

**Regras genéricas:**

1. **Subpasta por responsabilidade:** agrupe arquivos que desempenham o mesmo papel sob uma subpasta com nome descritivo.
2. **Pacote Java reflete o caminho da pasta:** o `package` deve corresponder ao caminho de pastas, ex: `com.v1.paymenthub.application.service`.
3. **Aplica a testes também:** os testes em `src/test` espelham a mesma estrutura de subpastas do código de produção.
4. **Classes soltas na raiz:** classes que não se encaixam em nenhuma subpasta específica ficam na raiz do pacote da camada (ex: `PaymenthubApplication.java`).
5. **Genérico e extensível:** sempre que surgir um novo tipo de responsabilidade, crie uma nova subpasta nomeada por essa responsabilidade.


## 3. Rota de healthcheck

### Endpoint

- **Método:** `GET`
- **Path:** `/health`
- **Autenticação:** não requerida (acesso livre)
- **Condição de saudade:** o processo da aplicação está em execução (não se verifica PostgreSQL, RabbitMQ ou outras dependências externas)

### Resposta de sucesso (HTTP 200)

Corpo em JSON com os seguintes campos:

| Campo | Tipo | Descrição |
|-------|------|-----------|
| `status` | string | `"UP"` quando a aplicação está saudável |
| `version` | string | Versão da aplicação (do `pom.xml` / `Manifest`) |
| `uptime` | string | Tempo decorrido desde a inicialização da aplicação |

Exemplo:

```json
{
  "status": "UP",
  "version": "0.0.1-SNAPSHOT",
  "uptime": "PT12M30S"
}
```

### Implementação proposta

Criar uma classe em `adapter.in` (ex: `HealthController`) anotada com `@RestController` que expõe `GET /health`. O controller calculará o uptime a partir de um `Instant` capturado na inicialização da aplicação e obterá a versão via `ApplicationContext` ou `Manifest`.

Não será usado o `/actuator/health` do Spring Boot Actuator (já presente como dependência no `pom.xml`), pois a demanda especifica um endpoint customizado `/health` com apenas versão e uptime.

## 4. Dependências e integrações

- `spring-boot-starter-webmvc` — já presente no `pom.xml`, usado para expor o controller REST.
- `spring-boot-starter-actuator` — já presente no `pom.xml`, não será utilizado para o healthcheck customizado.
- Nenhuma nova dependência Maven é necessária para esta demanda.
- O core (`domain` e `application`) continua sem importar Spring, Jakarta ou Apache Camel.

## 5. Testes

- Teste unitário do controller de healthcheck verificando:
  - Retorna HTTP 200.
  - Corpo contém `status = "UP"`.
  - Corpo contém `version` e `uptime`.
- Teste de arquitetura (ArchUnit) verificando que `domain` e `application` não importam frameworks (Spring, Jakarta, Apache Camel).
- Todos os testes rodam sem Docker (sem Testcontainers para esta demanda).

## 6. Definition of Done

- [ ] Pacotes `adapter.in`, `adapter.out` e `config` criados.
- [ ] Todos os pacotes organizados em subpastas por responsabilidade (domain/model/, domain/exception/, domain/event/, domain/policy/, application/port/in/, application/port/out/, application/service/, adapter/in/controller/, adapter/out/repository/, adapter/out/event/, config/).
- [ ] `domain` e `application` mantidos sem imports de framework.
- [ ] Endpoint `GET /health` retornando HTTP 200 com `status`, `version` e `uptime`.
- [ ] Testes unitários do healthcheck passando.
- [ ] Teste de arquitetura (inversão de dependência) passando.
- [ ] `mvn test` verde no repositório `repos/payment-hub`.
- [ ] Commit na branch `refactor/estrutura-healthcheck` (e `refactor/estrutura-pastas` para o ajuste de subpastas).

## 7. Riscos e considerações

- O healthcheck não valida dependências externas; se o banco ou broker estiverem indisponíveis, o endpoint ainda retornará UP. Isso é intencional conforme resposta OQ-02.
- A versão da aplicação será lida do `pom.xml` (`0.0.1-SNAPSHOT`) em ambiente de desenvolvimento.
- A refatoração de pacotes afeta todo o projeto incluindo as classes já existentes da PH-1 (conforme resposta OQ-04), mas como as classes PH-1 já estão nos pacotes corretos (`domain`, `application`), nenhuma movimentação de classe existente é necessária nesta demanda.
