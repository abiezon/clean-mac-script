#!/usr/bin/env bash
# DevTools caches cleaner (Xcode, Homebrew, Python, Go, Rust, Gradle/Maven)

clean_devtools() {
  header "DevTools & Outros Gerenciadores"

  # 1. Homebrew
  if command -v brew >/dev/null 2>&1; then
    local brew_cache
    brew_cache="$(brew --cache 2>/dev/null || echo "$HOME/Library/Caches/Homebrew")"
    if [[ -d "$brew_cache" ]]; then
      info "Cache do Homebrew: $(path_size "$brew_cache") ($brew_cache)"
      if [[ "${DRY_RUN:-false}" == "true" ]]; then
        info "[DRY-RUN] Executaria: brew cleanup -s"
      elif confirm "Limpar cache do Homebrew (brew cleanup -s)?"; then
        brew cleanup -s >/dev/null 2>&1 && success "Cache do Homebrew limpo" || warn "Falha ao limpar Homebrew"
      fi
    fi
  fi

  # 2. Xcode & Simulators
  local xcode_targets=(
    "$HOME/Library/Developer/Xcode/DerivedData|Xcode DerivedData"
    "$HOME/Library/Developer/Xcode/iOS DeviceSupport|Xcode iOS DeviceSupport"
    "$HOME/Library/Developer/CoreSimulator/Caches|CoreSimulator Caches"
  )

  for entry in "${xcode_targets[@]}"; do
    local path="${entry%%|*}"
    local label="${entry##*|}"
    if [[ -e "$path" ]]; then
      info "$label: $(path_size "$path") ($path)"
      if [[ "${DRY_RUN:-false}" == "true" ]] || confirm "Limpar $label?"; then
        safe_clean_path "$path" "$label"
      fi
    fi
  done

  if command -v xcrun >/dev/null 2>&1 && [[ -d "$HOME/Library/Developer/CoreSimulator" ]]; then
    if [[ "${DRY_RUN:-false}" == "true" ]]; then
      info "[DRY-RUN] Executaria: xcrun simctl delete unavailable"
    elif confirm "Remover simuladores iOS indisponíveis (xcrun simctl delete unavailable)?"; then
      xcrun simctl delete unavailable >/dev/null 2>&1 && success "Simuladores indisponíveis removidos" || true
    fi
  fi

  # 3. Python, Go, Rust, Java caches
  local lang_targets=(
    "$HOME/.cache/pip|Python pip cache"
    "$HOME/.cache/uv|Python uv cache"
    "$HOME/.cargo/registry/cache|Rust Cargo cache"
    "$HOME/.gradle/caches|Gradle caches"
    "$HOME/.m2/repository|Maven repository cache"
  )

  local existing=()
  for entry in "${lang_targets[@]}"; do
    local path="${entry%%|*}"
    local label="${entry##*|}"
    if [[ -e "$path" ]]; then
      existing+=("$path|$label ($(path_size "$path")) — $path")
    fi
  done

  if [[ ${#existing[@]} -gt 0 ]]; then
    if select_items "Quais caches de linguagens deseja limpar?" "${existing[@]}"; then
      if [[ "${DRY_RUN:-false}" == "true" ]]; then
        info "[DRY-RUN] Limparia os caches de linguagens selecionados."
      else
        for path in "${SELECTED_ITEMS[@]}"; do
          safe_clean_path "$path" "$path"
        done
      fi
    fi
  fi

  if command -v go >/dev/null 2>&1; then
    if [[ "${DRY_RUN:-false}" == "true" ]]; then
      info "[DRY-RUN] Executaria: go clean -cache"
    elif confirm "Limpar cache de build do Go (go clean -cache)?"; then
      go clean -cache >/dev/null 2>&1 && success "Cache do Go limpo" || warn "Falha ao limpar cache do Go"
    fi
  fi
}
