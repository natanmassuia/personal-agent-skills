#!/usr/bin/env bash
# Manda uma subtarefa para outra CLI de IA, numa git worktree isolada, em modo headless.
# Devolve só o bloco "### RESULTADO" do agente; a saída completa fica no log.
#
# Uso:
#   dispatch run <agente> <slug> "<tarefa>"   # roda e espera
#   dispatch run <agente> <slug> -f tarefa.md # tarefa lida de arquivo
#   dispatch list                             # worktrees e últimos resultados
#   dispatch clean <slug>                     # remove a worktree (a branch fica)
#
# Agentes: claude | codex | gemini | opencode
#
# Variáveis opcionais:
#   DISPATCH_BASE=main          branch de partida (padrão: branch atual)
#   DISPATCH_TIMEOUT=1800       segundos até matar o agente
#   DISPATCH_JAIL=0             1 = roda dentro do ai-jail, se instalado
#   DISPATCH_NOTIFY_URL=...     URL do ntfy.sh (ou similar) para avisar no celular
#   DISPATCH_CMD_<AGENTE>=...   comando customizado; a tarefa vai como último argumento

set -euo pipefail

die() { echo "dispatch: $*" >&2; exit 1; }

ROOT="$(git rev-parse --show-toplevel 2>/dev/null)" || die "rode dentro de um repositório git"
STATE="$ROOT/.dispatch"
WT_DIR="$STATE/worktrees"
LOG_DIR="$STATE/logs"
mkdir -p "$WT_DIR" "$LOG_DIR"

# Mantém .dispatch/ fora do git sem mexer no .gitignore do projeto.
EXCLUDE="$(git -C "$ROOT" rev-parse --git-path info/exclude)"
case "$EXCLUDE" in /*) ;; *) EXCLUDE="$ROOT/$EXCLUDE" ;; esac
mkdir -p "$(dirname "$EXCLUDE")"
grep -qxF ".dispatch/" "$EXCLUDE" 2>/dev/null || echo ".dispatch/" >> "$EXCLUDE"

CONTRACT='

---
Regras desta subtarefa:
- Trabalhe só nesta pasta (uma git worktree). Não faça push, merge nem rebase.
- Siga a skill test-gate: rode os testes afetados antes de terminar.
- Faça commit das suas mudanças nesta branch com uma mensagem curta.
- Termine a resposta EXATAMENTE com este bloco, sem nada depois:

### RESULTADO
status: ok | falhou | bloqueado
testes: passou | falhou | sem-testes (comando usado)
commit: <hash curto ou "nenhum">
arquivos: <lista curta>
resumo: <até 5 linhas: o que fez e o que ficou pendente>'

agent_cmd() {
  local agent="$1" upper custom
  upper="$(printf '%s' "$agent" | tr '[:lower:]' '[:upper:]')"
  custom="DISPATCH_CMD_${upper}"
  if [ -n "${!custom:-}" ]; then
    # shellcheck disable=SC2206
    CMD=(${!custom})
    return
  fi
  case "$agent" in
    claude)   CMD=(claude -p --dangerously-skip-permissions) ;;
    codex)    CMD=(codex exec --full-auto) ;;
    gemini)   CMD=(gemini --yolo -p) ;;
    opencode) CMD=(opencode run) ;;
    *) die "agente desconhecido: $agent (use claude, codex, gemini ou opencode)" ;;
  esac
}

notify() {
  [ -n "${DISPATCH_NOTIFY_URL:-}" ] || return 0
  curl -fsS -m 10 -d "$1" "$DISPATCH_NOTIFY_URL" >/dev/null 2>&1 || true
}

cmd_run() {
  [ $# -ge 3 ] || die "uso: dispatch run <agente> <slug> \"<tarefa>\" | -f arquivo"
  local agent="$1" slug="$2" task
  shift 2
  if [ "$1" = "-f" ]; then
    [ -f "${2:-}" ] || die "arquivo de tarefa não encontrado: ${2:-}"
    task="$(cat "$2")"
  else
    task="$*"
  fi
  [[ "$slug" =~ ^[a-z0-9][a-z0-9-]*$ ]] || die "slug inválido: use letras minúsculas, números e hífen"
  agent_cmd "$agent"
  command -v "${CMD[0]}" >/dev/null 2>&1 || die "${CMD[0]} não está instalado"

  local wt="$WT_DIR/$slug" branch="agent/$slug" log="$LOG_DIR/$slug.log"
  local base="${DISPATCH_BASE:-$(git -C "$ROOT" rev-parse --abbrev-ref HEAD)}"

  if [ ! -d "$wt" ]; then
    if git -C "$ROOT" show-ref --verify --quiet "refs/heads/$branch"; then
      git -C "$ROOT" worktree add -q "$wt" "$branch"
    else
      git -C "$ROOT" worktree add -q -b "$branch" "$wt" "$base"
    fi
  fi

  if [ "${DISPATCH_JAIL:-0}" = "1" ] && command -v ai-jail >/dev/null 2>&1; then
    CMD=(ai-jail -- "${CMD[@]}")
  fi

  echo "[dispatch] $agent -> $branch (log: ${log#"$ROOT"/})" >&2
  local rc=0
  (
    cd "$wt"
    timeout "${DISPATCH_TIMEOUT:-1800}" "${CMD[@]}" "$task$CONTRACT" </dev/null
  ) >"$log" 2>&1 || rc=$?

  local result
  result="$(awk '/^### RESULTADO/{found=1; buf=""} found{buf=buf $0 "\n"} END{printf "%s", buf}' "$log")"
  if [ -z "$result" ]; then
    result="### RESULTADO
status: falhou
testes: desconhecido
commit: nenhum
arquivos: ?
resumo: o agente terminou sem o bloco de resultado (código de saída $rc). Veja ${log#"$ROOT"/}"
  fi

  printf '%s\n' "$result" > "$LOG_DIR/$slug.result"
  echo "## $slug ($agent, branch $branch)"
  printf '%s\n' "$result"
  notify "dispatch $slug ($agent): $(printf '%s' "$result" | sed -n 's/^status: //p' | head -n1)"
  return 0
}

cmd_list() {
  git -C "$ROOT" worktree list | grep "$WT_DIR" || echo "nenhuma worktree do dispatch"
  for r in "$LOG_DIR"/*.result; do
    [ -e "$r" ] || continue
    printf '%s: %s\n' "$(basename "$r" .result)" "$(sed -n 's/^status: //p' "$r" | head -n1)"
  done
}

cmd_clean() {
  local slug="${1:?informe o slug}"
  git -C "$ROOT" worktree remove "$WT_DIR/$slug"
  echo "worktree removida; a branch agent/$slug continua para revisão/merge"
}

case "${1:-}" in
  run)   shift; cmd_run "$@" ;;
  list)  cmd_list ;;
  clean) shift; cmd_clean "$@" ;;
  *) sed -n '2,20p' "$0" | sed 's/^# \{0,1\}//'; exit 1 ;;
esac
