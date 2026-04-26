# Plan: Bigmake as Provider-Discovery Make

## Architecture Mantra

```text
make builds files
bigmake certifies capabilities
```

Bigmake is not primarily a system for building known targets from known dependencies. It is a provider-discovery runtime for making missing capabilities appear, verifying them, and recording proof that they exist.

```text
target: name of a thing that should exist
provider: operator that can make it exist
test: proof that it now exists
stamp: durable certification that it exists
```

The core resolution spell is:

```text
target -> desired capability
capability -> candidate providers
provider -> action plan
action plan + tests -> proof
proof -> stamp
certified stamps -> compiled plugin exports
```

The plugin is not the source of truth. Certified capabilities are the source of truth. The plugin is only a compiled export surface for capabilities that have already passed their tests.

## Current State

The current implementation already contains useful seeds:

- `bin/bigmake` is a small runtime entrypoint.
- `lib/bigmake.sh` handles target dispatch, Homebrew installation, command inspection, package lookup, and built-in installers.
- `bigmake.plugin.zsh` catches missing commands, supports `command?` lookups, wraps `ls`, and contains prompt/multiline shell behavior.

The main limitation is that behavior is currently branch-based and centralized. Known targets are hard-coded, provider search is embedded in shell functions, scoring is duplicated between runtime and plugin code, and feature concerns are mixed into one large plugin file.

The goal is to preserve the current usefulness while replacing hard-coded target branches with a capability graph and local feature directories.

## Desired System Model

Bigmake should resolve:

```text
intent
  -> discover candidate providers
  -> score candidates
  -> choose an action
  -> resolve action requirements
  -> execute the action
  -> run verification tests
  -> emit proof artifacts
  -> compile certified exports into one plugin
  -> update feedback for future scoring
```

Field model mapping:

| Field concept | Bigmake concept |
| --- | --- |
| Dependency | Operator requirement |
| Provider | Zero-input or query-input operator |
| Test | Constraint input |
| Target | Certified capability |
| Stamp | Proof artifact certifying capability existence |
| Scoring | Operator choosing among possible providers |
| Feedback loop | Success/failure history updating future scoring |

## Proposed Directory Layout

```text
bigmake/
  bin/
    bigmake

  lib/
    bigmake.sh
    core/
      query.sh
      registry.sh
      graph.sh
      discovery.sh
      scoring.sh
      selection.sh
      action.sh
      verify.sh
      stamps.sh
      feedback.sh
      plugin_compile.sh
    providers/
      path.sh
      brew.sh
      npm.sh
      gh.sh
      system.sh
      scripts.sh

  features/
    question_mark/
      feature.json
      operators.sh
      tests.sh
      plugin.zsh
      completions.zsh

    ls_customization/
      feature.json
      operators.sh
      tests.sh
      plugin.zsh

    forge_prompt/
      feature.json
      operators.sh
      tests.sh
      plugin.zsh

    brew_provider/
      feature.json
      operators.sh
      tests.sh

    npm_provider/
      feature.json
      operators.sh
      tests.sh

    gh_provider/
      feature.json
      operators.sh
      tests.sh

  build/
    registry.json
    operators.index.json
    capabilities.index.json
    bigmake.plugin.zsh

  state/
    stamps/
      capability/
      feature/
      plugin/
    feedback/
      decisions.jsonl
      outcomes.jsonl
      scorer.fit.json
    cache/
      provider-results/
```

## Feature Directory Contract

Each feature directory is local and self-contained. A feature should declare:

- capabilities it can satisfy
- provider operators
- install/action operators
- verification tests
- proof artifacts it emits
- optional shell hooks, aliases, completions, or config fragments

A feature directory should not reach into another feature's implementation. Cross-feature wiring happens through declared capabilities.

Example:

```text
features/ls_customization/
  feature.json       # static declaration
  operators.sh       # provider/action operators
  tests.sh           # verification operators
  plugin.zsh         # optional shell export
```

## Feature Manifest Shape

Example manifest:

