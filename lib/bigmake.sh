#!/usr/bin/env bash

bigmake::main() {
  local real_make=""
  local target=""

  if real_make="$(bigmake::find_real_make)"; then
    :
  else
    real_make=""
  fi

  if [[ $# -eq 0 ]]; then
    bigmake::delegate_or_fail "$real_make"
    return
  fi

  target="$1"

  if bigmake::is_query_target "$target"; then
    bigmake::inspect_command "${target%\?}"
    return
  fi

  if bigmake::should_delegate "$target"; then
    bigmake::delegate_or_fail "$real_make" "$@"
    return
  fi

  bigmake::run_target "$target" "${@:2}"
}

bigmake::is_query_target() {
  [[ "$1" == *\? && "$1" != \? ]]
}

bigmake::should_delegate() {
  local target="$1"

  if bigmake::has_makefile; then
    return 0
  fi

  if ! bigmake::is_known_target "$target"; then
    return 0
  fi

  return 1
}

bigmake::has_makefile() {
  [[ -f GNUmakefile || -f makefile || -f Makefile ]]
}

bigmake::is_known_target() {
  case "$1" in
    brew|gls|ls|copilot|codex)
      return 0
      ;;
    *)
      return 1
      ;;
  esac
}

bigmake::run_target() {
  local target="$1"
  shift || true

  case "$target" in
    brew)
      bigmake::install::brew "$@"
      ;;
    gls)
      bigmake::install::gls "$@"
      ;;
    ls)
      bigmake::install::ls_guide "$@"
      ;;
    copilot)
      bigmake::install::copilot "$@"
      ;;
    codex)
      bigmake::install::codex "$@"
      ;;
    *)
      printf 'bigmake: unsupported target: %s\n' "$target" >&2
      return 1
      ;;
  esac
}

bigmake::find_real_make() {
  local entry=""
  local candidate=""
  local self_bin_dir="${BIGMAKE_ROOT}/bin"

  IFS=: read -r -a path_entries <<< "${PATH:-}"
  for entry in "${path_entries[@]}"; do
    [[ -n "$entry" ]] || entry="."
    [[ "$entry" == "$self_bin_dir" ]] && continue

    candidate="${entry}/make"
    if [[ -x "$candidate" ]]; then
      printf '%s\n' "$candidate"
      return 0
    fi
  done

  return 1
}

bigmake::delegate_or_fail() {
  local real_make="$1"
  shift || true

  if [[ -z "$real_make" ]]; then
    printf 'bigmake: could not find the real make binary on PATH\n' >&2
    return 1
  fi

  exec "$real_make" "$@"
}

bigmake::note() {
  printf 'bigmake: %s\n' "$*"
}

