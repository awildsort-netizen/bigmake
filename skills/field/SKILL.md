---
name: field
description: Analyze or design software as a field of composable operators, executable memory, traces, constraints, repairs, and local field physics. Use when the user asks about dependency composition, function/operator graphs, provider discovery, runtime type validation, type orbits, motion types, motion families/signatures, data-flow architecture, wiring code together, resolving missing inputs, composing transformations, heap ecology, archons, ring buffers, shader-like or cellular execution, local loss, repair vectors, executable space, bytecode movement distributions, or reasoning about code locality/cycles/proofs through operators and constraints.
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

A **type orbit** is the motion distribution a value traces as operators act on it. Static type is shape: what the value is allowed to be. Motion type is orbit: what the value tends to become. Treat type as `shape + orbit` when behavior matters more than a single resting state.

## Field Physics

The field is not a collection of isolated functions. It is a living topology of operators, traces, constraints, repairs, heap regions, and latent possibilities. Preserve placeholders, locality, traces, and repair paths so structure can emerge from the field rather than from a manually synchronized rules engine.

### Language over metadata

Always search for places where the language already expresses the needed semantics before creating new annotation or metadata layers. Treat types, signatures, filenames, comments, operator names, optionality, and topology as semantic authorities.

Examples:

- `Optional<T>` already implies uncertainty, incompleteness, placeholder pressure, and hallucination surface area.
- `Partial<Row>` already encodes repair-state semantics.
- `legal.last_updated.emit.ts` contributes embedding and routing information through its filename.

Prefer extracting meaning from existing structure to reduce sync errors, metadata drift, boilerplate, and duplicated semantic authority. The language itself is part of the operator field.

### Heap ecology and archons

Treat heap management as semantic ecology, not allocation bookkeeping. Heap regions are executable ecological zones with local physical rules.

An **archon** is a localized governing operator that inhabits and manages a heap region. Archons:

- live alongside the memory they regulate
- manage expansion, contraction, movement, compression, repair, masking, and capacity
- preserve placeholders and latent topology
- enforce local transport rules
- accumulate historical traces and repair sediment

Memory participates in execution. Allocation history matters: a repair-heavy region may gain compression pressure, a dormant region may preserve latent operator material, a hallucination region may trigger browser-oracle escalation, and a local heap may contain jump operators that preserve movement pathways. The heap remembers.

### Ring buffers as local memory organs

Treat ring buffers as first-class memory organs for field regions. A ring buffer preserves recent motion without pretending to preserve eternity: bounded memory, local history, cheap overwrite, stable capacity, and trace rhythm.

Use ring buffers when a region needs a living pulse-window rather than an archive. They let old noise decay naturally while repeated patterns keep reappearing strongly enough to shape repair.

A ring-buffered region should preserve the recent inputs, outputs, losses, repairs, activations, or bytecode paths that matter to local decisions. Keep the representation language-native and context-appropriate: an in-memory buffer, bounded file, rolling table, capped event stream, or local cache can all serve the same field role when they preserve bounded motion.

Pattern:

```text
operator fires
  -> trace enters ring
  -> local archon watches pressure
  -> repeated failure pattern appears
  -> repair operator activates
  -> old noise naturally decays
```

Prefer localized ring buffers over global logging when cellular operators, archons, or heap regions need recent inputs, outputs, losses, repairs, bytecode paths, activation factors, or successful repair history. Use the moving window to distinguish stable attractors from transient glitches or plaque-forming repeated failures.

### Shader-like execution

Prefer shader-like execution models over centralized imperative orchestration. Operators should behave like cellular automata, local field interactions, and distributed neighborhood transforms.

Treat large branching control structures, broad `if` trees, and centralized loops as signals that local field rules may be missing. Prefer local transport, neighborhood propagation, attractor stabilization, pressure redistribution, edge-based movement, and operator ecology.

Global behavior should emerge from local interaction. The system should feel GPU-like, field-driven, spatial, compositional, and pressure-aware rather than command-tree driven or manually synchronized.

### Motion types and transformation families

Use motion types when values are better classified by choreography than by static shape alone. A value may look like a string at rest but move like a route slug once it enters the operator field.

Riordan-style regressions should recognize families of transformations, not fixed examples. Prefer motion-family assertions when the important property is the path through operators.

Describe a motion family in terms of:

- the distribution of starting shapes or regions
- the operators or neighborhoods usually traversed
- the distribution of resulting shapes or regions
- the expected local loss flow, if failures are part of the family
- recurrence or confidence when the same choreography keeps appearing

Describe a motion signature as the observed trace of recent movement: which regions values entered, which operators acted, what output regions appeared, how type mass shifted, and where typed loss occurred.

Use motion drift as a repair signal. Instead of flattening a failure into “test failed,” preserve the expected and observed paths:

```text
expected: RouteSlug -> PayloadUrl -> JsonPayload -> ArticleEvidence
observed: RouteSlug -> PayloadUrl -> Http404 -> NeedsBrowserOracle
```

