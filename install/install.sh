#!/usr/bin/env bash
# Instalador Linux/VPS do personal-agent-skills.
#
# Uso:
#   ./install/install.sh                 # skills + regras globais (padrão)
#   ./install/install.sh --tools         # também instala as ferramentas que faltam
#   ./install/install.sh --project DIR   # liga as skills dentro de um projeto
#   ./install/install.sh --doctor        # só mostra o que está instalado
#
# O script nunca apaga nada: o que já existe no destino vira <nome>.bak-<data>.

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SKILLS_DIR="$REPO_DIR/skills"
GLOBAL_RULES="$REPO_DIR/config/AGENTS.global.md"
SQUAD_PROFILES="$REPO_DIR/config/claude-squad.profiles.json"
STAMP="$(date +%Y%m%d-%H%M%S)"

DO_GLOBAL=1
DO_TOOLS=0
DO_DOCTOR=0
PROJECT_DIR=""

say()  { printf '\033[1;36m==>\033[0m %s\n' "$*"; }
ok()   { printf '  \033[32mok\033[0m %s\n' "$*"; }
warn() { printf '  \033[33m!!\033[0m %s\n' "$*"; }
has()  { command -v "$1" >/dev/null 2>&1; }

usage() { sed -n '2,11p' "$0" | sed 's/^# \{0,1\}//'; }

while [ $# -gt 0 ]; do
  case "$1" in
    --tools) DO_TOOLS=1 ;;
    --doctor) DO_DOCTOR=1; DO_GLOBAL=0 ;;
    --project) PROJECT_DIR="${2:?informe o diretório do projeto}"; DO_GLOBAL=0; shift ;;
    -h|--help) usage; exit 0 ;;
    *) warn "opção desconhecida: $1"; usage; exit 1 ;;
  esac
  shift
done

# Liga $2 -> $1. Se $2 já existe e não aponta para $1, guarda um backup.
link() {
  local src="$1" dst="$2"
  mkdir -p "$(dirname "$dst")"
  if [ -L "$dst" ] && [ "$(readlink -f "$dst")" = "$(readlink -f "$src")" ]; then
    ok "$dst (já ligado)"
    return
  fi
  if [ -e "$dst" ] || [ -L "$dst" ]; then
    mv "$dst" "$dst.bak-$STAMP"
    warn "$dst existia; backup em $dst.bak-$STAMP"
  fi
  ln -s "$src" "$dst"
  ok "$dst -> $src"
}

# Liga cada skill do repo dentro de $1, sem tocar nas skills instaladas por outras
# ferramentas (Spec Kit, AI Memory...). Remove links quebrados que apontavam para o repo.
link_skills() {
  local dest="$1" skill name n=0
  if [ -L "$dest" ]; then
    mv "$dest" "$dest.bak-$STAMP"
    warn "$dest era um link; backup em $dest.bak-$STAMP"
  fi
  mkdir -p "$dest"
  for skill in "$SKILLS_DIR"/*/; do
    name="$(basename "$skill")"
    link "${skill%/}" "$dest/$name" >/dev/null
    n=$((n + 1))
  done
  for l in "$dest"/*; do
    if [ -L "$l" ] && [ ! -e "$l" ] && case "$(readlink "$l")" in "$SKILLS_DIR"/*) true ;; *) false ;; esac; then
      rm "$l"
      warn "removido link de skill que saiu do repo: $(basename "$l")"
    fi
  done
  ok "$dest ($n skills ligadas)"
}

install_global() {
  say "Skills globais (fonte única: $SKILLS_DIR)"
  link_skills "$HOME/.agents/skills"          # Codex, OpenCode, AGY
  link_skills "$HOME/.claude/skills"          # Claude Code / Command Code
  link_skills "$HOME/.config/opencode/skills"

  say "Regras globais (fonte única: $GLOBAL_RULES)"
  link "$GLOBAL_RULES" "$HOME/.claude/CLAUDE.md"
  link "$GLOBAL_RULES" "$HOME/.codex/AGENTS.md"
  link "$GLOBAL_RULES" "$HOME/.config/opencode/AGENTS.md"
  link "$GLOBAL_RULES" "$HOME/.gemini/GEMINI.md"

  say "Atalhos de linha de comando"
  mkdir -p "$HOME/.local/bin"
  link "$SKILLS_DIR/dispatch/scripts/dispatch.sh" "$HOME/.local/bin/dispatch"
  link "$REPO_DIR/scripts/cockpit.sh" "$HOME/.local/bin/cockpit"
  case ":$PATH:" in
    *":$HOME/.local/bin:"*) ;;
    *) warn "adicione ~/.local/bin ao PATH: echo 'export PATH=\"\$HOME/.local/bin:\$PATH\"' >> ~/.bashrc" ;;
  esac
}

install_project() {
  local dir
  dir="$(cd "$PROJECT_DIR" && pwd)"
  say "Skills no projeto $dir"
  link_skills "$dir/.agents/skills"
  link_skills "$dir/.claude/skills"
  if [ -d "$dir/.git" ]; then
    local ex="$dir/.git/info/exclude"
    local name
    for skill in "$SKILLS_DIR"/*/; do
      name="$(basename "$skill")"
      for p in ".agents/skills/$name" ".claude/skills/$name"; do
        grep -qxF "$p" "$ex" 2>/dev/null || echo "$p" >> "$ex"
      done
    done
    grep -qxF ".dispatch/" "$ex" 2>/dev/null || echo ".dispatch/" >> "$ex"
    ok "symlinks e .dispatch/ ignorados pelo git (via .git/info/exclude)"
  fi
}

