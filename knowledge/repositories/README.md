# repositories — Graphfy Output

Aqui será armazenado todo o `graphify-output` do repositório alvo (dentro de `repos/`).

## Estrutura

Cada repositório alvo tem sua própria pasta com o output do graphify:

```
knowledge/repositories/
  <repo-nome>/
    graphify-out/          # output gerado manualmente pelo graphify
      .gitkeep
```

Exemplo para o repositório `payment-hub`:

```
knowledge/repositories/payment-hub/graphify-out/
```

O caminho segue o padrão do schema `demand-context.schema.json`:
`knowledge/repositories/<repo>/graphify-out`

O Turtle exige o graphify de cada repo alvo antes de escrever a spec técnica. O Termite solicita a confirmação manual do graphify ao final do VERIFY.
