#!/usr/bin/env bash
# Valida as skills: SKILL.md presente, frontmatter com name/description,
# name igual ao nome da pasta e nenhum segredo aparente.
# Uso: ./scripts/validate-skills.sh [diretório-das-skills]

set -uo pipefail

SKILLS_DIR="${1:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../skills" && pwd)}"
errors=0
warnings=0

err()  { printf '  \033[31mERRO\033[0m %s\n' "$*"; errors=$((errors + 1)); }
warn() { printf '  \033[33mAVISO\033[0m %s\n' "$*"; warnings=$((warnings + 1)); }

# Padrões de valores reais, não só da palavra (evita falso positivo em texto explicativo).
secret_re='(sk-[A-Za-z0-9]{20,}|ghp_[A-Za-z0-9]{30,}|github_pat_[A-Za-z0-9_]{30,}|AKIA[0-9A-Z]{16}|xox[baprs]-[A-Za-z0-9-]{10,}|-----BEGIN [A-Z ]*PRIVATE KEY-----)'

count=0
for dir in "$SKILLS_DIR"/*/; do
  name="$(basename "$dir")"
  count=$((count + 1))
  file="$dir/SKILL.md"

  if [ ! -f "$file" ]; then
    err "$name: falta SKILL.md"
    continue
  fi

  if [ "$(head -n1 "$file")" != "---" ]; then
    err "$name: SKILL.md sem frontmatter YAML"
    continue
  fi

  front="$(awk 'NR==1{next} /^---$/{exit} {print}' "$file")"
  fm_name="$(printf '%s\n' "$front" | sed -n 's/^name:[[:space:]]*//p' | head -n1 | tr -d '"'"'")"
  printf '%s\n' "$front" | grep -q '^description:' || err "$name: frontmatter sem description"
  if [ -z "$fm_name" ]; then
    err "$name: frontmatter sem name"
  elif [ "$fm_name" != "$name" ]; then
    warn "$name: name no frontmatter é '$fm_name'"
  fi

  while IFS= read -r hit; do
    warn "$name: possível segredo em ${hit#"$dir"}"
  done < <(grep -rIlE "$secret_re" "$dir" 2>/dev/null)

  find "$dir" -name '*.sh' -type f ! -perm -u+x 2>/dev/null | while IFS= read -r s; do
    echo "  AVISO $name: script sem permissão de execução: ${s#"$dir"}"
  done
done

echo
echo "Skills: $count | erros: $errors | avisos: $warnings"
[ "$errors" -eq 0 ]
