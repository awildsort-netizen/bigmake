---
name: naming
description: Review, create, or improve names for files, folders, functions, classes, variables, modules, concepts, APIs, and abstractions. Use when the user asks for naming help, renaming suggestions, code review focused on names, refactoring unclear names, avoiding overfitted names, or choosing precise terminology from surrounding context.
---

# Naming

Choose names that are precise enough to guide use, but not so overfitted that every new requirement forces another combinatorial name.

## Principles

### Let context speak

A name lives inside surrounding context: package, folder, file, type, function, call site, parameter list, return type, tests, and domain language. Do not repeat context that is already obvious.

Examples:

- In `billing/invoices/`, prefer `Formatter` only if the local scope already makes invoice formatting obvious; otherwise use `InvoiceFormatter`.
- In a `UserSession` type, prefer `expiresAt` over `userSessionExpiresAt`.

### Be precise, not decorative

Avoid names that signal quality, chronology, or intention without falsifiable behavior.

Weak specifiers:

- `Improved`
- `Enhanced`
- `Better`
- `New`
- `Old`
- `Advanced`
- `Excellent`
- `Smart`
- `Modern`

Ask: what precondition, behavior, or responsibility makes this thing different from the more general thing?

Example:

- Weak: `ImprovedAccount`
- More precise: `MinimumDepositAccount`
- Often better design: `Account` + `MinimumDepositRule`

### Split concepts before names explode

Long names often reveal that several ideas have been fused together. Before accepting a name like `AccountWithMinimumDepositAndMaximumWithdrawalAndTwoFactorAuth`, consider separate rules, strategies, policies, or validators.

Prefer composition when combinations multiply:

- `Account`
- `MinimumDepositRule`
- `MaximumWithdrawalRule`
- `LargeTransferTwoFactorRule`
- `AccountPolicySet`

### Adjust the zoom lens

If no good name appears, step back. Ask what the thing is trying to accomplish, what boundary it belongs to, and whether the current abstraction is real.

Bad naming is often a design smell, not a vocabulary problem.

## Naming Workflow

1. **Identify the thing**
   - What kind of name is needed: file, folder, function, class, variable, module, command, API, or concept?
   - What does it do or represent?

2. **Inspect context**
   - Use nearby code, imports, folder path, tests, docs, parameter names, return types, and call sites.
   - Determine which words are already implied by the surrounding context.

3. **Name the differentiator**
   - Identify the behavior, constraint, data shape, lifecycle state, or domain concept that distinguishes this thing.
   - Prefer concrete differentiators over metadata.

4. **Check responsibility size**
   - If the name needs multiple `And`/`With` clauses, split the concept or introduce composable parts.
   - If the name ends in vague buckets like `Manager`, `Helper`, `Utils`, or `Service`, inspect whether a more specific role exists.

5. **Generate candidates**
   - Provide 3-5 candidate names when possible.
   - Include tradeoffs: concise, explicit, domain-aligned, implementation-specific, or future-proof.

6. **Choose and apply consistently**
   - Prefer names that match existing project vocabulary.
   - Rename related tests, files, comments, and call sites together when implementing a rename.

## Heuristics by Kind

### Functions and methods

Use verbs or verb phrases for actions:

- `parseInvoiceDate`
- `calculateBalance`
- `requireMinimumDeposit`
- `renderPreview`

Use predicates for booleans:

- `isExpired`
- `hasPermission`
- `canWithdraw`

Avoid hiding side effects behind passive names. If it writes, sends, deletes, mutates, or persists, let the verb say so.

### Classes and structs

Use nouns for concepts and roles:

- `InvoiceParser`
- `WithdrawalPolicy`
- `SessionToken`
- `PostgresConnectionFactory`

Avoid `Manager` unless coordination is truly the main responsibility. Prefer the actual role: `Repository`, `Cache`, `Scheduler`, `Renderer`, `Gateway`, `Policy`, `Validator`, `Factory`, `Client`, `Store`.

### Files and folders

Let folders carry broad context and files carry the local concept.

- `billing/rules/minimumDeposit.ts`
- `auth/session/tokenStore.ts`
- `ui/canvas/renderBuffer.ts`

Avoid generic catch-all files like `utils`, `helpers`, or `misc` when the contents share a clearer domain.

### Variables and parameters

Prefer names from the problem domain over names from temporary implementation mechanics.

- Prefer `invoiceTotal` over `num`
- Prefer `candidateMode` over `item`
- Prefer `rawConfig` and `validatedConfig` when lifecycle state matters

## Output Format

When applying this skill, produce:

1. **Context Read**: what surrounding context implies.
2. **Naming Problem**: what is unclear, vague, redundant, or overfitted.
3. **Candidates**: 3-5 names with short tradeoffs.
4. **Recommendation**: best name and why.
5. **Follow-through**: related files/tests/docs/call sites to update, if implementing.

If code was not inspected, label the advice as conceptual.
