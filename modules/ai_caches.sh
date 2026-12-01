#!/usr/bin/env bash
# AI tools caches & logs cleaner (Codex, Claude, Antigravity, Cursor, Windsurf, etc.)
# NOTE: Preserves authentication, configs, and conversation histories.

clean_ai_caches() {
  header "Caches de IAs (Codex, Claude, Antigravity e outras)"

  local targets=(
    # Codex
    "$HOME/.codex/cache|Codex CLI cache"
    "$HOME/.codex/logs|Codex CLI logs"
    "$HOME/.codex/tmp|Codex CLI tmp"

    # Claude (Desktop & CLI)
    "$HOME/Library/Caches/Claude|Claude Desktop cache"
    "$HOME/Library/Application Support/Claude/Cache|Claude App Support Cache"
    "$HOME/Library/Application Support/Claude/Code Cache|Claude Code Cache"
    "$HOME/Library/Application Support/Claude/GPUCache|Claude GPUCache"
    "$HOME/Library/Logs/Claude|Claude logs"
    "$HOME/.claude/cache|Claude CLI cache"
    "$HOME/.claude/debug|Claude CLI debug"
    "$HOME/.claude/logs|Claude CLI logs"

    # Antigravity
    "$HOME/Library/Caches/Antigravity|Antigravity cache"
    "$HOME/Library/Application Support/Antigravity/Cache|Antigravity App Cache"
    "$HOME/Library/Application Support/Antigravity/CachedData|Antigravity CachedData"
    "$HOME/Library/Application Support/Antigravity/GPUCache|Antigravity GPUCache"
    "$HOME/Library/Logs/Antigravity|Antigravity logs"
    "$HOME/.gemini/antigravity/cache|Antigravity CLI cache"
    "$HOME/.gemini/antigravity/logs|Antigravity CLI logs"

    # Outras IAs (Cursor, Windsurf, Copilot, HuggingFace, Ollama)
    "$HOME/Library/Caches/Cursor|Cursor cache"
    "$HOME/Library/Application Support/Cursor/Cache|Cursor App Cache"
    "$HOME/Library/Application Support/Cursor/CachedData|Cursor CachedData"
    "$HOME/Library/Caches/Windsurf|Windsurf cache"
    "$HOME/Library/Application Support/Windsurf/Cache|Windsurf App Cache"
    "$HOME/.cache/huggingface|HuggingFace cache"
    "$HOME/.cache/lm-studio|LM Studio cache"
  )

  local existing=()
  for entry in "${targets[@]}"; do
    local path="${entry%%|*}"
    local label="${entry##*|}"
    if [[ -e "$path" ]]; then
      existing+=("$path|$label ($(path_size "$path")) — $path")
    fi
  done

  if [[ ${#existing[@]} -eq 0 ]]; then
    info "Nenhum cache de IA encontrado para limpar."
    return 0
  fi

  if select_items "Quais caches de IA deseja limpar?" "${existing[@]}"; then
    if [[ "${DRY_RUN:-false}" == "true" ]]; then
      info "[DRY-RUN] Limparia os caches de IA selecionados."
    else
      for path in "${SELECTED_ITEMS[@]}"; do
        safe_clean_path "$path" "$path"
      done
    fi
  else
    info "Limpeza de caches de IA ignorada."
  fi
}
