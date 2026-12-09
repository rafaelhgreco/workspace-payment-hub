# Fluxo Agentico — Agnóstico de Modelo

Este documento descreve o fluxo de entrega de funcionalidades (Tiger → Turtle → Termite) de forma **independente de qualquer modelo de linguagem ou ferramenta de chat**. Qualquer modelo agentico (Nemotron, Claude, outro) pode operar este fluxo lendo e gravando arquivos no workspace.

## Princípio

O estado de cada demanda fica persistido exclusivamente em `demand-context.json` (seguindo `schemas/demand-context.schema.json`). Nenhum estado vive na memória do modelo. Gates humanos são registrados em `approvals[]` nesse mesmo JSON.

## Arquitetura de pastas (resumo)

```
repos/<nome>/                 # código alvo (git, independente)
artifacts/
  active/<slug>/              # demanda em execução
    demand-context.json       # estado único da demanda (schema)
    delivery/
      01-functional-stories.md   # Tiger
      02-tech-spec.md            # Turtle
      03-implementation-plan.md  # Termite
      04-verification-report.md  # Termite
    design/                   # insumos UI/UX (opcional, entrada humana)
  archive/<slug>/             # demanda finalizada
knowledge/
  guides/{commons,backend,database}/   # guias de referência
  repositories/<repo>/graphify-out/    # output do graphify (gerado manualmente)
  templates/                  # templates de documentos
schemas/demand-context.schema.json    # contrato de estado
docs/decisions/               # log de decisões humanas
```

## Agentes e responsabilidades

| Agente | Papel | Entrada (arquivos) | Saída (arquivos) | Status final |
|--------|-------|--------------------|------------------|--------------|
| Tiger | Produto — histórias funcionais | demanda (texto/arquivo/ticket) | `demand-context.json`, `delivery/01-functional-stories.md` | `tiger_review` |
| Turtle | Arquiteto — spec técnica | `01-functional-stories.md`, `graphify-out` dos repos, guides | `delivery/02-tech-spec.md`, branches em `repos/`, `branches[]` no JSON | `turtle_review` |
| Termite | Desenvolvedor — código e verificação | `02-tech-spec.md`, `branches[]`, approvals | `delivery/03-implementation-plan.md`, `delivery/04-verification-report.md`, commits | `done` → `archived` |

## Máquina de estados

O campo `status` em `demand-context.json` segue esta sequência:

```
created → tiger_in_progress → tiger_review → turtle_in_progress → turtle_review →
termite_plan → termite_code → termite_verify → awaiting_graphify → done → archived
```

### Transições e quem as executa

| # | De → Para | Quem executa | Condição |
|---|-----------|--------------|----------|
| 1 | (nenhum) → `created` → `tiger_in_progress` | Tiger | Após ler a demanda e responder à rodada de perguntas (uma rodada). |
| 2 | `tiger_in_progress` → `tiger_review` | Tiger | Documento composto e rastreabilidade validada. |
| 2a | `tiger_review` → `tiger_in_progress` | Tiger | Humano solicita mudanças em uma nova rodada do Tiger. |
| 3 | `tiger_review` → `turtle_in_progress` | Turtle | Exige `approvals[]` com `stage: tiger_review`. |
| 4 | `turtle_in_progress` → `turtle_review` | Turtle | Spec completa (7 seções). |
| 5 | `turtle_review` → `termite_plan` | Turtle | Após aprovação (`stage: turtle_review`) e criação das branches registradas em `branches[]`. |
| 6 | `termite_plan` → `termite_code` | Termite | Humano aprova o plano (`stage: termite_plan`). |
| 7 | `termite_code` → `termite_verify` | Termite | Todas as tasks implementadas e commitadas. |
| 8 | `termite_verify` → `termite_code` | Termite | Falha no verify e `verifyRetries < 2`: incrementa e volta à task afetada. Com 2 retentativas usadas: para em `termite_verify`. |
| 9 | `termite_verify` → `awaiting_graphify` | Termite | Humano aprova o verify (`stage: termite_verify`); preenche `graphify.requestedAt` e `graphify.repos`. |
| 10 | `awaiting_graphify` → `done` | Termite | Humano confirma explicitamente que rodou o graphify (`graphify.confirmedBy/At`). |
| 11 | `done` → `archived` | Termite | Move `artifacts/active/<slug>/` para `artifacts/archive/<slug>/`. |

### Aprovações

O campo `approvals[]` aceita `stage`: `tiger_review`, `turtle_review`, `termite_plan`, `termite_verify`. Cada entrada grava `{stage, approver, date}`. Um agente recusa uma demanda cujo status não é o de entrada dele.

## Como um modelo agentico opera este fluxo

Qualquer modelo pode seguir estes passos, usando leitura e gravação de arquivos:

1. **Ler o estado:** abrir `artifacts/active/<slug>/demand-context.json` e verificar `status`.
2. **Validar entrada:** conferir se o `status` corresponde ao agente que vai atuar (ex: Tiger só atua em `tiger_in_progress` ou `created`).
3. **Ler referências:** consultar `knowledge/guides/commons/` sempre, e os guides de `backend`/`database`/`fullstack` conforme `demandType`.
4. **Gerar entregável:** escrever o arquivo de `delivery/` correspondente (ex: `01-functional-stories.md`).
5. **Atualizar o JSON:** gravar o novo `status` e adicionar entrada em `history[]` (`{from, to, at, by}`).
6. **Pausar no gate:** aguardar aprovação humana registrada em `approvals[]` antes de avançar.

## Gates humanos

O humano revisa o entregável indicado e responde de forma explícita (ex: "aprovado"). O agente grava a aprovação em `approvals[]` e avança. Para pedir mudanças, o humano descreve-as; o status **não** avança.

## Graphify (manual, independente de modelo)

Ao final do VERIFY, o Termite lista os repositórios alterados e os caminhos de saída em `graphify.repos`. O humano:
1. Rode o graphify manualmente em cada repo alterado.
2. Grave o output em `knowledge/repositories/<repo>/graphify-out/`.
3. Confirme ao Termite (com nome): ele grava `graphify.confirmedBy` e `graphify.confirmedAt`, passa a `done` e arquiva.

## Validação da demanda

Validar o JSON contra o schema:

```bash
npx --yes -p ajv-cli@5 -p ajv-formats ajv validate \
  --spec=draft2020 -c ajv-formats \
  -s schemas/demand-context.schema.json \
  -d artifacts/active/<slug>/demand-context.json
```

## Idioma

- Entregáveis humanos: `output_language` (padrão pt-BR).
- IDs, tags e headings fixos: inglês (`BR-xx`, `EP-xx`, `ST-xx`, `FT-xx`, `AC-xx`, `UC-xx`, `INF-xx`, `OQ-xx`, `WD-xx`).
- Arquivos de agentes, skills, schema e guides: inglês.

## Decisões registradas

Decisões humanas ao longo do ciclo ficam em `docs/decisions/` (um arquivo por decisão, nomeado por data e resumo).
