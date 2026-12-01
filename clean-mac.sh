#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VERSION="$(cat "$SCRIPT_DIR/VERSION" 2>/dev/null || echo "0.0.0")"

# Load utilities and modules
source "$SCRIPT_DIR/lib/utils.sh"
source "$SCRIPT_DIR/modules/node.sh"
source "$SCRIPT_DIR/modules/ai_caches.sh"
source "$SCRIPT_DIR/modules/docker.sh"
source "$SCRIPT_DIR/modules/devtools.sh"
source "$SCRIPT_DIR/modules/system.sh"

DRY_RUN="false"
AUTO_YES="false"
AGGRESSIVE="false"
ONLY_MODULE=""

usage() {
  cat <<EOF
Uso: $(basename "$0") [opções]

Script de limpeza e higienização para macOS.

Opções:
  -n, --dry-run         Simula a limpeza sem remover nada
  -y, --yes             Confirma automaticamente todas as limpezas
  -a, --aggressive      Modo agressivo (ex.: remove todas as imagens Docker sem container ativo)
  -o, --only <módulo>   Executa apenas um módulo: node | ai | docker | devtools | system
  -V, --version         Exibe a versão do script
  -h, --help            Exibe esta ajuda

Exemplos:
  $(basename "$0") --dry-run
  $(basename "$0") --only docker --aggressive
  $(basename "$0") -y
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    -n|--dry-run)
      DRY_RUN="true"
      shift
      ;;
    -y|--yes)
      AUTO_YES="true"
      shift
      ;;
    -a|--aggressive)
      AGGRESSIVE="true"
      shift
      ;;
    -o|--only)
      ONLY_MODULE="${2:-}"
      if [[ -z "$ONLY_MODULE" ]]; then
        error "A opção --only requer um nome de módulo (node | ai | docker | devtools | system)."
        exit 1
      fi
      shift 2
      ;;
    -V|--version)
      echo "clean-mac-script v$VERSION"
      exit 0
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      error "Opção desconhecida: $1"
      usage
      exit 1
      ;;
  esac
done

export DRY_RUN AUTO_YES AGGRESSIVE

main() {
  header "Clean Mac Script"
  if [[ "$DRY_RUN" == "true" ]]; then
    warn "Modo DRY-RUN ativo: nenhum arquivo será removido."
  fi
  if [[ "$AGGRESSIVE" == "true" ]]; then
    warn "Modo AGRESSIVO ativo."
  fi

  local disk_before disk_before_kb
  disk_before="$(df -h / | awk 'NR==2 {print $4}')"
  disk_before_kb="$(df -k / | awk 'NR==2 {print $4}')"
  info "Espaço livre em disco antes: $disk_before"

  case "$ONLY_MODULE" in
    "")
      clean_node
      clean_ai_caches
      clean_docker
      clean_devtools
      clean_system
      ;;
    node)
      clean_node
      ;;
    ai)
      clean_ai_caches
      ;;
    docker)
      clean_docker
      ;;
    devtools)
      clean_devtools
      ;;
    system)
      clean_system
      ;;
    *)
      error "Módulo inválido: '$ONLY_MODULE'. Use: node, ai, docker, devtools ou system."
      exit 1
      ;;
  esac

  if [[ "$DRY_RUN" == "true" ]]; then
    success "Análise (DRY-RUN) concluída!"
    return 0
  fi

  local disk_after disk_after_kb reclaimed_kb
  disk_after="$(df -h / | awk 'NR==2 {print $4}')"
  disk_after_kb="$(df -k / | awk 'NR==2 {print $4}')"
  reclaimed_kb=$(( disk_after_kb - disk_before_kb ))
  if (( reclaimed_kb < 0 )); then
    reclaimed_kb=0
  fi

  header "Resumo"
  info "Espaço livre antes:      $disk_before"
  info "Espaço recuperado:       $(format_kb "$reclaimed_kb")"
  info "Novo espaço disponível:  $disk_after"
  success "Higienização concluída!"
}

main
