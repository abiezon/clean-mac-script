#!/usr/bin/env bash
# Shared utility functions for clean-mac-script

# Colors
if [[ -t 1 ]]; then
  RED='\033[0;31m'
  GREEN='\033[0;32m'
  YELLOW='\033[1;33m'
  BLUE='\033[0;34m'
  CYAN='\033[0;36m'
  BOLD='\033[1m'
  NC='\033[0m'
else
  RED=''
  GREEN=''
  YELLOW=''
  BLUE=''
  CYAN=''
  BOLD=''
  NC=''
fi

info()    { printf "${BLUE}[INFO]${NC} %s\n" "$*"; }
success() { printf "${GREEN}[OK]${NC} %s\n" "$*"; }
warn()    { printf "${YELLOW}[WARN]${NC} %s\n" "$*"; }
error()   { printf "${RED}[ERROR]${NC} %s\n" "$*" >&2; }
header()  { printf "\n${BOLD}${CYAN}=== %s ===${NC}\n" "$*"; }

# Return human-readable size of a path (file or directory)
path_size() {
  local target="$1"
  if [[ -e "$target" ]]; then
    local size
    size="$(du -sh "$target" 2>/dev/null | awk '{print $1}' || true)"
    echo "${size:-0B}"
  else
    echo "0B"
  fi
}

# Prompt user for confirmation unless AUTO_YES=true
confirm() {
  local prompt="${1:-Deseja continuar?}"
  if [[ "${AUTO_YES:-false}" == "true" ]]; then
    return 0
  fi
  printf "${YELLOW}%s [s/N]: ${NC}" "$prompt"
  read -r reply
  [[ "$reply" =~ ^[sSyY]$ ]]
}

# Safely remove contents of a directory or a file, respecting DRY_RUN
safe_clean_path() {
  local target="$1"
  local label="${2:-$target}"

  if [[ ! -e "$target" ]]; then
    return 0
  fi

  local size
  size="$(path_size "$target")"

  if [[ "${DRY_RUN:-false}" == "true" ]]; then
    info "[DRY-RUN] Limparia $label ($target) — $size"
    return 0
  fi

  if rm -rf "$target" 2>/dev/null; then
    success "Limpo: $label ($size)"
  else
    warn "Não foi possível limpar completamente: $label ($target)"
  fi
}

# Safely remove only the contents inside a directory (preserving the directory itself)
safe_clean_contents() {
  local target="$1"
  local label="${2:-$target}"

  if [[ ! -d "$target" ]]; then
    return 0
  fi

  local size
  size="$(path_size "$target")"

  if [[ "${DRY_RUN:-false}" == "true" ]]; then
    info "[DRY-RUN] Limparia conteúdo de $label ($target) — $size"
    return 0
  fi

  if find "$target" -mindepth 1 -maxdepth 1 -exec rm -rf {} + 2>/dev/null; then
    success "Conteúdo limpo: $label ($size)"
  else
    warn "Não foi possível limpar todo o conteúdo de: $label ($target)"
  fi
}

# Interactive multi-select from a list of "value|display_label" entries.
# Populates global array SELECTED_ITEMS with the chosen values.
select_items() {
  local prompt_title="$1"
  shift
  local entries=("$@")
  SELECTED_ITEMS=()

  if [[ ${#entries[@]} -eq 0 ]]; then
    return 1
  fi

  local i=1
  for entry in "${entries[@]}"; do
    local display="${entry#*|}"
    printf "  ${CYAN}%2d)${NC} %s\n" "$i" "$display"
    ((i++))
  done

  if [[ "${DRY_RUN:-false}" == "true" ]]; then
    return 0
  fi

  if [[ "${AUTO_YES:-false}" == "true" ]]; then
    for entry in "${entries[@]}"; do
      SELECTED_ITEMS+=("${entry%%|*}")
    done
    return 0
  fi

  echo ""
  printf "${YELLOW}%s${NC}\n" "$prompt_title"
  printf "${YELLOW}Digite os números (ex: 1 3), 't' para TODOS, ou Enter para pular: ${NC}"
  read -r reply

  if [[ -z "$reply" || "$reply" == "0" ]]; then
    return 1
  fi

  if [[ "$reply" =~ ^[tTaA]$ ]]; then
    for entry in "${entries[@]}"; do
      SELECTED_ITEMS+=("${entry%%|*}")
    done
    return 0
  fi

  reply="${reply//,/ }"
  for token in $reply; do
    if [[ "$token" =~ ^[0-9]+$ ]] && (( token >= 1 && token <= ${#entries[@]} )); then
      local idx=$((token - 1))
      SELECTED_ITEMS+=("${entries[$idx]%%|*}")
    else
      warn "Opção inválida ignorada: $token"
    fi
  done

  [[ ${#SELECTED_ITEMS[@]} -gt 0 ]]
}

# Format kilobytes into human-readable string (KB, MB, GB)
format_kb() {
  local kb="${1:-0}"
  if (( kb <= 0 )); then
    echo "0B"
  elif (( kb >= 1048576 )); then
    awk -v k="$kb" 'BEGIN {printf "%.2f GB", k/1048576}'
  elif (( kb >= 1024 )); then
    awk -v k="$kb" 'BEGIN {printf "%.2f MB", k/1024}'
  else
    echo "${kb} KB"
  fi
}
