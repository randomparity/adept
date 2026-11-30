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
holds for fresh review. Use existing ledger, summary, notes and consumer entrypoints. This amends ADR0021 as amended
by ADR0053: retain the six ordered summary fields and append reviewed-head-sha, forge-evidence,
delivery-evidence, publication and scope-token, with the exact contract in quest/publication.md.

The operator approved --refresh-context PATH on existing publish-handoff to consume the
already-defined private refresh packet; narrative alone cannot authorize inheritance.

## Consequences

Consumers fail closed on missing, stale, malformed or untrusted evidence. Old summaries
cannot authorize new handoffs. Phase records remain trusted-principal attestations and do
not authenticate agent execution. PR-only restock keeps its existing separate contract.

## Considered & rejected

- Keep the current gate — verified: issue #513 and references/merge-gate.md parts1–4 show
  no phase-evidence or review-coverage check.
- Exempt documentation note fixes — judgment: file type does not establish review coverage.
- Require a new model review for every base-only refresh — judgment: this removes the
  established bounded recovery capability documented by ADR0080 when no authored content changed.
- Treat any descendant as reviewed — judgment: ancestry admits authored or regenerated changes.
