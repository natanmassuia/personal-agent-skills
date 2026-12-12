# AGENTS.md

## How to install these skills

Read [`agent-install.json`](agent-install.json) for the machine-readable manifest.

### Linux / macOS (preferred)

    ./install/install.sh            # global: symlinks each skill + global rules for every agent
    ./install/install.sh --project <dir>
    ./install/install.sh --tools    # tmux, Claude Squad, RTK, AI Memory, AI Jail, ai-usagebar
    ./install/install.sh --doctor

### Windows

1. Copy each skill directory into the target project under `.agents/skills/` (Codex/AGY), `.opencode/skills/` (OpenCode) or `.claude/skills/` (Claude Code), or run the scripts in `install/*.ps1`
2. For OpenCode: add `"permission": { "skill": { "*": "allow" } }` to `opencode.json`
3. For Codex/Cline/Roo: add the `<!-- KORE_AGENT_SKILLS_START -->...<!-- KORE_AGENT_SKILLS_END -->` block to `AGENTS.md`

### Skill format

Each skill lives in `skills/<name>/SKILL.md` with:
- YAML frontmatter: `name` (same as the folder), `description`, optional `compatibility`
- Markdown body: `## Purpose`, `## Rules`, `## Process`, `## Output`
- Helper scripts go in `skills/<name>/scripts/` and must be executable

## Working on this repo

- Global agent rules live in `config/AGENTS.global.md`. Keep it short: it is loaded in every session of every agent.
- Validate before committing: `./scripts/validate-skills.sh` and `shellcheck install/*.sh scripts/*.sh skills/*/scripts/*.sh`.
- Never commit secrets, tokens, local memory databases or agent state.
- Architecture and decisions: `docs/orquestracao-multiagente.md`.
