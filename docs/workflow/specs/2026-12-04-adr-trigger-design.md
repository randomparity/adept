# ADR trigger requires a contract condition — design

Issue: #545. Decision record: [ADR 0100](../../adr/0100-adr-trigger-requires-a-contract.md).

## Problem

`$spellcraft` step 1 requires an ADR for every decision with viable alternatives and forbids
skipping it for size. A downstream campaign audit found 9 of 61 PRs adding an ADR, including
one for a choice inside one function (a parser recursion bound).
Those records cost review and reading time while governing nothing a later reader could
unknowingly reverse.

## Scope

Change the ADR trigger paragraph in `skills/spellcraft/SKILL.md` step 1 to two conditions:

1. the decision has viable alternatives, **and**
2. it governs at least one of: a public or persisted interface; a security or failure policy;
   an ownership boundary across modules; something costly to undo.

A decision meeting only the first condition is recorded in the spec, or in a code comment
beside the code it governs. The rule that a qualifying decision is never skipped to keep it
short stays, now bound to decisions meeting both conditions. The existing kind-not-size
selection stays: neither condition measures size.

Align the one restatement in `skills/quest/SKILL.md` step 3 ("plus an ADR only when a decision
has viable alternatives") by pointing it at `$spellcraft`'s trigger instead of restating it.

Ownership: `$spellcraft` keeps sole ownership of the trigger; quest stops restating it. No
other caller restates it (checked with `rg` over `skills/` and `references/` at `b48acc7`).
No prior ADR established the old rule, so nothing is superseded.

Out of scope: ADR format and length guidance; ADR index handling (#544); reclassifying
existing ADRs.

### Failure model

- Actors and deployments: an agent running `$spellcraft` directly or under `$quest` /
  `$campaign`; a human reading the resulting records.
- Invariants and assets: a decision that a later change could silently reverse — a public or
  persisted contract, a security or failure policy, a cross-module boundary, a costly-to-undo
  step — still gets a durable record.
- Accepted failure classes: a borderline decision judged local that later proves cross-module
  (the spec keeps its rationale, but no review consults specs, so a later change can reverse
  it unflagged; accepted as the cost of fewer records); agents applying the conditions
  inconsistently (prose correctness is a reading problem, repository rule 4).
- Covered elsewhere: ADR length and section shape — the unchanged sizing paragraph; index
  rows — #544.

## Success

- The trigger paragraph states both conditions and names the four contract kinds.
- A single-function choice is directed to the spec or a code comment.
- "Never skip the ADR to keep it short" applies to decisions meeting both conditions.
- `skills/quest/SKILL.md` step 3 no longer states a weaker one-condition trigger.

## Validation

- Contract: spellcraft ADR trigger prose. `task-test-not-applicable`: the change is
  instruction prose with no executable consumer; repository rule 4 forbids asserting on prose.
  Read-back against Success is the check; `just verify` covers skill shape and links.
- Contract: quest step 3 restatement. `task-test-not-applicable`: same reason.
- Contract: plugin version `7.19.5`. `task-test-not-applicable`: the strictly-greater rule
  needs `BASE_SHA`, which only CI sets; CI's required version check covers it.
