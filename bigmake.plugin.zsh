if [[ -n ${BIGMAKE_PLUGIN_LOADED-} ]]; then
  return 0
fi

typeset -g BIGMAKE_PLUGIN_LOADED=1
typeset -g BIGMAKE_PLUGIN_ROOT="${${(%):-%N}:A:h}"
typeset -g BIGMAKE_PLUGIN_BIN="${BIGMAKE_PLUGIN_BIN:-$BIGMAKE_PLUGIN_ROOT/bin/bigmake}"
typeset -g BIGMAKE_CONFIG_DIR="${BIGMAKE_CONFIG_DIR:-$HOME/.config/bigmake}"
typeset -g BIGMAKE_LS_CONFIG_FILE="${BIGMAKE_LS_CONFIG_FILE:-$BIGMAKE_CONFIG_DIR/ls.zsh}"
typeset -g BIGMAKE_LS_BACKEND="system"
typeset -ga BIGMAKE_LS_FLAGS=()
typeset -g BIGMAKE_LS_CONFIG_LOADED=0
typeset -g BIGMAKE_ORIGINAL_PS1="${PS1-}"
typeset -g BIGMAKE_ORIGINAL_PS2="${PS2-}"
typeset -g BIGMAKE_COLON_PS2="${BIGMAKE_COLON_PS2:-: }"

setopt nonomatch

if (( $+functions[command_not_found_handler] )) && (( ! $+functions[_bigmake_previous_command_not_found_handler] )); then
  functions[_bigmake_previous_command_not_found_handler]="${functions[command_not_found_handler]}"
fi

bigmake_plugin_has_target() {
  emulate -L zsh

  case "$1" in
    brew|gls|copilot|codex)
      return 0
      ;;
    *)
      return 1
      ;;
  esac
}

bigmake_plugin_is_query_command() {
  emulate -L zsh
  [[ "$1" == *\? && "$1" != \? ]]
}

bigmake_plugin_apply_prompt2() {
  emulate -L zsh
  local prompt2="$1"

  PS2="$prompt2"
  PROMPT2="$prompt2"
  PS1="$prompt2"
  PROMPT="$prompt2"
}

bigmake_plugin_sync_prompt() {
  emulate -L zsh

  if [[ "$BUFFER" == :* ]]; then
    bigmake_plugin_apply_prompt2 ""
  else
    bigmake_plugin_restore_prompt
  fi
}

bigmake_plugin_insert_colon() {
  emulate -L zsh

  if [[ -z "$BUFFER" ]]; then
    BUFFER=": "
    CURSOR=${#BUFFER}
  else
    LBUFFER+=":"
  fi

  bigmake_plugin_sync_prompt
  zle reset-prompt
}

bigmake_plugin_insert_newline() {
  emulate -L zsh

  zle .self-insert-unmeta
  bigmake_plugin_sync_prompt
  zle reset-prompt
}

bigmake_plugin_backward_delete_char() {
  emulate -L zsh

  zle .backward-delete-char
  bigmake_plugin_sync_prompt
  zle reset-prompt
}

bigmake_plugin_accept_line() {
  emulate -L zsh

  bigmake_plugin_restore_prompt

  if [[ "$BUFFER" == :* ]] && (( $+widgets[forge-accept-line] )); then
    zle forge-accept-line
  else
    zle .accept-line
  fi
}

bigmake_plugin_restore_prompt() {
  emulate -L zsh
  PS1="$BIGMAKE_ORIGINAL_PS1"
  PROMPT="$BIGMAKE_ORIGINAL_PS1"
  PS2="$BIGMAKE_ORIGINAL_PS2"
  PROMPT2="$BIGMAKE_ORIGINAL_PS2"
}

if [[ -o interactive ]]; then
  zle -N bigmake_plugin_insert_colon
  zle -N bigmake_plugin_insert_newline
  zle -N bigmake_plugin_backward_delete_char
  zle -N bigmake_plugin_accept_line
  bindkey ':' bigmake_plugin_insert_colon
  bindkey '^J' bigmake_plugin_insert_newline
  bindkey '^M' bigmake_plugin_accept_line
  bindkey '^?' bigmake_plugin_backward_delete_char
  bindkey '^H' bigmake_plugin_backward_delete_char

  if autoload -Uz add-zle-hook-widget 2>/dev/null; then
    zle -N bigmake_plugin_restore_prompt
    zle -N bigmake_plugin_sync_prompt
    add-zle-hook-widget line-pre-redraw bigmake_plugin_sync_prompt 2>/dev/null || true
    add-zle-hook-widget line-finish bigmake_plugin_restore_prompt 2>/dev/null || true
  fi
fi

bigmake_plugin_confirm() {
  emulate -L zsh
  local prompt="$1"
  local default_answer="${2:-y}"
  local reply=""
  local suffix="[y/N]"

  case "$default_answer" in
    y|Y)
      suffix="[Y/n]"
      ;;
    n|N)
      suffix="[y/N]"
      ;;
    *)
      printf 'bigmake: invalid prompt default: %s\n' "$default_answer" >&2
      return 1
      ;;
  esac

  while true; do
    printf '%s %s ' "$prompt" "$suffix" >&2
    IFS= read -r reply || return 1

    if [[ -z "$reply" ]]; then
      reply="$default_answer"
    fi

    case "$reply" in
      y|Y|yes|YES|Yes)
        return 0
        ;;
      n|N|no|NO|No)
        return 1
        ;;
      *)
        printf 'Please answer y or n.\n' >&2
        ;;
    esac
  done
}

