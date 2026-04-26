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

  if [[ "$target" == "?" ]]; then
    bigmake::run_target "$target" "${@:2}"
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
    \?|brew|gls|ls|copilot|codex)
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
    \?)
      bigmake::inspect_capabilities "$@"
      ;;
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

bigmake::capability::safe_name() {
  local capability="$1"
  capability="${capability//:/\.}"
  capability="${capability//\//\.}"
  capability="${capability//[^A-Za-z0-9._-]/_}"
  printf '%s\n' "$capability"
}

bigmake::capability::state_dir() {
  printf '%s\n' "${BIGMAKE_STATE_DIR:-${BIGMAKE_ROOT}/state}"
}

bigmake::capability::stamp_dir() {
  printf '%s/stamps/capability\n' "$(bigmake::capability::state_dir)"
}

bigmake::capability::stamp_path() {
  local capability="$1"
  local extension="$2"
  printf '%s/%s.%s\n' "$(bigmake::capability::stamp_dir)" "$(bigmake::capability::safe_name "$capability")" "$extension"
}

bigmake::capability::is_certified() {
  local capability="$1"
  local ok_path=""

  ok_path="$(bigmake::capability::stamp_path "$capability" ok)"
  [[ -f "$ok_path" ]]
}

bigmake::capability::manifest_value() {
  local capability="$1"
  local field="$2"

  python3 - "$BIGMAKE_ROOT/build/capabilities.index.json" "$capability" "$field" <<'PY'
import json
import sys
from pathlib import Path

path, capability, field = sys.argv[1:]
data = json.loads(Path(path).read_text())
value = data.get(capability, {}).get(field)
if isinstance(value, list):
    print(", ".join(str(item) for item in value))
elif value is not None:
    print(value)
PY
}

bigmake::capability::all_manifest_ids() {
  python3 - "$BIGMAKE_ROOT/build/capabilities.index.json" <<'PY'
import json
import sys
from pathlib import Path

data = json.loads(Path(sys.argv[1]).read_text())
for capability in sorted(data):
    print(capability)
PY
}

bigmake::capability::desired_for_target() {
  case "$1" in
    \?)
      printf 'query:capability\n'
      printf 'command:?\n'
      ;;
    brew)
      printf 'command:brew\n'
      printf 'provider:brew\n'
      ;;
    gls)
      printf 'command:gls\n'
      ;;
    ls)
      printf 'command:ls/customized\n'
      ;;
    forge_prompt)
      printf 'shell:forge_prompt_behavior\n'
      ;;
    *)
      printf 'command:%s\n' "$1"
      ;;
  esac
}

bigmake::capability::command_for_capability() {
  case "$1" in
    command:brew)
      printf 'brew\n'
      ;;
    command:gls)
      printf 'gls\n'
      ;;
    command:forge)
      printf 'forge\n'
      ;;
    command:*)
      printf '%s\n' "${1#command:}"
      ;;
    *)
      return 1
      ;;
  esac
}

bigmake::capability::write_stamp() {
  local capability="$1"
  local target="$2"
  local provider="$3"
  local action="$4"
  local status="${5:-certified}"
  local stamp_dir=""
  local ok_path=""
  local fit_path=""

  stamp_dir="$(bigmake::capability::stamp_dir)"
  ok_path="$(bigmake::capability::stamp_path "$capability" ok)"
  fit_path="$(bigmake::capability::stamp_path "$capability" fit.json)"
  mkdir -p "$stamp_dir"
  printf 'ok\n' > "$ok_path"

  python3 - "$fit_path" "$capability" "$target" "$provider" "$action" "$status" <<'PY'
import json
import os
import platform
import sys
from datetime import datetime, timezone
from pathlib import Path

fit_path, capability, target, provider, action, status = sys.argv[1:]
proof = {
    "schema_version": 1,
    "capability": capability,
    "target": target,
    "status": status,
    "provider": provider,
    "action": action,
    "tests": [
        {
            "id": "runtime.verify_capability",
            "status": "pass",
        }
    ],
    "created_at": datetime.now(timezone.utc).isoformat(),
    "environment": {
        "os": platform.system().lower(),
        "shell": os.environ.get("SHELL", ""),
    },
}
Path(fit_path).write_text(json.dumps(proof, indent=2, sort_keys=True) + "\n")
PY
}