bigmake::prompt_yes_no() {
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

bigmake::query::lower() {
  printf '%s\n' "$1" | tr '[:upper:]' '[:lower:]'
}

bigmake::query::is_strong_score() {
  (( $1 >= 370 ))
}

bigmake::query::score_candidate() {
  local query=""
  local candidate=""
  local description=""
  local basename=""
  local score=0

  query="$(bigmake::query::lower "$1")"
  candidate="$(bigmake::query::lower "$2")"
  description="$(bigmake::query::lower "$3")"
  basename="${candidate##*/}"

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

  printf '%s\n' "$score"
}

bigmake::query::best_brew_match() {
  local query="$1"
  local kind=""
  local line=""
  local score=0
  local best_score=-1
  local best_kind=""
  local best_name=""

  command -v brew >/dev/null 2>&1 || return 1

  for kind in formula cask; do
    while IFS= read -r line; do
      [[ -n "$line" ]] || continue
      score="$(bigmake::query::score_candidate "$query" "$line" "")"
      if (( score > best_score )); then
        best_score="$score"
        best_kind="$kind"
        best_name="$line"
      fi
    done < <(brew search "--${kind}" "$query" 2>/dev/null || true)
  done

  bigmake::query::is_strong_score "$best_score" || return 1
  printf '%s\t%s\t%s\n' "$best_score" "$best_kind" "$best_name"
}

bigmake::query::best_npm_match() {
  local query="$1"
  local line=""
  local name=""
  local description=""
  local score=0
  local best_score=-1
  local best_name=""

  command -v npm >/dev/null 2>&1 || return 1

  while IFS= read -r line; do
    [[ -n "$line" ]] || continue
    IFS=$'\t' read -r name description _ <<< "$line"
    [[ -n "$name" ]] || continue
    score="$(bigmake::query::score_candidate "$query" "$name" "$description")"
    if (( score > best_score )); then
      best_score="$score"
      best_name="$name"
    fi
  done < <(npm search --parseable --searchlimit=20 "$query" 2>/dev/null || true)

  bigmake::query::is_strong_score "$best_score" || return 1
  printf '%s\t%s\n' "$best_score" "$best_name"
}

bigmake::query::choose_install_candidate() {
  local query="$1"
  local brew_match=""
  local npm_match=""
  local brew_score=-1
  local brew_kind=""
  local brew_name=""
  local npm_score=-1
  local npm_name=""

  if brew_match="$(bigmake::query::best_brew_match "$query")"; then
    IFS=$'\t' read -r brew_score brew_kind brew_name <<< "$brew_match"
  fi

  if npm_match="$(bigmake::query::best_npm_match "$query")"; then
    IFS=$'\t' read -r npm_score npm_name <<< "$npm_match"
  fi

  if (( brew_score < 0 && npm_score < 0 )); then
    return 1
  fi

  if (( brew_score + 25 >= npm_score )); then
    printf 'brew\t%s\t%s\n' "$brew_kind" "$brew_name"
    return 0
  fi

  printf 'npm\tpackage\t%s\n' "$npm_name"
}

bigmake::query::install_candidate() {
  local manager="$1"
  local kind="$2"
  local package_name="$3"

  case "$manager" in
    brew)
      bigmake::ensure_brew || return $?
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

bigmake::query::command_source() {
  local command_path="$1"
  local resolved_path=""
  local formula=""
  local formula_prefix=""
  local resolved_prefix=""

  [[ -n "$command_path" ]] || return 1

  if command -v brew >/dev/null 2>&1; then
    resolved_path="$(cd "$(dirname "$command_path")" && pwd -P)/$(basename "$command_path")"
    while IFS= read -r formula; do
      [[ -n "$formula" ]] || continue
      formula_prefix="$(brew --prefix "$formula" 2>/dev/null)" || continue
      [[ -n "$formula_prefix" ]] || continue
      resolved_prefix="$(cd "$formula_prefix" 2>/dev/null && pwd -P)" || continue

      if [[ "$resolved_path" == "$resolved_prefix" || "$resolved_path" == "$resolved_prefix"/* ]]; then
        printf 'Homebrew formula `%s` at %s\n' "$formula" "$command_path"
        return 0
      fi
    done < <(brew list --formula -1 2>/dev/null || true)
  fi

  printf 'PATH executable at %s\n' "$command_path"
}

bigmake::inspect_command() {
  local command_name="$1"
  local command_path=""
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

  if [[ -z "$command_name" ]]; then
    printf 'bigmake: missing command name for lookup\n' >&2
    return 1
  fi

  command_path="$(type -P "$command_name" 2>/dev/null || true)"

  printf 'bigmake: command lookup for `%s`\n' "$command_name"
  printf '  path: %s\n' "${command_path:-not found}"

  if [[ -n "$command_path" ]]; then
    command_source="$(bigmake::query::command_source "$command_path")"
    printf '  source: %s\n' "${command_source:-available on PATH}"
    printf '  install: already available; package search skipped\n'
    return 0
  fi

  if brew_match="$(bigmake::query::best_brew_match "$command_name")"; then
    IFS=$'\t' read -r brew_score brew_kind brew_name <<< "$brew_match"
    printf '  brew: %s (%s)\n' "$brew_name" "$brew_kind"
  else
    printf '  brew: no strong match\n'
  fi

  if npm_match="$(bigmake::query::best_npm_match "$command_name")"; then
    IFS=$'\t' read -r npm_score npm_name <<< "$npm_match"
    printf '  npm: %s\n' "$npm_name"
  else
    printf '  npm: no strong match\n'
  fi

  if install_match="$(bigmake::query::choose_install_candidate "$command_name")"; then
    IFS=$'\t' read -r install_manager install_kind install_name <<< "$install_match"
    if [[ "$install_manager" == "brew" && "$install_kind" == "cask" ]]; then
      install_command="brew install --cask $install_name"
    elif [[ "$install_manager" == "brew" ]]; then
      install_command="brew install $install_name"
    else
      install_command="npm install --global $install_name"
    fi
    printf '  install: %s\n' "$install_command"
  else
    printf '  install: no strong match\n'
  fi

  [[ -t 0 ]] || return 0
  [[ -n "$install_manager" ]] || return 0

  if bigmake::prompt_yes_no "Install with \`$install_command\` now?" "y"; then
    bigmake::query::install_candidate "$install_manager" "$install_kind" "$install_name"
  fi
}

bigmake::ensure_brew() {
  if command -v brew >/dev/null 2>&1; then
    return 0
  fi

  bigmake::note "installing Homebrew"
  NONINTERACTIVE=1 /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  bigmake::activate_brew

  if ! command -v brew >/dev/null 2>&1; then
    printf 'bigmake: Homebrew installation finished but brew is still not on PATH\n' >&2
    printf 'bigmake: add brew shellenv to your shell config and try again\n' >&2
    return 1
  fi
}

bigmake::activate_brew() {
  local brew_bin=""

  for brew_bin in /opt/homebrew/bin/brew /usr/local/bin/brew; do
    if [[ -x "$brew_bin" ]]; then
      eval "$("$brew_bin" shellenv)"
      return 0
    fi
  done

  return 1
}

bigmake::ensure_gls() {
  if command -v gls >/dev/null 2>&1; then
    return 0
  fi

  bigmake::ensure_brew
  brew install coreutils
}

bigmake::install::brew() {
  if command -v brew >/dev/null 2>&1; then
    bigmake::note "brew is already installed"
    return 0
  fi

  bigmake::ensure_brew
  bigmake::note "brew is ready"
}

bigmake::install::gls() {
  if command -v gls >/dev/null 2>&1; then
    bigmake::note "gls is already installed"
  else
    bigmake::ensure_gls
  fi

  cat <<'EOF'
bigmake: gls is available.
bigmake: if you want GNU ls colors by default on macOS, add:
  alias ls='gls --color=auto'
EOF
}

bigmake::install::ls_guide() {
  local wants_install=0
  local wants_color=0
  local wants_dirs_first=0
  local alias_command="gls"

  if [[ ! -t 0 ]]; then
    printf 'bigmake: ls setup needs an interactive terminal so it can ask preference questions\n' >&2
    return 1
  fi

  bigmake::note "walking through ls preferences"

  if command -v gls >/dev/null 2>&1; then
    bigmake::note "gls is already available"
  else
    if bigmake::prompt_yes_no "Would you like to install GNU ls (gls) first?" "y"; then
      wants_install=1
      bigmake::ensure_gls
    else
      cat <<'EOF'
bigmake: skipping GNU ls installation.
bigmake: run `make gls` or `make ls` later if you want GNU ls-based aliases.
EOF
      return 0
    fi
  fi

  if bigmake::prompt_yes_no "Would you like color output?" "y"; then
    wants_color=1
    alias_command+=" --color=auto"
  fi

  if bigmake::prompt_yes_no "Would you like directories first?" "y"; then
    wants_dirs_first=1
    alias_command+=" --group-directories-first"
  fi

  if (( wants_install )); then
    bigmake::note "gls is installed and ready"
  fi

  cat <<EOF
bigmake: add this alias to your shell config if you want these defaults:
  alias ls='$alias_command'
EOF

  if (( wants_color == 0 && wants_dirs_first == 0 )); then
    bigmake::note "that keeps ls behavior closest to plain gls, just routed through GNU ls"
  fi
}

bigmake::install::copilot() {
  if command -v copilot >/dev/null 2>&1; then
    bigmake::note "copilot is already installed"
    return 0
  fi

  bigmake::ensure_brew
  brew install --cask copilot-cli
}

bigmake::install::codex() {
  if command -v codex >/dev/null 2>&1; then
    bigmake::note "codex is already installed"
    return 0
  fi

  bigmake::ensure_brew
  brew install codex
}
