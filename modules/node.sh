#!/usr/bin/env bash
# Node.js & package manager caches + stale node_modules cleaner

clean_node() {
  header "Node.js & Package Manager Caches"

  local pm_entries=()

  if command -v npm >/dev/null 2>&1; then
    local npm_cache_dir
    npm_cache_dir="$(npm config get cache 2>/dev/null || echo "$HOME/.npm")"
    if [[ -d "$npm_cache_dir" ]]; then
      pm_entries+=("npm|npm cache ($(path_size "$npm_cache_dir")) — $npm_cache_dir")
    fi
  fi

  if command -v yarn >/dev/null 2>&1; then
    local yarn_cache_dir="$HOME/Library/Caches/Yarn"
    if [[ -d "$yarn_cache_dir" ]]; then
      pm_entries+=("yarn|Yarn cache ($(path_size "$yarn_cache_dir")) — $yarn_cache_dir")
    fi
  fi

  if command -v pnpm >/dev/null 2>&1; then
    local pnpm_store="$HOME/Library/pnpm/store"
    if [[ -d "$pnpm_store" ]]; then
      pm_entries+=("pnpm|pnpm store ($(path_size "$pnpm_store")) — $pnpm_store")
    fi
  fi

  local bun_cache="$HOME/.bun/install/cache"
  if [[ -d "$bun_cache" ]]; then
    pm_entries+=("bun|Bun cache ($(path_size "$bun_cache")) — $bun_cache")
  fi

  if [[ ${#pm_entries[@]} -gt 0 ]]; then
    if select_items "Quais caches de gerenciadores Node.js deseja limpar?" "${pm_entries[@]}"; then
      if [[ "${DRY_RUN:-false}" == "true" ]]; then
        info "[DRY-RUN] Limparia os caches selecionados."
      else
        for pm in "${SELECTED_ITEMS[@]}"; do
          case "$pm" in
            npm)  npm cache clean --force >/dev/null 2>&1 && success "Cache do npm limpo" || warn "Falha ao limpar cache do npm" ;;
            yarn) yarn cache clean >/dev/null 2>&1 && success "Cache do Yarn limpo" || warn "Falha ao limpar cache do Yarn" ;;
            pnpm) pnpm store prune >/dev/null 2>&1 && success "Store do pnpm otimizada" || warn "Falha ao fazer prune do pnpm" ;;
            bun)  safe_clean_path "$bun_cache" "Bun cache" ;;
          esac
        done
      fi
    else
      info "Caches de gerenciadores Node.js mantidos."
    fi
  fi

  # Stale node_modules in ~/Projects (optional, only if dir exists)
  local projects_dir="${PROJECTS_DIR:-$HOME/Projects}"
  if [[ -d "$projects_dir" ]]; then
    info "Procurando pastas node_modules em $projects_dir..."
    local found_dirs=()
    while IFS= read -r dir; do
      found_dirs+=("$dir")
    done < <(find "$projects_dir" -maxdepth 4 -type d -name "node_modules" -prune 2>/dev/null)

    if [[ ${#found_dirs[@]} -eq 0 ]]; then
      info "Nenhuma pasta node_modules encontrada em $projects_dir."
    else
      info "Encontradas ${#found_dirs[@]} pastas node_modules:"
      local entries=()
      for d in "${found_dirs[@]}"; do
        entries+=("$d|$d ($(path_size "$d"))")
      done
      if select_items "Quais pastas node_modules deseja remover?" "${entries[@]}"; then
        if [[ "${DRY_RUN:-false}" == "true" ]]; then
          info "[DRY-RUN] Removeria as pastas node_modules selecionadas."
        else
          for d in "${SELECTED_ITEMS[@]}"; do
            safe_clean_path "$d" "node_modules"
          done
        fi
      else
        info "Pastas node_modules mantidas."
      fi
    fi
  fi
}
