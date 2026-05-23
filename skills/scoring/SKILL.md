---
name: scoring
description: Design, review, or improve scoring, ranking, selection, classifier, regression, feedback-loop, motion-family, or test-driven learning systems. Use when choosing among candidates, ranking providers/actions/packages/files, replacing brittle hand-tuned thresholds, defining feature vectors/loss functions, using tests as supervision, handling sequence classification, recognizing transformation families/type orbits/motion signatures, or building regression-first selection loops.
---

# Scoring and Feedback Loops

Use this skill when a system needs to choose among many plausible matches: providers for an input, packages for a command, files for a task, validators for a value, actions for a user intent, generated patches, or sequence labels.

## Core Idea

Treat selection as a first-class operator.

A scoring operator ranks candidate operators for a required input or action. A learning loop updates that scorer from observed outcomes, with tests acting as the ground truth fit. Hand-tuned scoring is a useful bootstrap, not the destination: start with explicit rules so the system is inspectable, then convert real decisions into data so the scorer can be evaluated, calibrated, and learned.

The loop is intentionally circular:

1. Use human judgment to seed labels or rules.
2. Run the scorer on real candidates.
3. Capture accepted, rejected, corrected, failed, and succeeded outcomes.
4. Define loss from tests, user corrections, or downstream success.
5. Retrain or retune from that feedback.
6. Keep smoke tests so improvements do not break obvious cases.

Key insight: a scorer is just another operator. A training loop is a cycle operator with memory. Tests are not after-the-fact validation; they are the force field that shapes the selection space. For motion-aware systems, the scorer learns type orbits: families of transformations that values tend to follow.

## Operator Scoring and Learning

### 1. Feature Operator

Transform `(query, candidate, context)` into a feature vector.

```text
features = Φ(query, candidate, context) -> ℝ^n
```

Example features:

- lexical overlap
- type compatibility flags
- locality distance
- constraint satisfaction
- prior success counts
- side-effect compatibility
- context/documentation match
- trace triples and motion-signature family mass
- expected vs. observed type-orbit drift

### 2. Scoring Operator

Map features to a real-valued score.

```text
score = f_θ(features) -> ℝ
```

Interpretation:

- Higher score means more likely correct.
- Classification is `threshold(score)`.
- Ranking is `argmax(score)`.
- Prefer regression-first classification: train scores, then derive labels or rankings from scores.

Minimal bootstrap model:

```text
f_θ(x) = w · x + b
```

Seed weights manually:

- exact match: high weight
- type match: medium-high weight
- locality: medium weight
- substring: low weight
- prior success: medium weight

Then let the feedback loop refine.

### 3. Selection Operator

Choose among candidates.

```text
selected = argmax_c f_θ(Φ(query, c, context))
```

Optional outputs:

- top-k candidates
- score gap between first and second place
- uncertainty when score gaps are small
- explanation of the strongest features

Always expose ambiguity. A selector should help choose; it should not hide uncertainty.

### 4. Outcome Operator

Capture what actually happened after selection.

```text
outcome ∈ {accepted, rejected, corrected, failed, succeeded}
```

Derived supervision:

- `y = 1` for correct choice
- `y = 0` for incorrect choice
- continuous target for partial success
- pairwise winner/loser examples when a correction identifies a better candidate

Treat implicit signals carefully. A successful command is useful signal; silence is not always acceptance.

### 5. Loss Operator

Define loss over scores rather than only discrete labels.

Pointwise regression:

```text
L = (f_θ(x) - y)^2
```

Pairwise ranking, preferred when candidates compete:

```text
L = max(0, 1 - (f_θ(x_winner) - f_θ(x_loser)))
```

Sequence-aware scoring:

```text
L = Σ_t (f_θ(x_t) - y_t)^2
```

or pairwise within sequence windows.

### 6. Update Operator

Apply a gradient, rule-weight, or threshold update.

```text
θ ← θ - η ∇L
```

The scorer can be:

- manual rule weights
- a linear model
- logistic regression over score features
- a small MLP
- a pairwise ranker
- an embedding similarity model with lexical/type guardrails

Keep the model versioned. Never overwrite the only copy of a scoring snapshot.

### 7. Loop Operator

Close the training cycle.

```text
(query, candidates)
   → Φ
   → f_θ
   → selection
   → outcome
   → L
   → update θ
   ↺
```

This is a self-improving edge selector.

## Motion Families and Riordan Regressions

Use motion-family scoring when the important signal is not a fixed output but the path a value takes through operators.

Static type captures shape. Motion type captures orbit: what the value tends to become under local operators. Riordan-style regression builders should recognize transformation families from traces, then score whether a new run follows the expected family.

Minimal motion evidence should capture:

- where the value started or which region it occupied
- which operator or neighborhood acted on it
- where the output landed
- how the input and output type distributions changed
- whether a typed local loss appeared
- how strongly the observed trace belongs to known transformation families

Keep the representation idiomatic to the host system. It may be a structured trace, a row in a scoring dataset, an event stream, or a proof artifact; the important thing is preserving motion geometry without forcing a universal schema.

A motion-family assertion should compare expected and observed paths:

```text
expected: RouteSlug -> PayloadUrl -> JsonPayload -> ArticleEvidence
observed: RouteSlug -> PayloadUrl -> Http404 -> NeedsBrowserOracle
```

Score this as motion drift, not just failure. Preserve the drift location, operator provenance, and typed loss so the repair system can attach at the broken edge.

## Tests as Fit

Tests are not checks. They are ground truth operators.

```text
test_i: program -> {pass, fail}
```

Fit strategy:

