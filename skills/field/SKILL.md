---
name: field
description: Analyze or design software as a field of composable operators. Use when the user asks about dependency composition, function/operator graphs, provider discovery, runtime type validation, data-flow architecture, wiring code together, resolving missing inputs, composing transformations, or reasoning about code locality/cycles/proofs through operators and constraints.
---

# Field

Treat a program as a living field of operators: values, functions, validators, providers, adapters, and loops that transform or certify other values. Use this skill to map that field, find composition paths, and improve how parts connect.

## Core Model

An **operator** is anything that can provide, transform, validate, adapt, or compose values.

Common operator forms:

- **Zero-input operators**: constants, config values, open files, environment variables, singletons, factories.
- **Unary operators**: validators, parsers, adapters, mappers, enrichers.
- **Multi-input operators**: constructors, services, reducers, dependency-injected functions.
- **Higher-order operators**: functions that accept or return functions, strategies, callbacks, pipelines.
- **Type operators**: runtime checks that refine a value into a more trusted type or state.
- **Loop operators**: feedback cycles with an onramp, accumulator, convergence condition, or epoch boundary.

A **type neighborhood** is the trusted region a value enters after its constraints are known. For example, a raw number becomes a `Positive` after passing `value > 0`; a tensor becomes `TwoDimensionalTensor` after shape validation.

## Workflow

1. **Define the goal**
   - Identify what needs to be produced, validated, transformed, wired, or proven.
   - Name the desired output type/state and any constraints.

2. **Inventory candidate operators**
   - Search local code first.
   - Include functions, classes, constructors, constants, configs, validators, protocols, interfaces, fixtures, and tests.
   - For each operator, record:
     - name
     - file and line reference
     - inputs
     - output
     - constraints/preconditions
     - side effects
     - local context from folder, filename, docs, parameter names, type hints, and nearby code

3. **Build the operator graph**
   - Draw edges from providers to consumers.
   - Treat validators as edges that refine trust.
   - Treat adapters/parsers as bridges between neighborhoods.
   - Treat constants/config as zero-input providers.

4. **Resolve composition paths**
   - Prefer local, semantically close providers before distant generic ones.
   - Prefer providers whose names, types, file context, and docs match the consumer.
   - If multiple candidates fit, rank them and explain ambiguity.
   - For complex ranking, feedback loops, learned selection, or test-driven fit, apply the `scoring` skill.
   - If no candidate fits, propose the smallest missing operator.

5. **Check constraints and cycles**
   - Validate preconditions before values enter stricter neighborhoods.
   - Allow cycles only when there is a clear onramp, state boundary, and stopping/convergence condition.
   - Flag hidden side effects or global state that make composition fragile.

6. **Recommend changes**
   - Suggest wiring, adapters, validators, renamed abstractions, or extracted operators.
   - Prefer small operators with explicit inputs/outputs over large objects with vague responsibilities.
   - Preserve existing architecture unless the graph shows repeated friction.

## Operator Embedding Heuristics

When matching an input to a provider, use all available locality and semantic signals:

- folder path
- filename
- function/class/variable name
- parameter names
- type hints or protocol conformance
- return type
- comments and docs
- imports
- tests
- call sites
- line proximity
- domain words near the operator

Example: if `Connection(host, port)` appears in `sql.py` near postgres code, prefer `postgres_url`, `parse_postgres_url`, or `PostgresConfig` over a generic URL provider.

## Use Cases

### Dependency composition

Find what can satisfy a function/class input without manually wiring everything. Recommend the nearest provider or smallest adapter.

### Runtime type confidence

When a value needs stronger guarantees, add a type operator:

- `is_positive(number) -> PositiveNumber`
- `assert_tensor_rank(tensor, 2) -> Matrix`
- `parse_beta_threshold(raw_config) -> BetaThreshold`

### Polymorphism

If a consumer requires a protocol/interface, search for structurally compatible providers before adding explicit coupling.

### Locality

Keep frequently composed operators near each other. If the same distant lookup recurs, suggest moving, re-exporting, or introducing a local facade.

### Arrays and pipelines

If one operator maps `A -> B`, consider whether an array/pipeline operator should map `[A] -> [B]`, stream values, batch work, or shard work.

### Proof search

Define initial conditions, allowed transforms, validators, and target conditions. Search for a composition path and identify missing proof steps.

## Output Format

When applying this skill, produce:

1. **Goal**: target output/state/constraint.
2. **Operators Found**: table or bullets with code references.
3. **Composition Path**: provider-to-consumer chain.
4. **Gaps/Ambiguities**: missing operators, weak matches, unsafe cycles.
5. **Recommendation**: concrete wiring/refactor/validator steps.

Keep the answer grounded in inspected code. If code was not inspected, say the result is conceptual.
