# Personal Agent Skills

Catálogo pessoal de skills e documentação do ambiente multiagente usado no meu desenvolvimento.

Uma fonte única de skills e regras para Claude Code, Codex, Gemini CLI, OpenCode, Command Code e AGY,
pronta para a VPS Linux. Arquitetura e decisões: [`docs/orquestracao-multiagente.md`](docs/orquestracao-multiagente.md).

## Início rápido (VPS Linux)

    git clone https://github.com/natanmassuia/personal-agent-skills.git ~/personal-agent-skills
    cd ~/personal-agent-skills
    ./install/install.sh --tools     # skills + regras globais + ferramentas que faltam
    ./install/install.sh --doctor    # confere o que está instalado e ligado
    cockpit                          # tmux com Claude Squad, consumo e logs

Atualizar depois: `git pull && ./install/install.sh`.

Este repositório mantém as skills próprias do projeto e, quando reutiliza skills de terceiros, preserva a atribuição e a licença de origem (ver "Skills de terceiros incluídas").

## Skills próprias

| Skill | Finalidade |
|---|---|
| `dispatch` | Orquestrar Claude, Codex, Gemini e OpenCode em paralelo, cada um numa worktree, em headless, recebendo só o resultado |
| `test-gate` | Definição de pronto: só termina com os testes afetados passando; bug ganha teste de regressão antes |
| `caveman` | Reduzir implementações à forma mais simples e direta |
| `design-motion-principles` | Criar e auditar motion/animação de UI com propósito e acessibilidade |
| `e2e-validator` | Auditar cobertura e fluxos end-to-end |
| `kore-fix` | Executar correções pequenas e focadas |
| `kore-report` | Produzir relatórios técnicos estruturados |
| `kore-validate` | Executar validação progressiva por risco |
| `performance-audit` | Identificar gargalos e caminhos lentos |
| `ponytail` | Aplicar mudanças completas com o menor escopo e código possível |
| `rtk` | Reduzir ruído na saída de comandos de terminal |
| `security-audit` | Revisar segurança e riscos OWASP |
| `auditoria-seguranca-automacao-rede` | Auditar sistemas que automatizam firewalls e equipamentos de rede; autoria de Thiago |
| `security-source-audit` | Auditoria de fonte para apps internos/vibecoded — automação de rede, credenciais de equipamento, injeção de comando/SSH, hardening operacional |
| `ui-polish` | Revisar consistência visual e acessibilidade |
| `ui-ux-pro-max` | Buscar base de conhecimento UI/UX e gerar design systems por stack |
| `ux-writing-skill` | Melhorar textos, mensagens e microcopy |

`security-audit` e `security-source-audit` são complementares: o primeiro revisa segurança de aplicação contra OWASP Top 10; o segundo audita a fonte de sistemas internos/vibecoded (credenciais de equipamento, automação de rede, injeção de comando/SSH) com evidência por arquivo/linha.

As skills ficam em:

    skills/<nome-da-skill>/SKILL.md

## Migração do ambiente local

O catálogo inclui as skills instaladas em `~/.agents/skills/`, as skills próprias adicionais do Claude Code e as skills do OpenCode. O CommandCode usa a instalação de skills do Claude Code neste ambiente. Skills que já existiam no repositório foram mantidas; `ponytail` e `rtk` foram sincronizadas com as cópias locais.

## Agentes suportados

| Agente | Integração de skills |
|---|---|
| OpenAI Codex CLI | `.agents/skills/` |
| OpenCode | `.agents/skills/` |
| Antigravity CLI — AGY | `.agents/skills/` |
| Claude Code / Command Code | `.claude/skills/` |
| Gemini CLI | regras em `~/.gemini/GEMINI.md`; usado pelo `dispatch` |

O diretório compartilhado preferencial no workspace é:

    .agents/skills/

## Stack agentic

### Serena

Fornece navegação semântica por símbolos, referências, implementações e diagnósticos usando Language Server Protocol.

Responsabilidade:

    entender a estrutura e os símbolos do projeto

Configuração reproduzível:

    .serena/project.yml
    .serena/memories/

Estado exclusivamente local:

    .serena/cache/
    .serena/project.local.yml

### Context7

Consulta documentação atual e específica da versão das dependências.

Responsabilidade:

    consultar APIs e documentação atual de bibliotecas externas

Ferramentas MCP:

    resolve-library-id
    query-docs

Endpoint remoto:

    https://mcp.context7.com/mcp

### AI Memory

Mantém conhecimento compartilhado e continuidade entre Codex, OpenCode e AGY.

Responsabilidade:

    memória durável
    briefing
    handoff
    recuperação entre sessões

Configuração do projeto:

    .ai-memory.toml

Tokens, bancos locais, histórico e estado privado não devem ser versionados.

### Spec Kit

Fornece desenvolvimento orientado por especificação.

Fluxo principal:

    constitution
    → specify
    → clarify
    → plan
    → tasks
    → analyze
    → implement

Artefatos das features:

    specs/<feature>/

Infraestrutura do workflow:

    .specify/

### Ponytail