- passing configuration: positive signal
- failing configuration: negative signal
- partial success: weighted target
- number of passing assertions: continuous reward
- regression diff quality: graded target

Example target:

```text
y = 1 if test passes
y = 0 if test fails
```

or finer:

```text
y = passing_assertions / total_assertions
```

Test-driven training loop:

```text
candidates
  → select
  → run tests
  → derive outcome y
  → compute loss
  → update scorer
```

Tests define the type neighborhood of correctness. Motion-aware tests also define expected orbit families: they validate whether values move through the right operator sequence and loss flow.

## Sequence-Based Classification

Treat sequence classification as structured scoring, not independent point labels.

Example: poetry trailing-space decisions.

```text
x_t = features(line_t, line_{t+1}, context_window)
y_t ∈ {0,1}
```

where `y_t = 1` means “add trailing spaces” and `y_t = 0` means “do not add trailing spaces”.

Use local windows, such as an 80-line rolling window, and encode relative structure:

- line length variance
- punctuation patterns
- capitalization continuity
- indentation or whitespace style
- neighboring line decisions
- stanza or block boundaries
- repeated rhythmic/visual patterns

Prefer smoothness constraints when appropriate:

```text
L += λ * Σ_t |ŷ_t - ŷ_{t-1}|
```

Optimize sequence loss, not just per-line accuracy. If decisions interact, evaluate the whole generated sequence through tests or snapshot comparisons.

## When to Learn vs Hard-Code

Prefer learning when:

- many weak signals matter more than one decisive rule
- repeated user corrections appear
- thresholds feel brittle
- ambiguity is intrinsic
- sequence context changes the right answer
- test results can provide repeatable supervision

Prefer rules when:

- exact matches are sufficient
- safety-critical constraints must never be violated
- the domain is small and stable
- the rule encodes a true invariant rather than a preference
- failure should stop the pipeline instead of merely lowering a score

Rules should define hard masks and safety rails. Learned scores should choose among candidates that survive those masks.

## Data Model

For each scoring decision, capture one row per candidate.

Recommended fields:

| Field | Purpose |
| --- | --- |
| `query` | The requested command, input, type, action, or target. |
| `candidate` | The possible match. |
| `candidate_kind` | Package, provider, function, validator, file, action, etc. |
| `context` | Nearby path, caller, import, current directory, user intent, or domain. |
| `features` | Machine-readable signals used by the scorer. |
| `motion_signature` | Trace triples and family mass when scoring motion. |
| `expected_motion_family` | Expected transformation family or type orbit. |
| `motion_drift` | Difference between expected and observed operator/type path. |
| `score` | Numeric score assigned by the current model/rules. |
| `rank` | Candidate position among alternatives. |
| `decision` | accepted, rejected, ignored, corrected, failed, succeeded. |
| `chosen_candidate` | The final selected candidate if different from this row. |
| `loss` | Computed training loss or update magnitude. |
| `reason` | Optional human-readable correction or explanation. |
| `timestamp` | When the decision happened. |
| `model_version` | Rule/model version that produced the score. |

Store raw inputs where possible. Derived features can be recomputed later, but raw observations cannot.

## Bootstrap Rule Scoring

A rule scorer should be small, monotonic, and easy to replace.

Example scoring ladder:

| Score | Meaning |
| ---: | --- |
| 500 | Exact candidate match. |
| 490 | Exact basename match. |
| 380 | Candidate starts with query plus a separator. |
| 370 | Basename starts with query plus a separator. |
| 250 | Candidate contains query. |
| 240 | Basename contains query. |
| +20 | Description/context also mentions query. |

Use thresholds as confidence bands, not truth:

- `>= 490`: very strong match; safe to suggest directly.
- `370-489`: strong but explainable; ask before destructive actions.
- `240-369`: weak; show alternatives or ask for clarification.
- `< 240`: no reliable match.

## Building the Feedback Loop

1. **Seed or sanitize data**: use representative examples, logs, fixtures, and corrections.
2. **Snapshot scored results**: save full candidate lists, scores, winners, expected winners, and model versions.
3. **Evaluate before changing rules**: track top-1 accuracy, top-k accuracy, mean reciprocal rank, false positives, false negatives, calibration, and sequence-level pass rate.
4. **Capture feedback**: record accepted, corrected, cancelled, failed, succeeded, test-passed, test-failed, and partial-success outcomes.
5. **Relearn or retune**: adjust thresholds, add/remove features, fit a linear/logistic model, train a pairwise ranker, add sequence-window features, or use embeddings with guardrails.

## Smoke Tests

Create a small suite of obvious cases that must continue to pass:

- Exact match beats prefix match.
- Basename match beats substring match.
- Strong prefix match clears the strong threshold.
- Description/context bonus cannot turn an unrelated candidate into a match.
- A known ambiguous query remains ambiguous unless extra context is present.
- A previous bad false positive stays below the automatic-action threshold.
- A sequence fixture preserves expected neighboring decisions.
- A test-derived reward improves only when tests improve.

## Output Format

When reviewing or designing a scorer, produce:

1. **Decision**: what is being selected.
2. **Candidates + Features**: candidate list and feature signals.
3. **Scores**: current ranking and score gaps.
4. **Selected**: chosen candidate, motion family, or transformation path and why.
5. **Outcome**: accepted, rejected, corrected, failed, succeeded, motion drift, or test-derived result.
6. **Update Signal**: target, loss, correction, or threshold change.
7. **Ambiguity Notes**: where uncertainty remains and whether to ask, test, or learn.

Keep recommendations grounded in observed examples or inspected code. If there is no data yet, explicitly label the design as a bootstrap plan.
