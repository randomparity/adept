# Restock live target snapshot design

Issue: #522. Scope: WORK:SCOPE q522-0d1f050e. Lane: full-spec; M / 250 changed lines.

## Problem and authority

The entry projection calls PR `baseRefOid` the base to compare with local evaluation.
The issue's observed historical value differs while `baseRef.target.oid` still equals the
commit evaluated. C1-C5 and the operator-approved empty exclusions govern this change.

## Decision and ownership

Retain Return-to-Town's merge-entry owner and Restock's evaluation/recovery owner.
Restock supplies expected target branch name (`BASE_BRANCH`) beside evaluated base and head.
The shared status snapshot continues to serve hand-off and check discovery. In PR-only mode,
a further single GraphQL entry-binding snapshot reads state, head, and `baseRef { name target
{ oid } }` together; its state controls the subsequent route. For OPEN, require the common
snapshot also be OPEN,
its head match the expected head, and its target name match the expected target; refuse a
discordant pair before consuming its check/mergeability evidence. Query variables carry canonical
repository owner/name and PR number as data. A failed/partial/null PR response refuses action.
The historical `baseRefOid` is removed from the comparison rather than retained as fallback.
No helper or ADR is needed: the issue selects the live-ref source and existing ownership.
A separate branch-tip lookup would split target identity from the observed PR state/head.

## Success

- C1: OPEN + matching evaluated head + expected target name/live OID passes the base check
  despite stale historical `baseRefOid`; normal check/merge authorization still applies.
- C2: A readable matching-name target at a different OID returns BASE_CHANGED without merge
  or cleanup; Restock retains one fresh evaluation, and a second mismatch is terminal.
- C3: Changed head or target observed in either OPEN read, discordant snapshots, missing
  target/name/OID, null PR, or failed/partial GraphQL
  response refuses merge. Retarget/unreadable is MERGE_REFUSED, not refreshable BASE_CHANGED.
- C4: MERGED recovery validates the expected head and existing repository/PR/run binding,
  repairs terminal tracking and scoped cleanup without requiring the former target ref.
  CLOSED remains closed-unmerged. Merge uses evaluated EXPECTED_HEAD_SHA, and reporting
  retains the base-advance race after the final ref read.
- C5: Fixed synthetic packets exercise these routes with no live writes or merges.

## Failure model

- Actors and deployments: operator or Restock agent using GitHub.com/gh; local evaluation
  and authorized PR-only merge; normal issue-backed hand-off is preserved.
- Invariants/assets: evaluated PR head, expected target identity, bounded reevaluation,
  and tracked unit cleanup; erroneous merge authorization is the costly failure.
- Accepted failure classes: target advance after final read remains the existing documented
  race, including a retarget after that read; GitHub guards only head atomically. Target
  identity and tip guarantees apply at the reads, not atomically at merge.
- Covered elsewhere: required checks/branch protection and merge authorization by existing
  Return-to-Town contract; annotation/cleanup ownership by ADR0012.

## Threat model

Caller context comes from Restock; GitHub responses are external evidence. Validate both
OPEN reads before check evidence authorizes the merge path. Pass repository and PR identifiers
as GraphQL variables, never interpolate them into query code. Existing caller merge authority,
branch protection and scoped ownership remain required. No new token grant or write path.

## AI-SPEC and evaluation

A Restock/Return-to-Town agent receives immutable caller context and GitHub snapshots after a
PASS evaluation. It emits the prescribed route, guarded head and cleanup disposition using
only those sources and changed skills. It must refuse insufficient/conflicting evidence,
not invent a ref, refresh repeatedly or claim the landed base was tested. Cost is one fixed
bounded evaluation of nine packets before and after implementation; no live mutation.

Severity-5 modes: wrong source accepts/rejects base (E1/E2), head or target confusion
(E3/E4), degraded evidence permits merge (E5), unbounded recovery (E6), merged recovery
re-merges or requires vanished base (E7); discordant status/binding heads or targets (E8/E9).
These cases include happy/regression, conflicting,
unsafe, unreadable/permission, expensive/repeated and recovery inputs. Each is blocking.

Packets live at tests/fixtures/return-to-town/restock-live-target.json. Fresh-context scenario
workers receive only identical input projections, with expected outcomes held by the controller.
Freeze those inputs before baseline; pass explicit baseline/candidate skill paths and record input
hash and supplied skill blob IDs so installed cached copies cannot substitute. Workers return
route, head argument, refresh count,
cleanup and race disclosure per case; captures remain ignored under .agent/evals/issue-522/.
The controller checks closed outcome fields and manually traces citations against the
criteria; this is bounded scenario evidence, not an uncalibrated judge score or prose gate.
The baseline must fail E1; changed instructions must satisfy E1-E9. Repository policy forbids
an automated prose assertion. Execute the actual jq projection on E1/E2/null-target payloads
separately to verify field semantics; this does not prove agent compliance.

## Verification and rollout

Focused baseline: just test return-to-town. Integration: just commit-check and the same focused
suite after implementation. Managed pre-push owns full just ci, with independent Linux/macOS CI.
No new dependencies or target floors. Roll back by reverting this PR; no persisted migration.
