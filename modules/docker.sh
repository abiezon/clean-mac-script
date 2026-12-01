#!/usr/bin/env bash
# Docker analyzer and cleaner (cache, orphan containers, orphan volumes, unused images)

clean_docker() {
  header "Docker: Análise e Limpeza"

  if ! command -v docker >/dev/null 2>&1; then
    warn "Docker CLI não encontrado. Pulando."
    return 0
  fi

  if ! docker info >/dev/null 2>&1; then
    warn "Docker daemon não está rodando. Inicie o Docker Desktop/OrbStack/Colima e tente novamente."
    return 0
  fi

  info "Uso atual de disco pelo Docker:"
  docker system df
  echo ""

  local stopped_containers dangling_images orphan_volumes
  stopped_containers="$(docker ps -aq -f status=exited -f status=created 2>/dev/null | wc -l | tr -d ' ')"
  dangling_images="$(docker images -q -f dangling=true 2>/dev/null | wc -l | tr -d ' ')"
  orphan_volumes="$(docker volume ls -q -f dangling=true 2>/dev/null | wc -l | tr -d ' ')"

  info "Containers parados/órfãos: $stopped_containers"
  if [[ "$stopped_containers" -gt 0 ]]; then
    echo ""
    info "Último uso dos containers parados/órfãos:"
    local container_entries=()
    while IFS= read -r line; do
      [[ -n "$line" ]] && container_entries+=("$line")
    done < <(docker ps -a -f status=exited -f status=created \
      --format "{{.ID}}|{{.Names}} ({{.Image}}) — {{.Status}} [{{.Size}}]" 2>/dev/null || true)

    if select_items "Quais containers parados deseja remover?" "${container_entries[@]}"; then
      if [[ "${DRY_RUN:-false}" == "true" ]]; then
        info "[DRY-RUN] Removeria os containers selecionados."
      else
        for cid in "${SELECTED_ITEMS[@]}"; do
          docker rm "$cid" >/dev/null 2>&1 && success "Container removido: $cid" || warn "Falha ao remover container: $cid"
        done
      fi
    else
      info "Nenhum container parado removido."
    fi
    echo ""
  fi

  info "Imagens dangling:          $dangling_images"
  info "Volumes órfãos:            $orphan_volumes"

  if [[ "${DRY_RUN:-false}" == "true" ]]; then
    info "[DRY-RUN] Executaria:"
    if [[ "${AGGRESSIVE:-false}" == "true" ]]; then
      info "  - docker image prune -a -f (modo agressivo: remove todas as imagens sem container ativo)"
    else
      info "  - docker image prune -f"
    fi
    info "  - docker volume prune -f"
    info "  - docker builder prune -f"
    info "  - docker network prune -f"
    return 0
  fi

  if confirm "Limpar imagens, volumes órfãos, build cache e redes não utilizadas do Docker?"; then
    if [[ "${AGGRESSIVE:-false}" == "true" ]]; then
      docker image prune -a -f >/dev/null 2>&1 && success "Todas as imagens não utilizadas removidas (modo agressivo)"
    else
      docker image prune -f >/dev/null 2>&1 && success "Imagens dangling removidas"
    fi
    docker volume prune -f >/dev/null 2>&1 && success "Volumes órfãos removidos"
    docker builder prune -f >/dev/null 2>&1 && success "Build cache do Docker limpo"
    docker network prune -f >/dev/null 2>&1 && success "Redes não utilizadas removidas"

    echo ""
    info "Uso de disco após limpeza:"
    docker system df
  else
    info "Limpeza do Docker ignorada."
  fi
}