```json
{
  "id": "ls_customization",
  "version": "0.1.0",
  "description": "Certifies customized ls behavior.",
  "capabilities": [
    {
      "id": "command:ls/customized",
      "aliases": ["ls"],
      "description": "An ls command with certified color and directory ordering behavior."
    }
  ],
  "requires": [],
  "providers": [
    {
      "id": "ls_customization.detect_existing",
      "kind": "provider",
      "inputs": ["query"],
      "outputs": ["candidate"],
      "function": "bigmake_feature_ls_detect_existing"
    },
    {
      "id": "ls_customization.propose_coreutils",
      "kind": "provider",
      "inputs": ["query", "capability:provider:brew?"],
      "outputs": ["candidate"],
      "function": "bigmake_feature_ls_propose_coreutils"
    }
  ],
  "actions": [
    {
      "id": "ls_customization.configure",
      "kind": "action",
      "inputs": ["candidate"],
      "outputs": ["action_result"],
      "function": "bigmake_feature_ls_configure",
      "side_effects": ["writes_user_config", "exports_plugin_fragment"]
    }
  ],
  "tests": [
    {
      "id": "ls_customization.verify_command",
      "kind": "test",
      "inputs": ["action_result"],
      "outputs": ["proof"],
      "function": "bigmake_feature_ls_verify_command"
    },
    {
      "id": "ls_customization.verify_flags",
      "kind": "test",
      "inputs": ["action_result"],
      "outputs": ["proof"],
      "function": "bigmake_feature_ls_verify_flags"
    }
  ],
  "exports": {
    "plugin": "plugin.zsh"
  }
}
```

## Operator Interface

Operators should communicate through JSON or JSON lines so that the core can compose them without knowing their internals.

### Provider Operator

Input:

```json
{
  "query": {
    "raw": "ls",
    "target": "ls",
    "desired": ["command:ls/customized"],
    "context": {
      "os": "macos",
      "shell": "zsh"
    }
  }
}
```

Output:

```json
{
  "type": "candidate",
  "candidate_id": "ls_customization:coreutils",
  "feature": "ls_customization",
  "provider": "brew",
  "capability": "command:ls/customized",
  "action": "ls_customization.configure",
  "requires": ["command:brew"],
  "tests": [
    "ls_customization.verify_command",
    "ls_customization.verify_flags"
  ],
  "effects": ["install:brew:coreutils", "writes_user_config"],
  "facts": {
    "package": "coreutils",
    "binary": "gls",
    "flags": ["--color=auto", "--group-directories-first"]
  },
  "explain": [
    "GNU coreutils provides gls.",
    "gls supports color and directory-first ordering."
  ]
}
```

### Action Operator

Input: selected candidate JSON.

Output:

```json
{
  "type": "action_result",
  "candidate_id": "ls_customization:coreutils",
  "status": "applied",
  "facts": {
    "config_file": "~/.config/bigmake/ls.zsh",
    "backend": "gls",
    "flags": ["--color=auto", "--group-directories-first"]
  }
}
```

### Test Operator

Input: action result JSON.

Output:

```json
{
  "type": "proof",
  "test_id": "ls_customization.verify_flags",
  "status": "pass",
  "assertions": [
    {
      "name": "supports_color",
      "status": "pass"
    },
    {
      "name": "supports_directories_first",
      "status": "pass"
    }
  ]
}
```

## Capability Graph Semantics

Capabilities are named states that have been certified by tests.

Examples:

```text
command:brew
provider:brew
command:ls
command:ls/customized
command:ls/color
command:ls/directories_first
query:command
query:capability
shell:forge_prompt_behavior
plugin:compiled
```

A candidate may require other capabilities:

```text
command:ls/customized
  requires command:brew if GNU ls is needed
  requires command:gls if directories-first behavior is requested
  emits command:ls/customized after tests pass
```

## Capability Requirement Kinds

A requirement can be:

- `hard`: must exist before the action runs.
- `soft`: improves candidate score if present, but does not block the plan.
- `alternative`: one of several capabilities must exist.
- `generated`: the action produces this capability after tests pass.
- `unsafe`: requires confirmation before mutation.

This gives the graph enough grammar to avoid every feature collapsing into either `requires: []` or an exact flat requirement list.

Examples:

```text
forge_prompt:
  hard requires command:forge
  generated emits shell:forge_prompt_behavior

ls_customization:
  alternative requires command:gls OR provider:brew
  generated emits command:ls/customized
```

