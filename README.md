# Workspace Payment Hub

Workspace de orquestração para entrega de features por agentes — **Tiger** (produto), **Turtle** (arquitetura) e **Termite** (desenvolvimento) — com gates humanos e estado persistido em JSON. Inspirado nos padrões da BMAD Method, usada apenas como referência técnica (`docs/research/bmad-reference.md`); nada dela está instalado.

Este repositório não contém código de negócio: o código-alvo vive em repositórios externos vinculados em `repos/` (git-ignored).

## Fluxo agêntico

Cada demanda percorre três fases em sequência, sempre com aprovação humana entre elas. O estado vive exclusivamente em `artifacts/active/<slug>/demand-context.json`, nunca na memória do modelo.

![Mapa do fluxo agêntico: Tiger → Turtle → Termite com gates humanos](docs/manuals/agentic-workflow-map.svg)

```text
created → tiger_in_progress → tiger_review → turtle_in_progress → turtle_review
        → termite_plan → termite_code → termite_verify → awaiting_graphify → done → archived
```

| Fase | Agente | Entregável | Gate humano |
|---|---|---|---|
| Produto | **Tiger** | `delivery/01-functional-stories.md` — regras `BR-xx`, épicos/stories `EP/ST/FT-xx`, critérios de aceite em Gherkin, casos de uso `UC-xx` e rastreabilidade | `tiger_review` |
| Arquitetura | **Turtle** | `delivery/02-tech-spec.md` — impacto por camada, diagramas Mermaid, decomposição, riscos e inferências `INF-xx` | `turtle_review` |
| Desenvolvimento | **Termite** | `delivery/03-implementation-plan.md`, código em TDD (uma task por vez, um Conventional Commit por task) e `delivery/04-verification-report.md` | `termite_plan` e `termite_verify` |

Regras do fluxo:

- **Turtle** exige `graphify-out` do repo-alvo e só cria as branches `<type>/<slug>` após a aprovação da spec, registrando-as em `branches[]`.
- **Termite** exige `branches[]` preenchido. Falha no verify volta ao Code por até 2 retentativas (`verifyRetries`).
- **Fechamento:** após `termite_verify`, o humano roda o graphify nos repos alterados e confirma; a demanda vai para `done` e é movida para `artifacts/archive/<slug>/` (`archived`).
- Cada transição registra `{from, to, at, by}` em `history[]`; cada aprovação registra `{stage, approver, date}` em `approvals[]`.
- Demandas grandes podem ser divididas em `artifacts/active/<slug>/<part>/`, com `part` e `dependsOn`: a parte só inicia quando a dependência estiver `done`/`archived`.

## Operação

1. **Vincular o repositório alvo**
   Edite `scripts/dev-repos.json` (`repos.<nome>` → caminho do repo) e rode:
   ```bash
   python3 scripts/link_dev_repos.py --dry-run   # confere antes
   python3 scripts/link_dev_repos.py             # cria repos/<nome>
   # opções: --force (substitui symlink divergente), --remove (remove)
   ```

2. **Preparar o grafo do repo-alvo** (obrigatório antes do Turtle)
   Rode o graphify no repo-alvo e grave a saída em `knowledge/repositories/<repo>/graphify-out/`. Consulte com `graphify query "<pergunta>"` e atualize com `graphify update .`.

3. **Abrir a demanda**
   Crie `artifacts/active/<slug>/demand-context.json` conforme `schemas/demand-context.schema.json` (status inicial `created`, `demandType`, `targetRepositories`). Depois acione o Tiger, revise cada entregável e registre a aprovação em `approvals[]` antes de chamar o próximo agente.

4. **Validar o JSON a cada transição**
   ```bash
   npx --yes -p ajv-cli@5 -p ajv-formats ajv validate \
     --spec=draft2020 -c ajv-formats \
     -s schemas/demand-context.schema.json \
     -d artifacts/active/<slug>/demand-context.json
   ```

## Mapa do repositório

| Caminho | Conteúdo |
|---|---|
| `.agentic/` | Skills `tiger`, `turtle`, `termite` e `graphify`; subagents `deep-thinker` e `file-operator`; hooks (`settings.json`, `rtk-rewrite.sh`). |
| `repos/` | Symlinks para os repositórios alvo, gerados por `scripts/link_dev_repos.py`. Não versionado. |
| `artifacts/` | Demandas em `active/<slug>/` e `archive/<slug>/`, cada uma com `demand-context.json` e `delivery/01..04-*.md`. |
| `knowledge/` | Guias por tema (`guides/{commons,backend,database}`), templates e grafo dos repos alvo (`repositories/<repo>/graphify-out/`). |
| `schemas/` | Contrato JSON do estado da demanda (`demand-context.schema.json`). |
| `scripts/` | `link_dev_repos.py` e `dev-repos.json` para criar/remover os symlinks de `repos/`. |
| `docs/` | Fluxo detalhado (`agentic-flow.md`), decisões, manuais e pesquisa. |
| `graphify-out/` | Grafo do próprio workspace gerado pelo graphify (versionado). |

## Convenções

- **Idioma:** entregáveis humanos em pt-BR (`output_language`); IDs, tags, cabeçalhos e arquivos de agentes/skills/schema/guides em inglês.
- **Guias (lazy loading):** carregar sempre `knowledge/guides/commons/` e apenas os guias do `demandType` da demanda (`backend`, `frontend`, `database`, `fullstack`).
- **Model routing:** `deep-thinker` para análise, arquitetura e revisão; `file-operator` para operações determinísticas de arquivo, git e comandos. Apenas aliases, nunca IDs fixos de modelo.
- **Entregáveis:** nomes fixos em `delivery/` (`01-functional-stories.md`, `02-tech-spec.md`, `03-implementation-plan.md`, `04-verification-report.md`).
- **Referências:** fluxo completo em `docs/agentic-flow.md` e mapa visual em `docs/manuals/agentic-workflow-map.html`.
