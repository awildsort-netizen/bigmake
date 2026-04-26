# bigmake

`bigmake` is a shell-first installer with a Zsh plugin front end. The plugin can catch missing commands like `brew`, `gls`, `copilot`, and `codex`, offer to install them, and let you append `?` to any command name to inspect it.

## Recommended setup: Zsh plugin

```bash
cd /Users/wildoperator/bigmake
make install
```

`make install` installs `bigmake`, installs the Forge skills, and adds the plugin source line to `~/.zshrc` if it is not already present.

Reload your shell after installation:

```bash
exec zsh
```

The plugin enables Zsh's `nonomatch` option so `command?` stays literal long enough for the lookup handler to inspect it.

What the plugin does:

1. Hooks `command_not_found_handler` for supported tools like `brew`, `gls`, `copilot`, and `codex`.
2. Prompts to install the missing command with `bigmake`.
3. Retries the original command after installation when the binary becomes available.
4. Adds `command?` lookups such as `git?` or `rg?`, showing the resolved path, any alias definition, any function source, and the strongest Homebrew and npm matches.
5. Adds terminal multiline editing: `Ctrl-J` inserts a newline, while plain `Enter` submits the command line.
6. When the buffer starts with `:`, continuation lines use a Forge-style prompt (`forge> ` by default). Override it with `BIGMAKE_COLON_PS2` before sourcing the plugin.

`ls` itself still uses the saved config in `~/.config/bigmake/ls.zsh` and transparently delegates future `ls` calls to either system `ls` or `gls`. To open the guided `ls` setup, run `bigmake ls` (or `make ls` if you use the wrapper alias).

## Multiline input

The plugin binds:

| Key | Behavior |
| --- | --- |
| `Enter` | Submit the current command line. |
| `Ctrl-J` | Insert a newline without submitting. |

For colon-started buffers, such as `:`, continuation lines use a Forge-style prompt:

```text
forge>
```

Customize it before sourcing the plugin:

```zsh
BIGMAKE_COLON_PS2="more> "
```

## Built-in targets

The underlying runtime supports these targets directly:

| Target | Behavior |
| --- | --- |
| `brew` | Installs Homebrew if `brew` is missing. |
| `gls` | Installs `coreutils` with Homebrew, then suggests `alias ls='gls --color=auto'`. |
| `ls` | Walks through a guided `ls` setup, optionally installs `gls`, and prints the alias matching your preferences. |
| `copilot` | Installs the Copilot CLI with Homebrew (`copilot-cli`). |
| `codex` | Installs the Codex CLI with Homebrew (`codex`). |

## Direct runtime usage

```bash
$HOME/.local/bin/bigmake brew
$HOME/.local/bin/bigmake gls
$HOME/.local/bin/bigmake ls
$HOME/.local/bin/bigmake git?
$HOME/.local/bin/bigmake copilot
$HOME/.local/bin/bigmake codex
```

## Optional make wrapper

If you still want `make brew`-style commands outside Make-based projects:

```bash
alias make="$HOME/.local/bin/bigmake"
```

The wrapper only handles built-in installer targets and `command?` lookups when there is no `GNUmakefile`, `makefile`, or `Makefile` in the current directory. Otherwise it delegates to the real system `make`.

## Extending it

Add more installer targets in `lib/bigmake.sh` by:

1. Extending `bigmake::is_known_target`.
2. Adding a matching `bigmake::install::<target>` function.

To expose a new plain missing-command install through Zsh, also extend `bigmake_plugin_has_target` in `bigmake.plugin.zsh`.

The runtime and plugin are intentionally small so they stay easy to inspect.