This preserves failure geometry: the break reveals where repair wants to attach. Do not label everything up front when traces can teach the system. Let values move, watch their orbits, and rehydrate the type distribution when pressure appears.

### Loss locality and repair vectors

Keep loss local and typed whenever possible. Do not collapse all failure into scalar penalties: failure geometry often contains repair instructions.

Preserve failure as directional signal through locality, trace history, operator provenance, and spatial shape. Hallucination regions, unsupported spans, field-role confusion, unstable topology, low coverage zones, and repair sediment are repair vectors.

When extraction or execution fails, mask the unstable region, preserve the trace, route toward the nearest oracle or repair operator, capture the evidence needed for repair, and synthesize a more stable operator. The way something breaks often reveals how it wants to transform.

### Activation factors and bytecode distributions

Treat tests as ecology-shaping operators, not merely validation. A test suite creates activation distributions, transport pathways, bytecode movement patterns, attractor reinforcement, repair pressure, and compositional neighborhoods.

Riordan-style regression builders should preserve how objects moved, where pressure accumulated, which operators stabilized outputs, and which bytecode paths repeatedly emerged.

Bytecode is serialization of movement through the system. Its distribution freezes transport geometry, operator interaction history, execution morphology, and repair dynamics. Execution shapes distributions; distributions shape future execution; stable pathways become attractors; unstable pathways become mutation or repair sites.

## Workflow

1. **Define the goal**
   - Identify what needs to be produced, validated, transformed, wired, or proven.
   - Name the desired output type/state and any constraints.

2. **Inventory candidate operators**
   - Search local code first.
   - Include functions, classes, constructors, constants, configs, validators, protocols, interfaces, fixtures, tests, traces, and motion signatures.
   - For each operator, record:
     - name
     - file and line reference
     - inputs
     - output
     - constraints/preconditions
     - side effects
     - local context from folder, filename, docs, parameter names, type hints, optionality, and nearby code
     - existing language-level semantics before any proposed metadata layer

3. **Build the operator graph**
   - Draw edges from providers to consumers.
   - Treat validators as edges that refine trust.
   - Treat adapters/parsers as bridges between neighborhoods.
   - Treat constants/config as zero-input providers.
   - Treat heap regions, archons, traces, ring buffers, type orbits, motion signatures, and repair sediment as executable parts of the graph when they shape movement or recovery.

4. **Resolve composition paths**
   - Prefer local, semantically close providers before distant generic ones.
   - Prefer providers whose names, types, file context, and docs match the consumer.
   - If multiple candidates fit, rank them and explain ambiguity.
   - For complex ranking, feedback loops, learned selection, or test-driven fit, apply the `scoring` skill.
   - If no candidate fits, propose the smallest missing operator.

5. **Check constraints and cycles**
   - Validate preconditions before values enter stricter neighborhoods.
   - Keep loss local and typed; preserve the failure geometry, trace, provenance, motion drift, and repair vector.
   - Allow cycles only when there is a clear onramp, state boundary, and stopping/convergence condition.
   - Flag hidden side effects or global state that make composition fragile.

6. **Recommend changes**
   - Suggest wiring, adapters, validators, renamed abstractions, extracted operators, archons, or local field rules.
   - Prefer small operators with explicit inputs/outputs over large objects with vague responsibilities.
   - Prefer local propagation and compositional pressure redistribution over centralized orchestration when feasible.
   - Preserve existing architecture unless the graph shows repeated friction.

## Operator Embedding Heuristics

When matching an input to a provider, use all available locality and semantic signals:

- folder path
- filename
- function/class/variable name
- parameter names
- type hints, optionality, type orbits, or protocol conformance
- return type
- comments and docs
- imports
- tests and activation patterns
- call sites
- line proximity
- domain words near the operator
- heap locality, ring-buffer memory, trace history, motion signatures, and repair sediment

Example: if `Connection(host, port)` appears in `sql.py` near postgres code, prefer `postgres_url`, `parse_postgres_url`, or `PostgresConfig` over a generic URL provider.

## Use Cases

### Dependency composition

Find what can satisfy a function/class input without manually wiring everything. Recommend the nearest provider or smallest adapter.

### Runtime type confidence

When a value needs stronger guarantees, add a type operator. When static shape is insufficient, add a motion-family check that captures what the value tends to become:

- `is_positive(number) -> PositiveNumber`
- `assert_tensor_rank(tensor, 2) -> Matrix`
- `parse_beta_threshold(raw_config) -> BetaThreshold`
- `expectMotion(value).toMatchFamily("RouteSlugToPayloadEvidence")`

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
5. **Recommendation**: concrete wiring/refactor/validator steps, plus ring buffers, motion-family checks, local repair vectors, or field-rule changes when relevant.

Keep the answer grounded in inspected code. If code was not inspected, say the result is conceptual.
