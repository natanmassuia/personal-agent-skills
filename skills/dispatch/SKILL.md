---
name: dispatch
description: Orquestrar várias CLIs de IA (Claude Code, Codex, Gemini CLI, OpenCode) em paralelo, cada uma numa git worktree própria, em modo headless, recebendo de volta só um resumo curto e o resultado dos testes. Use quando o usuário disser "dispatch", "distribui", "manda pro codex/gemini/opencode", "roda em paralelo", "orquestra", ou quando uma tarefa grande puder ser dividida em partes independentes.
argument-hint: "<tarefa grande> | run <agente> <slug> \"<subtarefa>\""
compatibility: claude, codex, opencode, gemini
---

# Dispatch

## Purpose

Você é o orquestrador. Divide a tarefa, entrega cada parte a outra CLI e junta só os resultados.
O que economiza token é o orquestrador **não ler o trabalho dos outros**: ele recebe o bloco
`### RESULTADO` e quem revisa o código são os testes (skill `test-gate`) e o humano, pelo diff.

## Rules

- Só divida o que é independente: arquivos ou módulos diferentes, sem uma parte depender da outra.
  Se depende, rode em sequência ou faça você mesmo.
- Tarefa pequena (menos de ~15 minutos de trabalho) não vale um dispatch. Faça direto.
- Cada subtarefa precisa ser autossuficiente: contexto, arquivos-alvo, critério de pronto e como testar.
  O outro agente não vê esta conversa.
- Não leia o log nem o código das worktrees para "conferir". Confie no bloco de resultado.
  Abra o log apenas quando `status` não for `ok`.
- Nunca faça merge automático. Ao final, entregue a lista de branches para o humano revisar.
- Não mande segredos, `.env` ou credenciais dentro da tarefa.

## Escolha do agente

Use a assinatura mais barata que resolve a parte:

| Parte | Agente sugerido |
|---|---|
| Lógica difícil, arquitetura, bug sutil | `claude` |
| Implementação bem especificada, refactor, testes | `codex` |
| Tarefas simples, docs, varredura de muitos arquivos | `gemini` ou `opencode` |

Antes de distribuir muito trabalho, confira o consumo com `ai-usagebar` (se instalado) e evite
o agente cuja janela de uso está perto do limite.

## Process

1. Leia só o necessário para dividir a tarefa (estrutura e arquivos-alvo). Não leia o projeto inteiro.
2. Escreva o plano curto: subtarefas, agente de cada uma, slug (`kebab-case`) e critério de pronto.
3. Para cada subtarefa, rode o script em segundo plano e espere todos:

   ```bash
   dispatch run codex api-login  "Implemente ... Arquivos: ... Pronto quando: ... Testes: npm test -- login" &
   dispatch run gemini docs-login "Atualize a doc de ... Pronto quando: ..." &
   wait
   ```

   Se `dispatch` não estiver no PATH, use `~/.agents/skills/dispatch/scripts/dispatch.sh`.
   Para tarefas longas, escreva a tarefa num arquivo e use `-f tarefa.md`.
4. Leia apenas os blocos `### RESULTADO` que voltarem.
5. Se uma parte voltar `falhou` ou `bloqueado`: leia o fim do log (`rtk read .dispatch/logs/<slug>.log`),
   ajuste a tarefa e rode de novo com o mesmo slug (a worktree é reaproveitada).
6. Entregue o resumo final.

## Output

```
## Dispatch
| slug | agente | status | testes | branch |
|---|---|---|---|---|

Para revisar: git diff main...agent/<slug>
Pendências: <o que ficou de fora ou bloqueado>
```

Limpeza depois do merge: `dispatch clean <slug>`.

## Variáveis úteis

- `DISPATCH_BASE` — branch de partida (padrão: a atual)
- `DISPATCH_TIMEOUT` — segundos por agente (padrão 1800)
- `DISPATCH_JAIL=1` — roda cada agente dentro do `ai-jail`
- `DISPATCH_NOTIFY_URL` — avisa no celular quando cada parte termina (ex.: tópico do ntfy.sh)
- `DISPATCH_CMD_<AGENTE>` — troca o comando headless de um agente