Manifest shape:

```json
{
  "requirements": [
    {
      "kind": "hard",
      "capability": "command:forge"
    },
    {
      "kind": "alternative",
      "any_of": ["command:gls", "provider:brew"]
    },
    {
      "kind": "generated",
      "capability": "command:ls/customized"
    },
    {
      "kind": "unsafe",
      "capability": "mutation:install_package",
      "confirmation": "Install package before certifying capability?"
    }
  ]
}
```

The `forge_prompt` graph should explicitly express:

```text
command:forge
  -> shell:forge_prompt_behavior
```

In feature form:

```json
{
  "id": "forge_prompt",
  "requires": ["command:forge"],
  "capabilities": [
    {
      "id": "shell:forge_prompt_behavior",
      "aliases": ["forge_prompt"]
    }
  ]
}
```

## Target Resolution Algorithm

```text
resolve(target):
  query = parse_target(target)
  desired = infer_capabilities(query)

  if certified(desired) and fresh(desired):
    return existing stamp

  candidates = discover_all(query, desired)

  for candidate in candidates:
    expand candidate requirements

  feasible = []
  for candidate in candidates:
    if requirements are already certified:
      feasible += candidate
    else:
      subplans = resolve_requirements(candidate.requirements)
      if subplans exist:
        candidate.plan = subplans + candidate.action
        feasible += candidate

  scored = score(query, feasible, context, feedback)
  selected = select(scored)

  result = execute(selected.plan)
  proofs = run_tests(selected.tests, result)

  if required tests pass:
    stamp = emit_stamp(desired, selected, proofs)
    update_feedback(success)
    maybe_compile_plugin()
    return stamp

  update_feedback(failure)
  try next candidate or fail
```

## Parallel Provider Discovery

Provider discovery should fan out across independent, side-effect-free operators:

```text
query
  -> path.discover
  -> aliases.discover
  -> functions.discover
  -> features.discover
  -> local_scripts.discover
  -> brew.discover
  -> npm.discover
  -> gh.discover
  -> system.discover
  -> history.discover
  -> candidate stream
```

Discovery operators may be grouped:

```text
fast local group:
  path
  aliases
  functions
  feature registry
  local scripts
  existing stamps

network/package group:
  brew search
  npm search
  gh extension search
  system package search

history group:
  previous decisions
  recent failures
  accepted corrections
```

Selection waits until either:

1. all relevant providers finish,
2. a high-confidence certified local answer is found,
3. timeout expires and the best candidate is good enough.

Install or mutation actions must never run during discovery.

## Candidate Scoring Model

Start with a linear bootstrap model, then update it from outcomes.

```json
{
  "model_id": "bootstrap-linear-001",
  "weights": {
    "exact_alias": 3.0,
    "capability_match": 5.0,
    "already_installed": 2.5,
    "verified_stamp_exists": 3.5,
    "provider_trust": 1.5,
    "os_match": 2.0,
    "locality": 1.0,
    "prior_success_rate": 2.0,
    "prior_failure_rate": -3.0,
    "side_effect_cost": -1.5,
    "network_required": -0.5,
    "destructive": -100.0
  },
  "thresholds": {
    "auto_readonly": 0.70,
    "auto_safe": 0.90,
    "ask_before_mutation": 0.60,
    "ambiguous_gap": 0.10
  }
}
```

Feature vector example:

```json
{
  "candidate_id": "brew:coreutils",
  "features": {
    "exact_alias": 1,
    "capability_match": 1,
    "already_installed": 0,
    "verified_stamp_exists": 0,
    "provider_trust": 0.8,
    "os_match": 1,
    "locality": 0.6,
    "prior_success_rate": 0.75,
    "prior_failure_rate": 0.0,
    "side_effect_cost": 0.4,
    "network_required": 1,
    "destructive": 0
  }
}
```

Selection policy:

```text
score all candidates
sort descending
if top score passes threshold and score gap is large:
  select top
else:
  ask user or use sequence/history classifier
```

Scoring should replace hard-coded target-specific branches over time.

## Feedback Loop

Each candidate decision should be logged:

