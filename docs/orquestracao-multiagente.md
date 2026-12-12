# Orquestração multiagente na VPS

Registro da conversa de 12/12/2026 sobre como orquestrar várias assinaturas de IA a partir da VPS
Ubuntu, sem queimar limite, com as mesmas skills e regras em todos os agentes.

## 1. A dor

- Assinaturas: Claude (Claude Code), ChatGPT (Codex), Gemini (Gemini CLI), Command Code e OpenCode.
- Hoje: 4 terminais abertos, cada um em modo YOLO, mandando tarefa manualmente para cada um.
- Tentativa com o OpenBot: gastou muito limite em tarefas simples. Usando uma LLM direto teria gastado
  bem menos.
- Não faz sentido deixar um sistema ligado 24h. O objetivo é continuar codando e pedindo, com um
  orquestrador que só trabalha quando recebe tarefa, rodando na VPS e acessível de qualquer lugar.

## 2. Por que não Paperclip nem OpenBot

- O Paperclip é uma camada de "empresa" em cima dos agentes: organograma, orçamento, metas, heartbeats.
  Ele controla o gasto (trava o agente quando o orçamento acaba), mas não faz gastar menos. Para um
  dev que quer mandar tarefas, é infraestrutura demais.
- O que queimou o limite no OpenBot foi o padrão "agente gerente": um modelo fica lendo, planejando,
  delegando e **revisando** o trabalho dos outros. Cada volta reenvia contexto grande. Para tarefa
  simples, você paga várias vezes.
- Conclusão: o orquestrador só divide e distribui. Ele não lê o código dos outros.

## 3. A arquitetura escolhida

```
você (SSH / Termius)
   └── tmux "agents"  (cockpit)
         ├── janela squad    → Claude Squad: uma sessão por tarefa, cada uma numa git worktree
         ├── janela consumo  → ai-usagebar-tui: % de uso e reset de cada assinatura
         └── janela logs     → saída completa dos dispatches (só se algo falhar)

agente principal (ex.: Claude Code)
   └── skill dispatch → codex / gemini / opencode em modo headless, cada um na sua worktree
                          └── devolve só o bloco "### RESULTADO" (status, testes, commit, resumo)

quem revisa = testes automatizados (skill test-gate) + você olhando o diff
```

Peças:

| Peça | Papel |
|---|---|
| Claude Squad (`cs`) | Gerenciador de sessões no terminal. Lista de sessões à esquerda, saída/diff à direita. Worktree + tmux por tarefa. Sessões sobrevivem a desconexão. |
| skill `dispatch` | O "orquestrador barato": divide a tarefa e manda cada parte para outra CLI em headless. |
| skill `test-gate` | Definição de pronto: só termina com teste verde. Substitui o agente revisor. |
| `ai-usagebar` | Mostra o consumo das assinaturas (o Claude Squad não mostra). |
| AI Memory | Memória compartilhada e handoff entre os agentes. |
| AI Jail | Sandbox para rodar em YOLO sem risco de o agente mexer fora do projeto. |
| RTK | Corta a saída dos comandos antes de ela entrar no contexto. |
| Ponytail / Caveman | Mudança mínima e código simples. |

Alternativa considerada: **Vibe Kanban** (quadro kanban web que cria a worktree e chama o agente ao
mover o card). Usa as CLIs nativas, então não custa nada além das assinaturas. Descartado como base
porque o próprio README anuncia que o projeto está sendo descontinuado.

Não serve para este caso: **OpenSquad** (vídeo do Ratos de IA). Ele monta um time de agentes com
personalidade dentro do Claude Code para marketing (pesquisa no Instagram, carrossel). Fica preso ao
Claude e não junta as várias assinaturas para programar.

## 4. Lições do Fábio Akita (akitaonrails.com)

- **Testes automatizados são a base.** Num projeto levado à produção com Claude Code, ele tinha
  1.323 testes, e o CI pegou bug real mais de 50 vezes em 274 commits. Para ele, IA programando
  sozinha é receita para desastre: o agente é par de pair programming, não gerador de código.
  → Virou a skill `test-gate` e a seção "Definição de pronto" das regras globais.
- **Skills com parcimônia.** Só o nome e a descrição de cada skill carregam no início da sessão, mas
  cada skill instalada aumenta as opções que o agente considera. Ele mantém poucas e revisa sempre.
- **Contraponto:** num post ele diz que não vale perder tempo tentando economizar token. O ganho real
  vem de não repetir trabalho (revisão por teste, não por agente).
- Ferramentas dele que usamos: `ai-memory`, `ai-jail`, `ai-usagebar`.
  - **AI Memory 2.0+**: ponteiro de "projeto atual" por agente (vários agentes na mesma pasta sem
    conflito), gravações simultâneas viram versões, embeddings locais por padrão. A atualização migra
    a base sozinha e faz backup antes. Depois de atualizar, reinstalar os hooks de cada agente.
  - **ai-usagebar**: TUI que roda via SSH/tmux. Lê as credenciais que as CLIs oficiais já salvaram.
    Cobre Claude, Codex/ChatGPT, OpenCode Go e Command Code, entre outros. **Gemini não aparece na
    lista**: acompanhar pelo próprio Gemini CLI.
  - Skills dele que inspiram as nossas: `github-resolution` (um ticket por vez, teste de regressão
    antes da correção, só fecha com CI verde) e `pr-audit` (auditar PR antes do merge).
- Posts para ler depois: "LLM Benchmarks: Vale a Pena Misturar 2 Modelos? (Planner + Executor)",
  "Falando um pouco sobre minhas Skills de IA", "Dicas e Toolkit de IA do Akita".

