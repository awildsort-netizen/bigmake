# bigmake

`bigmake` is provider-discovery make.

```text
make builds files
bigmake certifies capabilities
```

A target is the name of a thing that should exist. A provider is an operator that can make it exist. A test is proof that it now exists. A stamp is durable certification that the capability exists.

```text
target -> desired capability
capability -> candidate providers
provider -> action plan
action plan + tests -> proof
proof -> stamp
certified stamps -> compiled plugin exports
```

The plugin is not the source of truth. Certified capabilities are the source of truth. The plugin is only a compiled export surface for capabilities that have already passed their tests.

## What bigmake does

Bigmake turns an intent like `make ls`, `make brew`, or `make ?` into a capability-resolution problem:

1. Parse the target into a desired capability.
2. Discover candidate providers in parallel.
3. Score candidates using query, context, locality, safety, and feedback.
4. Choose and run an action plan.
5. Verify the result with tests.
6. Emit proof artifacts and stamps.
7. Compile certified shell exports into one plugin surface.

Examples:

| Target | Desired capability |
| --- | --- |
| `make brew` | `command:brew` and `provider:brew` |
| `make ls` | `command:ls/customized` |
| `make ?` | `query:capability` and `command:?` |
| `make forge_prompt` | `shell:forge_prompt_behavior` |

## Current user-facing behavior

The shell runtime currently provides a compatibility surface while the capability graph is being built out:

- missing-command handling for supported tools such as `brew`, `gls`, `copilot`, and `codex`
- `command?` lookups such as `git?` or `rg?`
- `ls` customization through `~/.config/bigmake/ls.zsh`
- terminal multiline editing where `Ctrl-J` inserts a newline and `Enter` submits
- Forge-style prompt behavior for colon-started shell buffers

## Install

```bash
cd /Users/wildoperator/bigmake
make install
```

`make install` installs `bigmake`, installs the Forge skills, and adds the plugin source line to `~/.zshrc` if it is not already present.

Reload your shell after installation:

```bash
exec zsh
```

## Usage

After installation, use the short command names:

```bash
bigmake brew
bigmake ls
bigmake git?
```

If you want bigmake to feel like make for missing capabilities, add the wrapper alias:

```bash
alias make=bigmake
```

Then use:

```bash
make brew
make ls
make ?
```

The wrapper delegates to the real system `make` when the current directory has `GNUmakefile`, `makefile`, or `Makefile`.

## Capability graph

Capabilities are named certified states. Requirements can be `hard`, `soft`, `alternative`, `generated`, or `unsafe`.

```text
forge_prompt:
  hard requires command:forge
  generated emits shell:forge_prompt_behavior

ls_customization:
  alternative requires command:gls OR provider:brew
  generated emits command:ls/customized
```

## Feature registry

Features are local. Each feature directory declares the capabilities and operators it owns.

```text
features/
  question_mark/
  ls_customization/
  forge_prompt/
  brew_provider/
  npm_provider/
  gh_provider/
```

Current manifests compile into registry indexes:

```bash
make registry
```

Generated files:

```text
build/registry.json
build/operators.index.json
build/capabilities.index.json
```

Validate everything with:

```bash
make check
```

## Initial features

- `brew_provider` certifies Homebrew as an installed command and package provider.
- `npm_provider` certifies npm as a package provider for global command packages.
- `gh_provider` certifies GitHub CLI as a provider for extensions and GitHub-hosted tools.
- `question_mark` provides command and capability lookup behavior for `?` and `command?`.
- `ls_customization` certifies customized `ls` behavior such as color and directory-first listing.
- `forge_prompt` certifies Forge-oriented prompt and multiline shell behavior, after `forge` exists.

## Proofs, plugins, and feedback

A target is not certified until its tests pass. Successful certification should emit `.ok` and `.fit.json` proof artifacts under `state/stamps`.

Certified feature exports compile into one shell integration surface, but the plugin remains downstream of proof stamps rather than the source of truth.

Candidate selection should use scoring and feedback instead of endless target branches. Short or ambiguous targets should use history and sequence context, and unsafe or unclear actions should ask before mutating the system.

## Development commands

```bash
make registry   # compile feature manifests into indexes
make check      # validate skills, manifests, registry, and required files
make install    # install bigmake and skills
make list       # show install paths
```

## Design rules

1. Keep features local.
2. Compile certified feature outputs into one plugin.
3. Do not make one giant global script.
4. Prefer scoring and feedback over hand-tuned target branches.
5. Treat tests as capability constraints, not post-checks.
6. Treat stamps as proof artifacts.
7. Do not let discovery mutate the system.
8. Ask before unsafe or ambiguous actions.
9. Support sequence/history-based classification for ambiguous target resolution.
