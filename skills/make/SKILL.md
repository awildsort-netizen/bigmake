---
name: make
description: Design make-based systems as concrete implementations of the field skill: dependencies are operator inputs, tests are constraint inputs, targets are certified outputs, and files are typed memory. Use when reasoning about Makefiles, build graphs, test-driven dependencies, training loops, scoring systems, regression classifiers, sequence classifiers, proof artifacts, ring-buffer traces, motion signatures, type-orbit files, or file-based operator pipelines.
---

# Make Field

Treat a make-based system as a concrete implementation of the `field` skill. A make rule is an operator boundary:

```make
target: dependency_a dependency_b tests
	recipe
```

Field form:

```text
(dependency_a, dependency_b, tests) -> target
```

## Relationship to Field

Apply the `field` skill as the conceptual parent before designing non-trivial make systems. Use this skill when the field needs a file-backed execution substrate.

Map field physics into make mechanics:

| Field concept | Make implementation |
| --- | --- |
| operator | rule, script, recipe, or phony target |
| operator input | prerequisite file or order-only dependency |
| typed value | file with path, extension, schema, and freshness |
| type neighborhood | validated artifact guarded by tests or proof stamps |
| trace | intermediate file, log, captured output, `.fit.json`, `.ring.jsonl`, or `.ok` artifact |
| ring buffer | bounded recent-history file such as `.field/recent.failures.jsonl` or `.field/recent.bytecode.jsonl` |
| type orbit | observed path from input file type through operator targets into output file type |
| motion signature | `.field/motion-signature.json` or `.field/motion/*.json` summarizing trace triples and family mass |
| archon | local target/script that governs a region such as `.field/`, `build/`, cache, or generated corpus |
| local loss | failing target, diff, unsupported span, test failure, or low-fit artifact |
| repair vector | target that masks, regenerates, validates, or routes unstable material |
| activation distribution | set of tests, targets, and prerequisites repeatedly exercised |

Prefer make graphs that preserve locality and repair paths. Avoid turning the Makefile into a centralized command tree; let small targets, files, proof artifacts, and bounded ring-buffer traces carry the topology.

## Core Model

Map Make concepts into field concepts:

| Make concept | Field meaning |
| --- | --- |
| target | operator output |
| dependency | operator input |
| recipe | operator implementation |
| file | typed value |
| test | constraint input |
| stamp or `.ok` file | proof artifact |
| timestamp | freshness / validity |
| rebuild | recomputation under changed constraints |

Core principle: make is executable field topology. Dependencies are operator requirements, tests are dependencies too, and files are typed memory surfaces that preserve traces across runs.

A build product should depend not only on source files and tools, but on the tests that define whether the output is valid:

```text
inputs + operator + tests -> certified output
```

If tests change, the proof expires and the target must be rebuilt.

## Operator Types

### Source Operators

Files that provide raw values:

```text
manuscript.md
examples.jsonl
config.json
```

### Transform Operators

Rules that convert one typed value into another:

```make
.field/features.jsonl: examples.jsonl tools/features.py
	python tools/features.py examples.jsonl --out $@
```

Field form:

```text
examples -> features
```

### Test Operators

Files or rules that define correctness constraints:

```text
tests/poetry/*.gold
tests/scoring/*.case
```

Tests are not after-the-fact checks. They are inputs to certification and define fit.

### Proof Operators

Rules that produce proof artifacts:

```make
.field/poetry.ok: manuscript.md tools/poetry_classifier.py tests/poetry/*.gold
	python tools/poetry_classifier.py manuscript.md --out .field/poetry.out.md
	python tools/poetry_eval.py --actual .field/poetry.out.md --gold tests/poetry
	touch $@
```

Field form:

```text
(source, classifier, tests) -> proof
```

### Certified Output Operators

Downstream artifacts should depend on proof artifacts:

```make
build/manuscript.md: .field/poetry.ok
	cp .field/poetry.out.md $@
```

The output is valid only inside the type neighborhood defined by its tests.

## Scoring and Classification

Use the `scoring` skill when a make system must choose among candidates:

- which provider satisfies an input
- which file matches a query
- which transformation to apply
- which classifier action to take
- which generated output is acceptable
- which motion family a trace belongs to
- whether observed type-orbit drift needs repair

Prefer regression-first classification:

```text
score = f(features)
class = threshold(score)
rank = sort(score)
choice = argmax(score)
```

Start simple with `f(x) = w·x + b`, then update weights from test fit.

Example scoring pipeline:

```make
.field/features.jsonl: data.jsonl tools/features.py
	python tools/features.py data.jsonl --out $@

.field/scores.jsonl: .field/features.jsonl .field/model.json tools/score.py
	python tools/score.py --features .field/features.jsonl --model .field/model.json --out $@

.field/selected.jsonl: .field/scores.jsonl tools/select.py
	python tools/select.py --scores .field/scores.jsonl --out $@
```

