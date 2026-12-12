# Regras globais dos agentes

Fonte única: `personal-agent-skills/config/AGENTS.global.md`. O `install/install.sh` liga este arquivo como
`~/.claude/CLAUDE.md`, `~/.codex/AGENTS.md`, `~/.config/opencode/AGENTS.md` e `~/.gemini/GEMINI.md`.
Edite aqui e rode `git pull` na VPS: todos os agentes passam a seguir a mesma versão.

## Idioma

Responda em português do Brasil. Código, commits e nomes técnicos podem ficar em inglês.

## Skills

As skills ficam em `~/.agents/skills/<nome>/SKILL.md` (o Claude Code lê a mesma pasta por `~/.claude/skills`).
Antes de usar uma skill, leia o `SKILL.md` dela.

Padrões ativos em toda tarefa de código:

- `ponytail` em modo `lite`: a menor mudança que resolve a tarefa inteira.
- `rtk`: prefixe comandos de saída longa com `rtk` (git, testes, linters, logs).
- `test-gate`: a tarefa só termina com os testes afetados passando.

## Definição de pronto

1. Bug: escreva primeiro um teste que reproduz o bug, depois corrija.
2. Feature: cubra o comportamento novo com teste.
3. Rode os testes afetados. Vermelho = não terminou.
4. Nunca apague, pule ou afrouxe um teste para ele passar. Se o teste está errado, diga por quê.
5. Se o projeto não tem testes, diga isso no resultado em vez de declarar sucesso.

## Trabalho em paralelo

Quando receber uma tarefa pela skill `dispatch`, trabalhe só na worktree recebida, não faça push nem merge,
e termine com o bloco `### RESULTADO` descrito em `~/.agents/skills/dispatch/SKILL.md`.

## Memória

Se o AI Memory estiver disponível, consulte o contexto do projeto no início e registre decisões,
armadilhas e handoffs no fim. Não grave segredos na memória.

## Segurança

- Nunca leia, imprima ou versione `.env`, tokens, chaves ou credenciais.
- Nada de `rm -rf`, `git push --force` ou `git reset --hard` sem pedido explícito.
- Em modo YOLO, rode dentro do `ai-jail` sempre que ele estiver instalado.
