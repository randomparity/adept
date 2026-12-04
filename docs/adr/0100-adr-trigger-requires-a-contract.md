# 0100 An ADR requires viable alternatives and a contract condition

## Status

Accepted (2026-12-04)

## Context

`$spellcraft` required an ADR for any decision with viable alternatives, whatever its reach
(issue #545). A downstream audit found 9 of 61 campaign PRs adding an ADR, including one for a
parser recursion bound inside one function. The rule arrived
with the imported skill text; no earlier record decided it.

## Decision

An ADR is required when a decision has viable alternatives **and** governs a public or
persisted interface, a security or failure policy, an ownership boundary across modules, or
something costly to undo. A decision meeting only the first condition is recorded in the spec
or a code comment. A decision meeting both is never skipped to keep the design short.
`$spellcraft` owns the trigger; `$quest` refers to it rather than restating it.

## Consequences

Fewer records, each governing something a later reader could reverse unknowingly. A concurrency
invariant now earns a record only as a failure policy or a cross-module boundary, not when it
is local to one function. Existing ADRs are not reclassified. The judgment of "local" is the
author's; a misjudged decision keeps its rationale in the spec but is not protected from
reversal as an ADR is, since `$gauntlet` consults only `docs/adr/`.

## Considered & rejected

- **Keep the one-condition trigger.** verified: issue #545 reports 9 ADRs in 61 PRs, one
  for a parser recursion bound.
- **Size threshold (skip the ADR below N changed lines).** judgment: size does not predict
  reversal risk; a one-line default change can be a security policy.
- **Make ADRs optional at the author's discretion.** judgment: drops the guarantee for
  decisions a later reader must not reverse unknowingly.