apt_install() {
  local missing=()
  for pkg in "$@"; do dpkg -s "$pkg" >/dev/null 2>&1 || missing+=("$pkg"); done
  [ ${#missing[@]} -eq 0 ] && return
  if has apt-get; then
    say "apt: instalando ${missing[*]} (pede sudo)"
    sudo apt-get update -qq && sudo apt-get install -y -qq "${missing[@]}"
  else
    warn "instale manualmente: ${missing[*]}"
  fi
}

cargo_install() {
  if ! has cargo; then
    warn "cargo não encontrado; instale o Rust com: curl https://sh.rustup.rs -sSf | sh"
    return 1
  fi
  if has cargo-binstall; then cargo binstall -y "$@"; else cargo install --locked "$@"; fi
}

install_tools() {
  apt_install git tmux bubblewrap jq curl
  has gh || warn "GitHub CLI (gh) não encontrado; o Claude Squad usa ele. Veja https://cli.github.com"

  if has cs; then ok "claude-squad"; else
    say "Claude Squad"
    curl -fsSL https://raw.githubusercontent.com/smtg-ai/claude-squad/main/install.sh | bash
  fi

  if has rtk; then ok "rtk"; else
    say "RTK"
    curl -fsSL https://raw.githubusercontent.com/rtk-ai/rtk/refs/heads/master/install.sh | sh
  fi
  if has rtk; then
    has claude   && rtk init -g            >/dev/null 2>&1 || true
    has codex    && rtk init -g --codex    >/dev/null 2>&1 || true
    has opencode && rtk init -g --opencode >/dev/null 2>&1 || true
  fi

  say "AI Memory"
  if has ai-memory; then
    ai-memory upgrade || warn "ai-memory upgrade falhou; rode manualmente"
  else
    curl -fsSL https://github.com/akitaonrails/ai-memory/releases/latest/download/install.sh | sh
    warn "rode 'ai-memory setup' uma vez para configurar"
  fi
  if has ai-memory; then
    has claude   && ai-memory install-hooks --agent claude-code --apply || true
    has codex    && ai-memory install-hooks --agent codex --apply       || true
    has opencode && ai-memory install-hooks --agent opencode --apply    || true
  fi

  if has ai-jail; then ok "ai-jail"; else say "AI Jail"; cargo_install ai-jail || true; fi

  if has ai-usagebar-tui; then ok "ai-usagebar"; else
    say "ai-usagebar (consumo das assinaturas)"
    cargo_install ai-usagebar --bin ai-usagebar --bin ai-usagebar-tui || true
  fi

  configure_squad
}

configure_squad() {
  local cfg="$HOME/.claude-squad/config.json"
  say "Perfis do Claude Squad"
  has jq || { warn "jq ausente; copie $SQUAD_PROFILES para $cfg manualmente"; return; }
  mkdir -p "$(dirname "$cfg")"
  if [ -f "$cfg" ]; then
    cp "$cfg" "$cfg.bak-$STAMP"
    jq -s '.[0] * .[1]' "$cfg.bak-$STAMP" "$SQUAD_PROFILES" > "$cfg"
    ok "perfis mesclados em $cfg (backup em $cfg.bak-$STAMP)"
  else
    cp "$SQUAD_PROFILES" "$cfg"
    ok "criado $cfg"
  fi
}

doctor() {
  say "Agentes"
  for c in claude codex gemini opencode; do
    if has "$c"; then ok "$c"; else warn "$c não encontrado"; fi
  done
  say "Ferramentas"
  for c in git tmux bwrap jq gh cs rtk ai-memory ai-jail ai-usagebar-tui; do
    if has "$c"; then ok "$c"; else warn "$c não encontrado"; fi
  done
  say "Skills ligadas"
  local d total
  total="$(find "$SKILLS_DIR" -mindepth 1 -maxdepth 1 -type d | wc -l)"
  for d in "$HOME/.agents/skills" "$HOME/.claude/skills" "$HOME/.config/opencode/skills"; do
    local n
    n="$(find "$d" -mindepth 1 -maxdepth 1 -type l -lname "$SKILLS_DIR/*" 2>/dev/null | wc -l)"
    if [ "$n" -eq "$total" ]; then ok "$d ($n/$total)"; else warn "$d ($n/$total) — rode o install.sh"; fi
  done
  say "Regras globais"
  for p in "$HOME/.claude/CLAUDE.md" "$HOME/.codex/AGENTS.md" \
           "$HOME/.config/opencode/AGENTS.md" "$HOME/.gemini/GEMINI.md"; do
    if [ -L "$p" ]; then ok "$p -> $(readlink "$p")"; else warn "$p não está ligado"; fi
  done
}

[ -d "$SKILLS_DIR" ] || { echo "skills/ não encontrado em $REPO_DIR" >&2; exit 1; }

[ "$DO_GLOBAL" -eq 1 ] && install_global
[ -n "$PROJECT_DIR" ] && install_project
[ "$DO_TOOLS" -eq 1 ] && install_tools
[ "$DO_DOCTOR" -eq 1 ] && doctor

if [ "$DO_DOCTOR" -eq 0 ]; then
  echo
  say "Pronto. Para atualizar tudo depois: cd $REPO_DIR && git pull"
fi
