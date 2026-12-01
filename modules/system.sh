#!/usr/bin/env bash
# macOS System, Trash, Logs, App Caches & Time Machine snapshots cleaner

clean_system() {
  header "Sistema macOS, Lixeira & Apps"

  local sys_targets=(
    "$HOME/.Trash|Lixeira do Usuário"
    "$HOME/Library/Logs|Logs de Aplicativos"
    "$HOME/Library/Application Support/Code/Cache|VS Code Cache"
    "$HOME/Library/Application Support/Code/CachedData|VS Code CachedData"
    "$HOME/Library/Caches/Google/Chrome|Google Chrome Cache"
    "$HOME/Library/Caches/Slack|Slack Cache"
    "$HOME/Library/Caches/Spotify|Spotify Cache"
  )

  local existing=()
  for entry in "${sys_targets[@]}"; do
    local path="${entry%%|*}"
    local label="${entry##*|}"
    if [[ -e "$path" ]]; then
      existing+=("$path|$label ($(path_size "$path")) — $path")
    fi
  done

  if [[ ${#existing[@]} -gt 0 ]]; then
    if select_items "Quais itens de sistema e apps deseja limpar?" "${existing[@]}"; then
      if [[ "${DRY_RUN:-false}" == "true" ]]; then
        info "[DRY-RUN] Limparia os itens de sistema selecionados."
      else
        for path in "${SELECTED_ITEMS[@]}"; do
          if [[ "$path" == "$HOME/.Trash" || "$path" == "$HOME/Library/Logs" ]]; then
            safe_clean_contents "$path" "$path"
          else
            safe_clean_path "$path" "$path"
          fi
        done
      fi
    else
      info "Limpeza de sistema e apps ignorada."
    fi
  fi

  # Time Machine local snapshots
  if command -v tmutil >/dev/null 2>&1; then
    local snapshots
    snapshots="$(tmutil listlocalsnapshots / 2>/dev/null | grep -c "com.apple.TimeMachine" || true)"
    if [[ "$snapshots" -gt 0 ]]; then
      info "Snapshots locais do Time Machine encontrados: $snapshots"
      if [[ "${DRY_RUN:-false}" == "true" ]]; then
        info "[DRY-RUN] Executaria: tmutil thinlocalsnapshots / 10000000000 4"
      elif confirm "Reduzir snapshots locais do Time Machine para liberar espaço?"; then
        tmutil thinlocalsnapshots / 10000000000 4 >/dev/null 2>&1 && success "Snapshots locais reduzidos" || warn "Não foi possível reduzir snapshots (pode exigir sudo)"
      fi
    fi
  fi
}