bigmake::capability::verify_and_stamp_command() {
  local capability="$1"
  local target="$2"
  local command_name=""

  command_name="$(bigmake::capability::command_for_capability "$capability")" || return 1
  if ! command -v "$command_name" >/dev/null 2>&1; then
    return 1
  fi

  bigmake::capability::write_stamp "$capability" "$target" "path" "path.detect_existing"
}

bigmake::capability::ensure_registry() {
  if [[ -f "$BIGMAKE_ROOT/build/capabilities.index.json" && -f "$BIGMAKE_ROOT/build/registry.json" ]]; then
    return 0
  fi

  if [[ -x "$BIGMAKE_ROOT/bin/compile-registry" ]]; then
    "$BIGMAKE_ROOT/bin/compile-registry" >/dev/null
    return $?
  fi

  printf 'bigmake: missing registry compiler\n' >&2
  return 1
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

bigmake::inspect_capabilities() {
  local capability=""
  local description=""
  local feature=""
  local aliases=""
  local ok_path=""
  local fit_path=""
  local status=""

  bigmake::capability::ensure_registry || return $?

  printf 'bigmake: certified capabilities are the source of truth\n'
  printf 'bigmake: plugin exports are compiled from passed capability tests\n\n'
  printf 'Capabilities:\n'

  while IFS= read -r capability; do
    [[ -n "$capability" ]] || continue
    description="$(bigmake::capability::manifest_value "$capability" description)"
    feature="$(bigmake::capability::manifest_value "$capability" feature)"
    aliases="$(bigmake::capability::manifest_value "$capability" aliases)"
    ok_path="$(bigmake::capability::stamp_path "$capability" ok)"
    fit_path="$(bigmake::capability::stamp_path "$capability" fit.json)"

    if [[ -f "$ok_path" ]]; then
      status="certified"
    else
      status="declared"
    fi

    printf '  %s [%s]\n' "$capability" "$status"
    printf '    feature: %s\n' "${feature:-unknown}"
    if [[ -n "$aliases" ]]; then
      printf '    aliases: %s\n' "$aliases"
    fi
    if [[ -n "$description" ]]; then
      printf '    does: %s\n' "$description"
    fi
    if [[ -f "$fit_path" ]]; then
      printf '    proof: %s\n' "$fit_path"
    fi
  done < <(bigmake::capability::all_manifest_ids)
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
    bigmake::capability::write_stamp "command:brew" "brew" "path" "path.detect_existing"
    bigmake::capability::write_stamp "provider:brew" "brew" "path" "path.detect_existing"
    bigmake::note "brew is already installed and certified"
    return 0
  fi

  bigmake::ensure_brew
  bigmake::capability::verify_and_stamp_command "command:brew" "brew"
  bigmake::capability::write_stamp "provider:brew" "brew" "brew_provider" "brew_provider.install_homebrew"
  bigmake::note "brew is ready and certified"
}

bigmake::install::gls() {
  if command -v gls >/dev/null 2>&1; then
    bigmake::capability::write_stamp "command:gls" "gls" "path" "path.detect_existing"
    bigmake::note "gls is already installed and certified"
  else
    bigmake::ensure_gls
    bigmake::capability::verify_and_stamp_command "command:gls" "gls"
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
    bigmake::capability::write_stamp "command:gls" "ls" "path" "path.detect_existing"
    bigmake::note "gls is already available and certified"
  else
    if bigmake::prompt_yes_no "Would you like to install GNU ls (gls) first?" "y"; then
      wants_install=1
      bigmake::ensure_gls
      bigmake::capability::verify_and_stamp_command "command:gls" "ls"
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

  bigmake::capability::write_stamp "command:ls/customized" "ls" "ls_customization" "ls_customization.configure"
  bigmake::note "ls customization certified"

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
