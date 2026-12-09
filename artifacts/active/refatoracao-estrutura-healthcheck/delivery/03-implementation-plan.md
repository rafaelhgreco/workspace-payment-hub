# Implementation Plan — Refatoração de estrutura + healthcheck

**Demanda:** DEM-001 (refatoracao-estrutura-healthcheck)  
**Repositório:** `repos/payment-hub`  
**Branch:** `refactor/estrutura-healthcheck`  
**Agente:** Termite  
**Base:** `02-tech-spec.md` aprovada em `turtle_review`

## Objetivo

Implementar a refatoração da estrutura de pacotes conforme arquitetura hexagonal, expor o endpoint `GET /health` que retorne status da aplicação com versão e uptime, e organizar todos os pacotes do projeto em subpastas por responsabilidade (convenção genérica definida no `knowledge/guides/backend/development-guide.md`).

## Tarefas de implementação

### T-01 — Criar pacotes vazios `adapter.in`, `adapter.out` e `config`

Criar a estrutura de diretórios (pacotes Java) sob `src/main/java/com/v1/paymenthub/`:

- `adapter/in/` — adaptadores de entrada (ex: controllers REST)
- `adapter/out/` — adaptadores de saída (ex: JPA, eventos)
- `config/` — wiring Spring (liga core a adaptadores)

**Critério de aceitação:** os três pacotes existem no sistema de arquivos.

### T-02 — Criar `HealthController` em `adapter.in/controller/`

Criar classe `com.v1.paymenthub.adapter.in.controller.HealthController`:

- Anotada com `@RestController`
- Expõe `GET /health`
- Retorna HTTP 200 com JSON:
  ```json
  { "status": "UP", "version": "0.0.1-SNAPSHOT", "uptime": "PT12M30S" }
  ```
- Sem autenticação
- Não verifica dependências externas (PostgreSQL, RabbitMQ)

**Critério de aceitação:** endpoint responde 200 com os três campos.

### T-03 — Criar classe de configuração Spring em `config`

Criar classe `com.v1.paymenthub.config.AppConfig` (ou similar) anotada com `@Configuration` que:

- Instancia `ReceivePaymentService` com as dependências (fakes ou implementações reais)
- Expõe `ReceivePaymentUseCase` como bean Spring
- Captura `Instant` de inicialização para cálculo do uptime

**Critério de aceitação:** aplicação inicia com Spring e o contexto sobe sem erros.

### T-04 — Ajustar `PaymenthubApplication` se necessário

Garantir que a classe `@SpringBootApplication` faça o component scan dos pacotes `adapter.in` e `config`.

**Critério de aceitação:** `mvn compile` verde; controllers e beans são detectados pelo Spring.

### T-05 — Criar teste unitário do `HealthController`

Criar teste que verifica:

- `GET /health` retorna HTTP 200
- Corpo contém `status = "UP"`
- Corpo contém `version` e `uptime`

**Critério de aceitação:** teste passa sem Docker (sem Testcontainers).

### T-06 — Criar teste de arquitetura (ArchUnit) ou equivalente

Verificar que `domain` e `application` não importam frameworks (Spring, Jakarta, Apache Camel).

**Critério de aceitação:** teste de arquitetura passa.

### T-07 — Organizar todos os pacotes em subpastas por responsabilidade

Mover classes existentes para suas subpastas corretas conforme a convenção genérica:

- `domain/model/`, `domain/exception/`, `domain/event/`, `domain/policy/`
- `application/port/in/`, `application/port/out/`, `application/service/`
- `adapter/in/controller/`
- `adapter/out/repository/`, `adapter/out/event/`
- `config/` (AppConfig)
- Testes espelhando a produção

**Critério de aceitação:** todos os arquivos Java estão em subpastas nomeadas por responsabilidade; package declarations refletem os caminhos de pasta.

### T-08 — Rodar `mvn test` e corrigir falhas

Executar build completo de testes no repositório.

**Critério de aceitação:** `mvn test` verde.

### T-09 — Commit na branch

Commit na branch `refactor/estrutura-pastas` com mensagem:

```
refactor(estrutura): organizar todos os pacotes em subpastas por responsabilidade
```

**Critério de aceitação:** commit existe na branch `refactor/estrutura-pastas`.

## Definição de pronto (DoD)

- [ ] Pacotes `adapter.in`, `adapter.out`, `config` criados
- [ ] `GET /health` retorna HTTP 200 com `status`, `version`, `uptime`
- [ ] `domain` e `application` sem imports de framework
- [ ] Todos os pacotes organizados em subpastas por responsabilidade
- [ ] Testes unitários do healthcheck passando
- [ ] Teste de arquitetura (inversão de dependência) passando
- [ ] `mvn test` verde
- [ ] Commit na branch `refactor/estrutura-pastas`

## Ordem de execução

T-01 → T-02 → T-03 → T-04 → T-05 → T-06 → T-07 → T-08 → T-09

## Notas

- Nenhuma nova dependência Maven é necessária (webmvc e actuator já estão no `pom.xml`).
- O healthcheck é customizado (`/health`), não usa `/actuator/health`.
- O uptime é calculado a partir de um `Instant` capturado na inicialização da aplicação.
- A versão é lida do `pom.xml` (`0.0.1-SNAPSHOT`).
- A convenção de subpastas é genérica e se aplica a todo o projeto, incluindo testes.