bigmake_plugin_run() {
  emulate -L zsh
  local target="$1"
  shift || true

  if [[ ! -x "$BIGMAKE_PLUGIN_BIN" ]]; then
    printf 'bigmake: plugin could not find an executable runtime at %s\n' "$BIGMAKE_PLUGIN_BIN" >&2
    return 1
  fi

  "$BIGMAKE_PLUGIN_BIN" "$target" "$@"
}

bigmake_plugin_score_candidate() {
  emulate -L zsh
  local query="${1:l}"
  local candidate="${2:l}"
  local description="${3:l}"
  local basename="${candidate##*/}"
  local score=0

  if [[ "$candidate" == "$query" ]]; then
    score=500
  elif [[ "$basename" == "$query" ]]; then
    score=490
  elif [[ "$candidate" == "$query"-* || "$candidate" == "$query"_* || "$candidate" == "$query".* ]]; then
    score=380
  elif [[ "$basename" == "$query"-* || "$basename" == "$query"_* || "$basename" == "$query".* ]]; then
    score=370
  elif [[ "$candidate" == *"$query"* ]]; then
    score=250
  elif [[ "$basename" == *"$query"* ]]; then
    score=240
  fi

  if (( score > 0 )) && [[ -n "$description" && "$description" == *"$query"* ]]; then
    (( score += 20 ))
  fi

  print -- "$score"
}

bigmake_plugin_is_strong_score() {
  emulate -L zsh
  (( $1 >= 370 ))
}

bigmake_plugin_best_brew_match() {
  emulate -L zsh
  local query="$1"
  local kind=""
  local line=""
  local score=0
  local best_score=-1
  local best_kind=""
  local best_name=""
  local -a matches=()

  command -v brew >/dev/null 2>&1 || return 1

  for kind in formula cask; do
    matches=("${(@f)$(brew search --"$kind" "$query" 2>/dev/null)}")
    for line in "${matches[@]}"; do
      [[ -n "$line" ]] || continue
      score="$(bigmake_plugin_score_candidate "$query" "$line" "")"
      if (( score > best_score )); then
        best_score="$score"
        best_kind="$kind"
        best_name="$line"
      fi
    done
  done

  bigmake_plugin_is_strong_score "$best_score" || return 1
  print -- "$best_score"$'\t'"$best_kind"$'\t'"$best_name"
}

bigmake_plugin_best_npm_match() {
  emulate -L zsh
  local query="$1"
  local line=""
  local name=""
  local description=""
  local score=0
  local best_score=-1
  local best_name=""
  local -a matches=()
  local -a fields=()

  command -v npm >/dev/null 2>&1 || return 1

  matches=("${(@f)$(npm search --parseable --searchlimit=20 "$query" 2>/dev/null)}")
  for line in "${matches[@]}"; do
    [[ -n "$line" ]] || continue
    fields=("${(@ps:\t:)line}")
    name="${fields[1]-}"
    description="${fields[2]-}"
    [[ -n "$name" ]] || continue
    score="$(bigmake_plugin_score_candidate "$query" "$name" "$description")"
    if (( score > best_score )); then
      best_score="$score"
      best_name="$name"
    fi
  done

  bigmake_plugin_is_strong_score "$best_score" || return 1
  print -- "$best_score"$'\t'"$best_name"
}