```json
{
  "query": "ls",
  "candidate": "brew:coreutils",
  "features": {
    "capability_match": 1,
    "os_match": 1,
    "already_installed": 0,
    "verification_strength": 0.9,
    "prior_success_rate": 0.8
  },
  "score": 0.91,
  "rank": 1,
  "decision": "selected",
  "model_version": "bootstrap-linear-001",
  "timestamp": "2026-04-26T00:00:00Z"
}
```

Each verification outcome should be logged:

```json
{
  "query": "ls",
  "candidate": "brew:coreutils",
  "outcome": "succeeded",
  "tests_passed": 4,
  "tests_total": 4,
  "reward": 1.0
}
```

This allows bigmake to evolve from hand-tuned rules toward regression/ranking behavior.

## Sequence and History-Based Ambiguity Resolution

Ambiguous targets should use recent command history and prior outcomes.

Example query context:

```json
{
  "raw": "f",
  "context": {
    "previous_command": "f",
    "previous_exit_code": 127,
    "cwd": "/Users/wildoperator/bigmake",
    "shell": "zsh"
  }
}
```

Possible interpretations:

```text
f as command target
f as typo for forge
f as local script
f as feature alias
f as package name
```

For short or ambiguous targets, bigmake should not blindly install a provider. It should surface candidates and ask for confirmation unless history strongly disambiguates.

## Proof Artifact Model

Every certified capability emits:

```text
state/stamps/capability/<safe-capability-name>.ok
state/stamps/capability/<safe-capability-name>.fit.json
```

Examples:

```text
command:brew
  -> command.brew.ok
  -> command.brew.fit.json

command:ls/customized
  -> command.ls.customized.ok
  -> command.ls.customized.fit.json

shell:forge_prompt_behavior
  -> shell.forge_prompt_behavior.ok
  -> shell.forge_prompt_behavior.fit.json
```

Proof schema:

```json
{
  "capability": "command:brew",
  "target": "brew",
  "status": "certified",
  "candidate": {
    "id": "brew_provider:official_installer",
    "provider": "brew_provider",
    "score": 0.94
  },
  "requirements": [],
  "actions": [
    {
      "id": "brew.install_homebrew",
      "status": "skipped",
      "reason": "brew already installed"
    }
  ],
  "tests": [
    {
      "id": "brew.verify_command_exists",
      "status": "pass"
    },
    {
      "id": "brew.verify_version",
      "status": "pass",
      "observed": "Homebrew 4.x"
    }
  ],
  "exports": [],
  "created_at": "2026-04-26T00:00:00Z",
  "expires_at": null,
  "environment": {
    "os": "macos",
    "shell": "zsh"
  }
}
```

## Plugin Compilation Model

Feature plugin fragments should compile into one generated plugin.

Input:

```text
certified feature stamps
feature manifests
plugin fragments
core plugin prelude
```

Output:

```text
build/bigmake.plugin.zsh
state/stamps/plugin/plugin.compiled.ok
state/stamps/plugin/plugin.compiled.fit.json
```

Compilation steps:

1. Load manifests.
2. Select features with exportable plugin fragments.
3. Check required capabilities for each export.
4. Topologically sort exports.
5. Concatenate with boundaries and provenance comments.
6. Validate generated Zsh syntax.
7. Run plugin smoke tests.
8. Stamp compiled plugin.

The generated plugin should include certified feature outputs only. Features stay local; users source one plugin.

## Example: `make brew`

Intent:

```text
target = brew
desired = command:brew
```

Flow:

```text
discover:
  path.detect_brew
  brew.install_homebrew candidate

score:
  existing path candidate wins if brew exists
  official installer wins if missing

act:
  no-op or install Homebrew

verify:
  command -v brew
  brew --version
  brew --prefix

stamp:
  command.brew.ok
  provider.brew.ok
```

## Example: `make ls`

Intent:

```text
target = ls
desired = command:ls/customized
```

Flow:

```text
discover:
  system ls exists
  gls exists
  coreutils via brew
  ls_customization feature

resolve requirements:
  if directories-first is requested and gls is missing:
    require command:brew
    install coreutils

act:
  write ls config
  compile ls plugin fragment

verify:
  ls wrapper exists in shell plugin
  backend supports selected flags
  behavior sample passes

stamp:
  command.ls.customized.ok
```