Adiciona hooks e disciplina operacional aos agentes.

Modo utilizado:

    PONYTAIL_DEFAULT_MODE=lite

### AI Jail

Executa os agentes em sandbox com Landlock, limitando leitura e escrita aos caminhos autorizados.

Wrappers, mapas e configurações do jail são locais e não devem ser versionados.

### Orquestração

- **Claude Squad** (`cs`): sessões de agentes em tmux + git worktree, numa tela só. Perfis em `config/claude-squad.profiles.json`.
- **skill `dispatch`**: o agente principal divide a tarefa e manda as partes para outras CLIs em headless.
- **skill `test-gate`**: quem revisa são os testes, não outro agente.
- **ai-usagebar**: consumo das assinaturas (`ai-usagebar-tui`, roda via SSH).
- **`scripts/cockpit.sh`** (`cockpit`): abre o tmux com Squad, consumo e logs.

Regras comuns a todos os agentes: [`config/AGENTS.global.md`](config/AGENTS.global.md).

### RTK

Reduz a saída de comandos de terminal e o consumo de contexto pelos agentes.

A telemetria deve permanecer desabilitada.

## Skills externas utilizadas

### Engineering workflow skills

Conjunto associado ao workflow de engenharia de Matt Pocock:

    code-review
    codebase-design
    domain-modeling
    grill-with-docs
    grilling
    implement
    to-spec
    to-tickets

### GitHub Spec Kit

Skills geradas pelo GitHub Spec Kit:

    speckit-analyze
    speckit-checklist
    speckit-clarify
    speckit-constitution
    speckit-git-commit
    speckit-git-feature
    speckit-git-initialize
    speckit-git-remote
    speckit-git-validate
    speckit-implement
    speckit-plan
    speckit-specify
    speckit-tasks
    speckit-taskstoissues

### AI Memory routing skills

Skills gerenciadas pelo AI Memory:

    ai-memory-durable-pages
    ai-memory-handoff
    ai-memory-learning-maintenance
    ai-memory-retrieval
    ai-memory-routing-install

Esses três conjuntos (Matt Pocock, GitHub Spec Kit, AI Memory) não são copiados para `skills/` sem verificação explícita da licença do projeto upstream.

### Skills de terceiros incluídas (com atribuição)

Copiadas para `skills/` preservando autor e licença de origem no frontmatter de cada `SKILL.md` (`metadata.author` / `license`):

| Skill | Autor | Licença |
|---|---|---|
| `supabase-postgres-best-practices` | Supabase | MIT |
| `vercel-composition-patterns` | Vercel | MIT |
| `vercel-react-best-practices` | Vercel | MIT |
| `web-design-guidelines` | Vercel | não declarada no upstream |
| `writing-guidelines` | Vercel | não declarada no upstream |
| `find-skills` | Anthropic | não declarada no upstream |
| `differential-review` | Trail of Bits / Anthropic | não declarada no upstream |

As três MIT podem ser redistribuídas livremente mantendo o aviso de licença. As quatro sem licença declarada são mantidas como espelho das versões instaladas no ambiente; se o upstream publicar termos restritivos, remova-as.

## Instalação das skills próprias

Linux ou macOS (`install/install.sh`):

    ./install/install.sh                   # global: liga cada skill em ~/.agents, ~/.claude e ~/.config/opencode
                                           #         e liga config/AGENTS.global.md como regra de todos os agentes
    ./install/install.sh --project ~/app   # só dentro de um projeto (ignorado pelo git via .git/info/exclude)
    ./install/install.sh --tools           # tmux, bubblewrap, Claude Squad, RTK, AI Memory, AI Jail, ai-usagebar
    ./install/install.sh --doctor          # diagnóstico

O instalador usa links, então `git pull` atualiza todos os agentes. Nada é apagado: o que já existia no
destino vira `<nome>.bak-<data>`. As skills são ligadas uma a uma para não esconder as que o Spec Kit e
o AI Memory instalam nas mesmas pastas.

Windows PowerShell:

    git clone https://github.com/natanmassuia/personal-agent-skills.git
    cd personal-agent-skills
    .\install\install-opencode.ps1 -TargetProjectPath "E:\Projects\my-app"
    .\install\install-codex.ps1

## Manifesto automático

Os agentes podem consultar:

    agent-install.json
    agent-install.schema.json

O manifesto informa diretórios de origem, destinos suportados e alterações adicionais necessárias.

## Validação

Windows:

    .\scripts\validate-skills.ps1

Linux:

    ./scripts/validate-skills.sh
    git diff --check

## Segurança

Nunca versionar:

    .env
    tokens OAuth
    API keys
    credenciais MCP
    histórico de conversas
    bancos locais de memória
    caches de agentes
    configurações pessoais
    arquivos de autenticação

Antes de cada commit:

    git status --short
    git diff --check
    git diff --cached

## Relação com o workspace

Este repositório é a fonte das skills próprias.

O workspace onde elas são usadas contém a instalação efetiva e as configurações específicas:

    .agents/skills/
    .ai-memory.toml
    .serena/
    .specify/
    AGENTS.md