bigmake_plugin_choose_install_candidate() {
  emulate -L zsh
  local query="$1"
  local brew_match=""
  local npm_match=""
  local brew_score=-1
  local brew_kind=""
  local brew_name=""
  local npm_score=-1
  local npm_name=""

  if brew_match="$(bigmake_plugin_best_brew_match "$query")"; then
    IFS=$'\t' read -r brew_score brew_kind brew_name <<< "$brew_match"
  fi

  if npm_match="$(bigmake_plugin_best_npm_match "$query")"; then
    IFS=$'\t' read -r npm_score npm_name <<< "$npm_match"
  fi

  if (( brew_score < 0 && npm_score < 0 )); then
    return 1
  fi

  if (( brew_score + 25 >= npm_score )); then
    print -- "brew"$'\t'"$brew_kind"$'\t'"$brew_name"
    return 0
  fi

  print -- "npm"$'\t'"package"$'\t'"$npm_name"
}

bigmake_plugin_install_candidate() {
  emulate -L zsh
  local manager="$1"
  local kind="$2"
  local package_name="$3"

  case "$manager" in
    brew)
      if ! command -v brew >/dev/null 2>&1; then
        bigmake_plugin_run brew || return $?
        rehash
      fi

      if [[ "$kind" == "cask" ]]; then
        brew install --cask "$package_name"
      else
        brew install "$package_name"
      fi
      ;;
    npm)
      if ! command -v npm >/dev/null 2>&1; then
        printf 'bigmake: npm is not available, so `%s` cannot be installed with npm\n' "$package_name" >&2
        return 1
      fi
      npm install --global "$package_name"
      ;;
    *)
      printf 'bigmake: unsupported install manager: %s\n' "$manager" >&2
      return 1
      ;;
  esac
}

bigmake_plugin_command_is_resolvable() {
  emulate -L zsh

  if (( $+aliases[$1] || $+functions[$1] )); then
    return 0
  fi

  whence -p "$1" >/dev/null 2>&1
}