## Example: `make ?`

Intent:

```text
target = ?
desired = query:capability
```

Flow:

```text
discover:
  feature registry
  certified stamps
  recent failed command
  provider families

act:
  display capability/help view

verify:
  command returns zero
  output includes certified capabilities
  output includes discoverable providers

stamp:
  command.question_mark.ok
```

## Example: `make forge_prompt`

Intent:

```text
target = forge_prompt
desired = shell:forge_prompt_behavior
```

Graph:

```text
command:forge
  -> forge_prompt feature
  -> configure zle/prompt behavior
  -> verify prompt behavior
  -> shell:forge_prompt_behavior
```

Flow:

```text
resolve command:forge
configure prompt hooks
verify colon prompt and multiline behavior
compile plugin fragment
stamp shell.forge_prompt_behavior
```

## Initial Feature Set

### `features/brew_provider`

Capabilities:

```text
command:brew
provider:brew
```

Operators:

```text
path.detect_brew
brew.install_homebrew
brew.activate_shellenv
brew.verify
brew.discover_formula
brew.install_formula
brew.verify_formula
```

### `features/npm_provider`

Capabilities:

```text
command:npm
provider:npm
```

Operators:

```text
path.detect_npm
npm.search_package
npm.install_global
npm.verify_global_binary
```

### `features/question_mark`

Capabilities:

```text
query:command
query:capability
command:?
```

Operators:

```text
question_mark.parse_suffix
question_mark.describe_command
question_mark.describe_capability
question_mark.show_candidates
question_mark.offer_action
```

### `features/ls_customization`

Capabilities:

```text
command:ls/customized
command:ls/color
command:ls/directories_first
```

Operators:

```text
ls.detect_system
ls.detect_gls
ls.propose_coreutils
ls.configure
ls.verify_color
ls.verify_directories_first
ls.verify_wrapper
```

### `features/forge_prompt`

Capabilities:

```text
shell:forge_prompt_behavior
```

Requires:

```text
command:forge
```

Operators:

```text
forge.detect
forge_prompt.configure_zle
forge_prompt.verify_prompt
forge_prompt.verify_multiline
```

## Implementation Phases

### Phase 1: Add manifests without changing behavior

Create `features/*/feature.json` for current behavior. Keep existing runtime and plugin intact.

### Phase 2: Build registry compiler

Compile manifests into:

```text
build/registry.json
build/operators.index.json
build/capabilities.index.json
```

### Phase 3: Extract shared scoring

Move scoring into one shared core module and eliminate duplicated scoring logic between runtime and plugin behavior.

### Phase 4: Convert `brew` into the first real feature

`brew` is the cleanest starting point because its proof is simple:

```text
command -v brew
brew --version
brew --prefix
```

### Phase 5: Add stamps

Certify `make brew` with:

```text
state/stamps/capability/command.brew.ok
state/stamps/capability/command.brew.fit.json
```

### Phase 6: Convert `question_mark`

Move command and capability lookup into the `question_mark` feature.

### Phase 7: Convert `ls_customization`

Move `ls` setup, config writing, wrapper export, and behavior verification into a certified feature.

### Phase 8: Add plugin compilation

Generate `build/bigmake.plugin.zsh` from certified feature fragments.

### Phase 9: Add feedback logging

Record decisions and outcomes in JSONL.

### Phase 10: Add sequence/history classifier

Use recent commands, failures, corrections, and accepted actions to disambiguate short or ambiguous targets.

## Non-Goals

- Do not make one giant global script.
- Do not expand endless hand-tuned target branches.
- Do not treat package installation as success without verification.
- Do not let discovery operators mutate the system.
- Do not auto-install ambiguous or high-risk candidates without confirmation.

## Success Criteria

Bigmake should be able to say:

```text
bigmake certified <capability>
using <provider/action>
because <tests passed>
recorded in <proof artifact>
```

A successful implementation means:

- features stay local,
- providers are discoverable in parallel,
- candidates are scored rather than branch-selected,
- tests act as constraints,
- stamps certify capabilities,
- shell exports compile into one plugin,
- feedback improves future selection.