## 5. Padronização: todo agente com as mesmas skills e regras

Fonte única neste repositório. O `install/install.sh` cria links, então um `git pull` atualiza todos:

| O quê | Origem no repo | Destino na VPS |
|---|---|---|
| Skills | `skills/<nome>` | `~/.agents/skills/<nome>` (Codex, OpenCode, AGY), `~/.claude/skills/<nome>` (Claude Code, Command Code), `~/.config/opencode/skills/<nome>` |
| Regras | `config/AGENTS.global.md` | `~/.claude/CLAUDE.md`, `~/.codex/AGENTS.md`, `~/.config/opencode/AGENTS.md`, `~/.gemini/GEMINI.md` |
| Perfis do Squad | `config/claude-squad.profiles.json` | mesclado em `~/.claude-squad/config.json` |

As skills são ligadas **uma a uma**, para não esconder as que o Spec Kit e o AI Memory instalam
sozinhos nessas mesmas pastas.

## 6. Passo a passo na VPS

```bash
git clone https://github.com/natanmassuia/personal-agent-skills.git ~/personal-agent-skills
cd ~/personal-agent-skills
./install/install.sh --tools     # skills, regras e ferramentas que faltam
./install/install.sh --doctor    # confere tudo
```

Antes, faça login uma vez em cada CLI (`claude`, `codex login`, `gemini`, `opencode auth login`).

Uso diário:

```bash
ssh vps
cd ~/projetos/meu-app
cockpit                       # abre/retoma o tmux com Squad, consumo e logs
```

Dentro do Claude Code (ou outro agente principal):

```
/dispatch implemente o login com Google; divide em backend, frontend e testes
```

Ou direto no terminal:

```bash
dispatch run codex api-login "..." &
dispatch run gemini docs-login "..." &
wait
dispatch list
git diff main...agent/api-login
dispatch clean api-login
```

Aviso no celular quando cada parte termina: `export DISPATCH_NOTIFY_URL=https://ntfy.sh/<tópico-secreto>`
e instale o app ntfy.

Atualizar tudo depois: `cd ~/personal-agent-skills && git pull && ./install/install.sh`.

## 7. Segurança

- Em YOLO, rode os agentes com um usuário **sem sudo** e longe de chaves de produção.
- Use o AI Jail: `DISPATCH_JAIL=1` no dispatch, perfis `claude-jail`/`codex-jail` no Squad.
- O `codex` no dispatch roda em `--full-auto` (sandbox de escrita no workspace). O `claude` e o
  `gemini` rodam sem pedir permissão, por isso o jail importa.
- Nada de `.env` ou token dentro de tarefa, skill ou memória.

## 8. Ferramentas extras recomendadas

Pensando em orquestração, validação, testes, ideias e brainstorm:

| Área | Ferramenta | Por quê |
|---|---|---|
| Validação visual / e2e | **Playwright MCP** | O agente abre a página, clica e confere de verdade. Combina com a skill `e2e-validator`. |
| Gate antes do commit | **lefthook** ou **pre-commit** | Roda lint + testes afetados em todo commit, inclusive dos agentes. Barato e automático. |
| CI | **GitHub Actions** | Rede de segurança do Akita: o CI pega o que o agente deixou passar. |
| Revisão de PR | skill `differential-review` (já no repo) | Revisão focada no diff, sem reler o projeto. |
| Especificação | **Spec Kit** (já usado) | Para features grandes: constitution → specify → plan → tasks antes de distribuir. |
| Brainstorm / planejamento | **Superpowers** (obra/superpowers) | Pacote de skills: o agente primeiro conversa para fechar a ideia, escreve um plano e só então coda com teste antes do código. Mesma linha do Akita. Checar licença antes de copiar para o repo. |
| Orquestração via GitHub | **GitHub MCP** (ou `gh` CLI) | Cada tarefa vira issue, cada agente abre a própria PR e lê o resultado do CI; você só faz merge do que ficou verde. |
| Brainstorm / ideias | skills **grilling** / **to-spec** (Matt Pocock, já usadas) | O agente faz perguntas duras antes de começar e vira a ideia em spec. Copiar para o repo só após checar a licença. |
| Contexto de código | **Serena** e **Context7** (já usados) | Navegação por símbolo e docs atualizadas: menos leitura de arquivo inteiro, menos token. |
| Notificação | **ntfy** | Aviso no celular quando um dispatch termina (já suportado pelo `dispatch`). |
| Acesso remoto | **Tailscale** + **Termius** | SSH na VPS sem expor porta, e pelo celular. |

## 9. Pendências e decisões em aberto

- **Juntar `caveman`, `ponytail` e `kore-fix`?** As três pedem mudança mínima. Juntar economiza a
  descrição de duas skills em toda sessão. Não foi feito: decidir antes, porque as três são usadas hoje.
- `kore-fix` e `kore-validate` citam `node scripts/agent-*.mjs`, que só existem no projeto Kore.
  Em outros projetos o agente vai procurar scripts que não existem.
- `ux-writing` e `ux-writing-skill` parecem duplicadas (o `name` da segunda é `ux-writing`).
- A skill `rtk` foi escrita para Windows/Command Code; no Linux o `rtk init` instala os hooks e a
  skill vira reforço.
- O Command Code não está no `dispatch` porque o modo headless dele não foi verificado. Dá para
  adicionar com `DISPATCH_CMD_COMMANDCODE="<comando>"`.
- Gemini fora do `ai-usagebar`.
- Ler o benchmark Planner + Executor do Akita para decidir qual modelo planeja e qual executa.