bigmake_plugin_brew_formula_for_path() {
  emulate -L zsh
  local command_path="$1"
  local resolved_path=""
  local formula=""
  local formula_prefix=""
  local resolved_prefix=""
  local -a formulae=()

  [[ -n "$command_path" ]] || return 1
  command -v brew >/dev/null 2>&1 || return 1

  resolved_path="${command_path:A}"
  formulae=("${(@f)$(brew list --formula -1 2>/dev/null)}")

  for formula in "${formulae[@]}"; do
    [[ -n "$formula" ]] || continue
    formula_prefix="$(brew --prefix "$formula" 2>/dev/null)" || continue
    [[ -n "$formula_prefix" ]] || continue
    resolved_prefix="${formula_prefix:A}"

    if [[ "$resolved_path" == "$resolved_prefix" || "$resolved_path" == "$resolved_prefix"/* ]]; then
      print -- "$formula"
      return 0
    fi
  done

  return 1
}

bigmake_plugin_describe_path_source() {
  emulate -L zsh
  local command_path="$1"
  local formula=""

  [[ -n "$command_path" ]] || return 1

  if formula="$(bigmake_plugin_brew_formula_for_path "$command_path")"; then
    printf 'Homebrew formula `%s` at %s' "$formula" "$command_path"
  else
    printf 'PATH executable at %s' "$command_path"
  fi
}

bigmake_plugin_describe_command_source() {
  emulate -L zsh
  local command_name="$1"
  local command_path="$2"
  local backend_path=""
  local backend_source=""
  local -a alias_words=()
  local alias_command=""
  local alias_path=""

  if (( $+aliases[$command_name] )); then
    alias_words=( ${(z)aliases[$command_name]} )
    alias_command="${alias_words[1]-}"
    if [[ -n "$alias_command" ]] && alias_path="$(whence -p "$alias_command" 2>/dev/null)"; then
      printf 'shell alias -> %s (%s)' "$alias_command" "$(bigmake_plugin_describe_path_source "$alias_path")"
    else
      printf 'shell alias'
    fi
    return 0
  fi

  if [[ "$command_name" == "ls" ]] && (( $+functions[ls] )); then
    bigmake_plugin_load_ls_config

    if [[ "$BIGMAKE_LS_BACKEND" == "gls" ]] && backend_path="$(whence -p gls 2>/dev/null)"; then
      backend_source="$(bigmake_plugin_describe_path_source "$backend_path")"
      printf 'bigmake ls wrapper -> gls (%s)' "$backend_source"
      if (( ${#BIGMAKE_LS_FLAGS[@]} > 0 )); then
        printf ' with %s' "${(j: :)BIGMAKE_LS_FLAGS}"
      fi
      return 0
    fi

    if backend_path="$(whence -p ls 2>/dev/null)"; then
      backend_source="$(bigmake_plugin_describe_path_source "$backend_path")"
      printf 'bigmake ls wrapper -> system ls (%s)' "$backend_source"
      if (( ${#BIGMAKE_LS_FLAGS[@]} > 0 )); then
        printf ' with %s' "${(j: :)BIGMAKE_LS_FLAGS}"
      fi
      return 0
    fi
  fi

  if (( $+functions[$command_name] )); then
    printf 'shell function'
    return 0
  fi

  bigmake_plugin_describe_path_source "$command_path"
}

bigmake_plugin_describe_command() {
  emulate -L zsh
  local command_name="$1"
  local command_path=""
  local alias_definition="not defined"
  local function_location="not defined"
  local brew_match=""
  local npm_match=""
  local install_match=""
  local brew_score=""
  local brew_kind=""
  local brew_name=""
  local npm_score=""
  local npm_name=""
  local install_manager=""
  local install_kind=""
  local install_name=""
  local install_command=""
  local command_source=""
  local command_is_resolvable=0

  command_path="$(whence -p "$command_name" 2>/dev/null || true)"
  if bigmake_plugin_command_is_resolvable "$command_name"; then
    command_is_resolvable=1
  fi

  if (( $+aliases[$command_name] )); then
    alias_definition="${command_name}=${(qqq)aliases[$command_name]}"
  fi

  if (( $+functions[$command_name] )); then
    if [[ -n ${functions_source[$command_name]-} ]]; then
      if [[ "${functions_source[$command_name]}" == "zsh" ]]; then
        function_location="defined in the current shell"
      else
        function_location="${functions_source[$command_name]}"
      fi
    else
      function_location="$(whence -v "$command_name" 2>/dev/null)"
    fi
  fi

  printf 'bigmake: command lookup for `%s`\n' "$command_name" >&2
  printf '  path: %s\n' "${command_path:-not found}" >&2
  printf '  alias: %s\n' "$alias_definition" >&2
  printf '  function: %s\n' "$function_location" >&2

  if (( command_is_resolvable )); then
    command_source="$(bigmake_plugin_describe_command_source "$command_name" "$command_path")"
    printf '  source: %s\n' "${command_source:-available in the current shell}" >&2
    printf '  install: already available; package search skipped\n' >&2
    return 0
  fi

  if brew_match="$(bigmake_plugin_best_brew_match "$command_name")"; then
    IFS=$'\t' read -r brew_score brew_kind brew_name <<< "$brew_match"
    printf '  brew: %s (%s)\n' "$brew_name" "$brew_kind" >&2
  else
    printf '  brew: no strong match\n' >&2
  fi

  if npm_match="$(bigmake_plugin_best_npm_match "$command_name")"; then
    IFS=$'\t' read -r npm_score npm_name <<< "$npm_match"
    printf '  npm: %s\n' "$npm_name" >&2
  else
    printf '  npm: no strong match\n' >&2
  fi

  if install_match="$(bigmake_plugin_choose_install_candidate "$command_name")"; then
    IFS=$'\t' read -r install_manager install_kind install_name <<< "$install_match"
    if [[ "$install_manager" == "brew" && "$install_kind" == "cask" ]]; then
      install_command="brew install --cask $install_name"
    elif [[ "$install_manager" == "brew" ]]; then
      install_command="brew install $install_name"
    else
      install_command="npm install --global $install_name"
    fi
    printf '  install: %s\n' "$install_command" >&2
  else
    printf '  install: no strong match\n' >&2
  fi

  [[ -t 0 ]] || return 0
  [[ -n "$install_manager" ]] || return 0

  if bigmake_plugin_confirm "Install with \`$install_command\` now?" "y"; then
    bigmake_plugin_install_candidate "$install_manager" "$install_kind" "$install_name"
    rehash
  fi
}

bigmake_plugin_load_ls_config() {
  emulate -L zsh

  if (( BIGMAKE_LS_CONFIG_LOADED )); then
    return 0
  fi

  if [[ -f "$BIGMAKE_LS_CONFIG_FILE" ]]; then
    source "$BIGMAKE_LS_CONFIG_FILE"
  fi

  BIGMAKE_LS_CONFIG_LOADED=1
}

bigmake_plugin_save_ls_config() {
  emulate -L zsh
  local backend="$1"
  shift || true
  local -a flags=("$@")
  local quoted_flags=""
  local flag=""

  mkdir -p "$BIGMAKE_CONFIG_DIR"

  for flag in "${flags[@]}"; do
    quoted_flags+=" ${flag:q}"
  done

  cat > "$BIGMAKE_LS_CONFIG_FILE" <<EOF
typeset -g BIGMAKE_LS_BACKEND=${backend:q}
typeset -ga BIGMAKE_LS_FLAGS=(${quoted_flags# })
EOF

  BIGMAKE_LS_BACKEND="$backend"
  BIGMAKE_LS_FLAGS=("${flags[@]}")
  BIGMAKE_LS_CONFIG_LOADED=1
}

bigmake_plugin_configure_ls() {
  emulate -L zsh
  local wants_color=0
  local wants_dirs_first=0
  local backend="system"
  local -a flags=()

  printf 'bigmake: let'\''s set up ls.\n' >&2

  if bigmake_plugin_confirm "Would you like color output?" "y"; then
    wants_color=1
  fi

  if bigmake_plugin_confirm "Would you like directories first?" "y"; then
    wants_dirs_first=1
  fi

  if (( wants_dirs_first )); then
    if ! command -v gls >/dev/null 2>&1; then
      if bigmake_plugin_confirm "Directories-first needs GNU ls. Install gls now?" "y"; then
        bigmake_plugin_run gls || return $?
        rehash
      else
        printf 'bigmake: keeping the system ls because directories-first was skipped.\n' >&2
        wants_dirs_first=0
      fi
    fi
  fi

  if command -v gls >/dev/null 2>&1 && (( wants_color || wants_dirs_first )); then
    backend="gls"
    (( wants_color )) && flags+=(--color=auto)
    (( wants_dirs_first )) && flags+=(--group-directories-first)
  else
    backend="system"
    (( wants_color )) && flags+=(-G)
  fi

  bigmake_plugin_save_ls_config "$backend" "${flags[@]}"

  printf 'bigmake: saved ls defaults. Future `ls` calls will use `%s`' "$backend" >&2
  if (( ${#flags[@]} > 0 )); then
    printf ' with %s' "${(j: :)flags}" >&2
  fi
  printf '.\n' >&2
}

bigmake_plugin_dispatch_ls() {
  emulate -L zsh

  bigmake_plugin_load_ls_config

  if [[ "$BIGMAKE_LS_BACKEND" == "gls" ]] && command -v gls >/dev/null 2>&1; then
    command gls "${BIGMAKE_LS_FLAGS[@]}" "$@"
    return $?
  fi

  command ls "${BIGMAKE_LS_FLAGS[@]}" "$@"
}

function ls {
  bigmake_plugin_dispatch_ls "$@"
}

command_not_found_handler() {
  emulate -L zsh
  local cmd="$1"
  shift || true

  if bigmake_plugin_is_query_command "$cmd"; then
    bigmake_plugin_describe_command "${cmd%\?}"
    return $?
  fi

  if bigmake_plugin_has_target "$cmd"; then
    printf 'bigmake: `%s` is not installed.\n' "$cmd" >&2

    if bigmake_plugin_confirm "Install it with bigmake and retry?" "y"; then
      bigmake_plugin_run "$cmd" || return $?
      rehash

      if command -v "$cmd" >/dev/null 2>&1; then
        "$cmd" "$@"
        return $?
      fi

      printf 'bigmake: `%s` is still unavailable after installation\n' "$cmd" >&2
      return 127
    fi
  fi

  if (( $+functions[_bigmake_previous_command_not_found_handler] )); then
    _bigmake_previous_command_not_found_handler "$cmd" "$@"
    return $?
  fi

  printf 'zsh: command not found: %s\n' "$cmd" >&2
  return 127
}
