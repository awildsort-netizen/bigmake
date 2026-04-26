---
name: make
description: Design make-based systems as fields of composable operators where dependencies are operator inputs, tests are constraint inputs, and targets are certified outputs. Use when reasoning about Makefiles, build graphs, test-driven dependencies, training loops, scoring systems, regression classifiers, sequence classifiers, proof artifacts, or file-based operator pipelines.
---

# Make Field

Treat a make-based system as a field of operators. A make rule is an operator boundary:

```make
target: dependency_a dependency_b tests
	recipe
```

Field form:

```text
(dependency_a, dependency_b, tests) -> target
```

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

Core principle: dependencies are operator requirements, and tests are dependencies too.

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

Use scoring when a make system must choose among candidates:

- which provider satisfies an input
- which file matches a query
- which transformation to apply
- which classifier action to take
- which generated output is acceptable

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

```text
.field/
  features.jsonl
  scores.jsonl
  selected.jsonl
  fit.json
  feedback.jsonl
  model.json
  poetry.ok
tools/
  features.py
  score.py
  select.py
  eval.py
  train.py
  apply.py
tests/
  poetry/
    simple_verse.gold.md
    prose_wrap.gold.md
```

## Design Rules

1. Keep Make dumb.
2. Put operator logic in scripts.
3. Treat files as typed values.
4. Treat tests as dependencies.
5. Use proof artifacts to certify outputs.
6. Make models dependencies too.
7. Express training as another rule.
8. Let changed tests invalidate old proofs.
9. Prefer small operators with explicit inputs and outputs.
10. Expose ambiguity instead of hiding it.

## Output Format

When applying this skill, produce:

1. **Goal**: target output or certified state.
2. **Operator Graph**: make targets as operator edges.
3. **Test Dependencies**: tests that define correctness.
4. **Proof Artifacts**: `.ok`, `.fit.json`, or stamp files.
5. **Scoring/Training Loop**: if candidate selection is involved.
6. **Sequence Classifier Design**: if decisions depend on neighboring items.
7. **Recommendation**: concrete Makefile targets and scripts.

## Key Mantra

```text
make = graph
scripts = operators
files = typed values
tests = constraints
stamps = proofs
models = learned operators
```

A make-based field is not just a build system. It is a proof scheduler with file-shaped memory.
