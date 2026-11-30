# ADR 0093: Bind quest handoff to phase evidence

## Status

Proposed — issue #513, campaign-assigned 0093.

## Context

A quest can otherwise hand off a head that was never reviewed and omit mandated phases.
The existing bounded refresh path creates new heads after the author's original handshake.

## Decision

Require trusted helper-published public evidence of forge, delivery and exact authored-head
review before issue-backed handoff or merge. Every authored change needs fresh review,
including documentation note fixes. Inherit coverage only through the existing bounded
refresh chain of proven base-only merge commits; ambiguous lineage or authored regeneration
holds for fresh review. Use existing ledger, summary, notes and consumer entrypoints.

## Consequences

Consumers fail closed on missing, stale, malformed or untrusted evidence. Old summaries
cannot authorize new handoffs. Phase records remain trusted-principal attestations and do
not authenticate agent execution. PR-only restock keeps its existing separate contract.

## Considered & rejected

- [judgment] Keep the current gate: it leaves the reported skipped-phase outcome possible.
- [judgment] Exempt documentation note fixes: file type does not establish review coverage.
- [judgment] Require a new model review for every base-only refresh: correct but removes the
  established bounded recovery path when no new authored content needs review.
- [judgment] Treat any descendant as reviewed: ancestry admits authored or regenerated changes.
