#!/usr/bin/env bash
# Abre (ou retoma) a sessão tmux "agents" com tudo que precisa para orquestrar:
#   janela 1: Claude Squad (sessões dos agentes)
#   janela 2: ai-usagebar-tui (consumo das assinaturas)
#   janela 3: logs do dispatch
# Uso: cockpit [diretório-do-projeto]

set -euo pipefail

SESSION="agents"
DIR="${1:-$PWD}"

if ! command -v tmux >/dev/null 2>&1; then
  echo "tmux não encontrado. Rode: ./install/install.sh --tools" >&2
  exit 1
fi

if ! tmux has-session -t "$SESSION" 2>/dev/null; then
  tmux new-session -d -s "$SESSION" -n squad -c "$DIR"
  if command -v cs >/dev/null 2>&1; then
    tmux send-keys -t "$SESSION:squad" "cs" C-m
  else
    tmux send-keys -t "$SESSION:squad" "echo 'claude-squad (cs) não instalado'" C-m
  fi

  tmux new-window -t "$SESSION" -n consumo -c "$DIR"
  if command -v ai-usagebar-tui >/dev/null 2>&1; then
    tmux send-keys -t "$SESSION:consumo" "ai-usagebar-tui" C-m
  else
    tmux send-keys -t "$SESSION:consumo" "echo 'ai-usagebar não instalado'" C-m
  fi

  tmux new-window -t "$SESSION" -n logs -c "$DIR"
  tmux send-keys -t "$SESSION:logs" \
    "mkdir -p .dispatch/logs && tail -F .dispatch/logs/*.log 2>/dev/null || echo 'sem logs ainda'" C-m

  tmux select-window -t "$SESSION:squad"
fi

if [ -n "${TMUX:-}" ]; then
  tmux switch-client -t "$SESSION"
else
  tmux attach -t "$SESSION"
fi
