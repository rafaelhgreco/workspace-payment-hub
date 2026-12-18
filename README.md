# Workspace Payment Hub

Workspace de orquestracao para entrega de features por agentes (Tiger -> Turtle -> Termite), com gates humanos e estado persistido em JSON. Inspirado em padroes da BMAD Method, mas a BMAD e apenas referencia tecnica (`docs/research/bmad-reference.md`); nada dela esta instalado.

Este repositorio nao contem codigo de negocio. O codigo alvo vive em repositorios externos vinculados em `repos/` (git-ignored).

## Mapa do repositorio

| Caminho | Conteudo |
|---|---|
| `.agentic/` | Skills `tiger`, `turtle`, `termite`, `graphify`; subagents `deep-thinker` e `file-operator`; `settings.json` (hooks); hook `rtk-rewrite.sh`. |
| `repos/` | Symlinks para os repositorios alvo, gerados a partir de `scripts/dev-repos.json`. Nao versionado. |
| `artifacts/` | Demandas: `active/<slug>/` e `archive/<slug>/`, cada uma com `demand-context.json` e `delivery/01..04-*.md`. |
| `knowledge/` | Guias por tema (`guides/{commons,backend,database}`), templates e grafo dos repos alvo (`repositories/<repo>/graphify-out/`). |
| `schemas/` | Contrato JSON do estado de demanda (`demand-context.schema.json`). |
| `scripts/` | `link_dev_repos.py` e `dev-repos.json` para criar/remover os symlinks de `repos/`. |
| `docs/` | Fluxo detalhado (`agentic-flow.md`), decisoes, manuais e pesquisa. |
| `graphify-out/` | Grafo do proprio workspace gerado pelo graphify (versionado). |

## Passo a passo

1. **Vincular o repositorio alvo**
   Edite `scripts/dev-repos.json` (`repos.<nome>` -> caminho do repo) e rode:
   ```bash
   python3 scripts/link_dev_repos.py --dry-run   # confere antes
   python3 scripts/link_dev_repos.py             # cria repos/<nome>
   # opcoes: --force (substitui symlink divergente), --remove (remove)
   ```

2. **Preparar o grafo do repo alvo (exigido antes do Turtle)**
   Rode o graphify no repo alvo e grave a saida em `knowledge/repositories/<repo>/graphify-out/`. Consulte com `graphify query "<pergunta>"`; atualize com `graphify update .`.

3. **Abrir a demanda**
   Crie `artifacts/active/<slug>/demand-context.json` seguindo `schemas/demand-context.schema.json` (status inicial `created`, `demandType`, `targetRepositories`). O estado de cada demanda vive somente nesse JSON (`status`, `approvals[]`, `branches[]`, `graphify`, `history[]`), nunca na memoria do modelo.
   Demandas grandes podem ser divididas: `artifacts/active/<slug>/<part>/` com `part` e `dependsOn` (uma parte so inicia apos a dependencia ficar `done`/`archived`).

4. **Tiger — Produto**
   Le a demanda, faz perguntas de esclarecimento, gera `delivery/01-functional-stories.md` (regras `BR-xx`, epicos/stories `EP/ST/FT-xx`, criterios de aceite Gherkin, casos de uso `UC-xx`, rastreabilidade) e define `tiger_review`.
   **Gate humano:** revisar e registrar `approvals[].stage: tiger_review`.

5. **Turtle — Arquitetura**
   Exige `graphify-out` do repo alvo e status `tiger_review`. Produz analise de impacto, `delivery/02-tech-spec.md` (contexto, impacto por camada, diagramas Mermaid, decomposicao, riscos, inferencias `INF-xx`) e define `turtle_review`.
   **Gate humano:** aprovar a spec (`approvals[].stage: turtle_review`). So entao cria branches `<type>/<slug>` nos repos afetados, registra em `branches[]` e passa para `termite_plan`.

6. **Termite — Desenvolvimento**
   Exige `termite_plan` aprovado e `branches[]` preenchido.
   - Plan: `delivery/03-implementation-plan.md`. **Gate humano:** `termite_plan`.
   - Code: TDD (RED -> GREEN -> REFACTOR), uma task por vez, um Conventional Commit por task.
   - Verify: `delivery/04-verification-report.md` com comandos reais e matriz `AC/BR -> teste -> tipo -> resultado`. Falha volta ao Code (maximo 2 retentativas via `verifyRetries`). **Gate humano:** `termite_verify`.
   - Graphify e fechamento: humano roda graphify nos repos alterados e confirma (`awaiting_graphify` -> `done`); workspace e movido para `artifacts/archive/<slug>/` (`archived`).

7. **Validar o JSON a cada transicao**
   ```bash
   npx --yes -p ajv-cli@5 -p ajv-formats ajv validate \
     --spec=draft2020 -c ajv-formats \
     -s schemas/demand-context.schema.json \
     -d artifacts/active/<slug>/demand-context.json
   ```

### Maquina de estados

```
created -> tiger_in_progress -> tiger_review -> turtle_in_progress -> turtle_review
-> termite_plan -> termite_code -> termite_verify -> awaiting_graphify -> done -> archived
```

Cada transicao gera entrada em `history[]` (`{from, to, at, by}`). Aprovacoes humanas ficam em `approvals[]` (`{stage, approver, date}`) nos estagios `tiger_review`, `turtle_review`, `termite_plan`, `termite_verify`.

## Convencoes

- **Idioma:** entregaveis humanos em pt-BR (`output_language`); IDs, tags, cabecalhos e arquivos de agentes/skills/schema/guides em ingles.
- **Guias (lazy loading):** carregar sempre `knowledge/guides/commons/` e apenas os guias do `demandType` da demanda (`backend`, `frontend`, `database`, `fullstack`).
- **Model routing:** `deep-thinker` para analise/arquitetura/revisao; `file-operator` para operacoes deterministicas de arquivo, git e comandos. Apenas aliases, nunca IDs fixos de modelo.
- **Entregaveis:** nomes fixos em `delivery/` (`01-functional-stories.md`, `02-tech-spec.md`, `03-implementation-plan.md`, `04-verification-report.md`).
- **Referencia completa do fluxo:** `docs/agentic-flow.md`.