Field form:

```text
(query, candidate, context) -> features
features + model -> scores
scores -> selected
```

## Motion Signatures

Represent type orbit evidence as scheduled artifacts so make can preserve and compare movement without hard-coding a universal trace format.

A motion-oriented make graph should usually include targets that:

- collect local trace evidence from operators
- summarize recent movement into a motion signature
- compare that signature against expected motion families
- emit a proof or fit artifact that downstream targets can depend on

Field form:

```text
trace evidence -> motion signature -> motion fit -> proof
```

Use motion-fit artifacts to preserve expected vs. observed transformation paths. If a route-like value moves into an HTTP failure and then toward a browser-oracle repair, keep that path as typed repair evidence rather than collapsing it into a generic failed target.

## Sequence Classification

Prioritize sequence-based classification when decisions depend on neighboring structure.

Examples:

- add trailing spaces to poetry lines
- classify continuation lines
- detect paragraph vs. verse regions
- classify action sequences
- choose transformations in a pipeline

Each decision is indexed:

```text
x_t -> score_t -> action_t
```

Use windowed context:

```text
features(line_t, line_{t+1}, rolling_window) -> score_t
```

For poetry hard breaks:

```text
action_t ∈ {leave_alone, add_two_spaces}
```

Only classify eligible lines, such as lines where `line_t` has text and `line_{t+1}` has text.

Useful sequence features:

- line length
- rolling line-length variance
- punctuation at line end
- capitalization of next line
- blank-line boundaries
- paragraph width behavior
- indentation
- local rhythm
- neighboring decisions

## Make-Based Training Loop

Express learning loops as make graphs:

```make
.field/features.jsonl: examples.jsonl tools/features.py
	python tools/features.py examples.jsonl --out $@

.field/scores.jsonl: .field/features.jsonl .field/model.json tools/score.py
	python tools/score.py --features .field/features.jsonl --model .field/model.json --out $@

.field/selected.jsonl: .field/scores.jsonl tools/select.py
	python tools/select.py --scores .field/scores.jsonl --out $@

.field/fit.json: .field/selected.jsonl tests/*.gold tools/eval.py
	python tools/eval.py --selected .field/selected.jsonl --gold tests --out $@

.field/model.next.json: .field/features.jsonl .field/fit.json tools/train.py
	python tools/train.py \
	  --features .field/features.jsonl \
	  --fit .field/fit.json \
	  --model-in .field/model.json \
	  --model-out $@
```

Field form:

```text
examples -> features -> scores -> selected -> fit -> updated_model
```

## Recommended File Layout

Prefer local field directories that make the graph inspectable without prescribing exact names. Useful regions include:

- feature, score, selection, fit, feedback, and model artifacts for learning loops
- bounded recent-history artifacts for failures, bytecode movement, repairs, and activations
- trace and motion-signature artifacts when transformation families matter
- proof or stamp artifacts that certify downstream outputs
- small operator scripts or tools that keep recipes simple
- tests or fixtures that define correctness neighborhoods

Choose names and formats that match the project’s language, conventions, and existing topology.

## Design Rules

1. Treat Make as an executable projection of the field.
2. Keep Make dumb.
3. Put operator logic in scripts.
4. Treat files as typed values and memory-bearing traces.
5. Use ring-buffer files for bounded local history instead of unbounded global logs.
6. Preserve motion signatures when tests depend on transformation families or type orbits.
7. Treat tests as dependencies.
8. Use proof artifacts to certify outputs.
9. Make models dependencies too.
10. Express training as another rule.
11. Let changed tests invalidate old proofs.
12. Prefer small operators with explicit inputs and outputs.
13. Expose ambiguity instead of hiding it.
14. Keep loss local: failing targets should preserve enough trace to guide repair.
15. Prefer local repair targets over global clean/rebuild rituals when possible.

## Output Format

When applying this skill, produce:

1. **Field Mapping**: how field operators, typed values, traces, ring buffers, motion signatures, loss, and repair vectors map into make targets/files.
2. **Goal**: target output or certified state.
3. **Operator Graph**: make targets as operator edges.
4. **Test Dependencies**: tests that define correctness.
5. **Proof Artifacts**: `.ok`, `.fit.json`, or stamp files.
6. **Scoring/Training Loop**: if candidate selection is involved.
7. **Sequence Classifier Design**: if decisions depend on neighboring items.
8. **Recommendation**: concrete Makefile targets and scripts.

## Key Mantra

```text
make = graph
scripts = operators
files = typed values
tests = constraints
stamps = proofs
models = learned operators
```

A make-based field is not just a build system. It is a concrete field runtime: a proof scheduler with file-shaped memory, local loss, and repairable topology.
