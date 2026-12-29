# 0129 Plans record what several observations must agree on, and a split names what it removes

## Status

Accepted (2026-12-29)

Amends decisions 2 and 3 of [0124](0124-review-convergence-checkpoint.md) by one note in its Status
section.

## Context

A command compared a guest list with a second source once, then read the list twice more. Each response
agreed with its own count, but a later one could lose a guest and the command still passed (#640). The
plan named the contract and a test, not the reads or what had to be equal between them. Branch review
then found the gap one read at a time.

At that point 0124 recommends a split for 1,000 changed lines before it looks at the findings. When both
units repeat the same reads, a split moves the gap into two changes.

## Decision

1. A Verification entry for a decision that rests on more than one observation of the same state, or of
   states that have to match, also records the calls that make them, what must agree, what invalidates
   the decision, and the case that shows refusal for each later call. The two modes of
   [0054](0054-task-tests-follow-observable-contracts.md) stand.
2. The existing design review follows the calls into the source and compares them with that record. No
   review pass is added. `$forge` rejects a plan whose entry lacks the record.
3. A split offered at the convergence checkpoint names the assumption it removes and the unit that is
   freed of it.
4. Where the size or round row recommends a split but every unit would inherit the gap behind the
   blocking findings, a redesign is recommended instead. It is one bounded correction, and the blocking
   cases found so far, the fixed ones included, become cases of the new design. Item 4 of the checkpoint
   lists them, because the approval note repeats that item. This changes a default; the operator can
   still choose the split.

## Consequences

- Plans with repeated reads get longer by a few lines; other plans do not change.
- An author may drop a repeated read instead of recording it, which is often the better design.
- Whether findings share a gap is the orchestrator's judgment. Nothing checks it, but it is shown.
- A large change with a shared gap stays large for its next review.

## Considered & rejected

- **Do nothing.** verified: with the skills at `2f6decb`, a fresh agent given a 1,240-line change whose
  two units shared the gap recommended the split and wrote that the split alone does not remove it
  ([packet S1 and result](https://github.com/randomparity/adept/issues/641#issuecomment-8186308365)).
- **A third verification mode for repeated observations.** judgment: complexity. It is still a focused
  test; only what the entry says about it grows.
- **Put the pattern row above the size row for every change.** judgment: fit. A small change with a
  falling count would get a redesign where one more pass is enough.
- **An extra review pass for such decisions.** judgment: cost. The required pass can follow the calls.
