# Uncoupled ADR index: one publication per drain — design

Issue #544. Decision: [ADR 0102](../../adr/0102-uncoupled-index-publishes-once-per-drain.md),
amending [ADR 0087](../../adr/0087-completion-driven-campaign-refill.md).

## Problem

Under `not coupled`, `$campaign` step 6 appends each fixed planned group's pending index rows on
a separate branch when the group closes. A campaign whose ADRs fall in different groups pays one
row-append PR per group, each with full CI and local verification, and the index is
inconsistent between them. Issue #544 asks for at most one such PR per campaign, or none.

## Scope

Approach (a): batch every pending row into one append at campaign drain.

Changes, all prose in skill instructions:

1. `skills/campaign/SKILL.md` step 6, `not coupled` bullet: replace per-group publication with
   one publication per drain, carrying forward the existing manifest bookkeeping,
   interrupted-publication reconciliation, finalization accounting and refill independence;
   state that this is approach (a) and that campaign does not recommend changing the index.
2. Step 4 `Wave` column: `wN` names approval groups, no longer publication groups.
3. Step 5 refill: drop "uncoupled index publication" from the list of waits refill precedes;
   publication happens only at drain, when no row is eligible.
4. Step 8: a drained queue under `not coupled` runs step 6's drain publication before the turn
   ends, and `Status: complete` additionally requires no pending index row.
5. `skills/attunement/SKILL.md`: the coupling-verdict pointer names `$campaign` step 6 (it says
   step 7, which is re-enqueue); the dispatched-agent rule says the orchestrator appends rows at
   campaign drain rather than after the wave's last merge.
6. `skills/spellcraft/SKILL.md` index paragraph: "post-wave append" becomes "drain-time append".
7. ADR 0087: an `Amended by [0102]` banner in `## Status`; body untouched.
8. `.claude-plugin/plugin.json` version `7.29.0` (campaign assignment).

No ownership transition: campaign step 6 remains the sole owner of the uncoupled cadence.
Unchanged: the `coupled` and `no index` paths, worker `index row pending` reporting, and the ADR
trigger (#545).

## Failure model

1. Actors and deployments — a `$campaign` orchestrator session (interactive or unattended)
   on a repository with a hand-maintained, ungated ADR index; its dispatched quest workers.
2. Invariants and assets at stake — every merged ADR's row eventually reaches the index; no
   duplicate publication PR; pending rows survive a resume through the manifest's Outcomes log
   plus merged ADR files absent from the index on `BASE_BRANCH`.
3. Accepted failure classes —
   - the index lags merged ADRs until drain (bounded: the drained campaign publishes; ADR
     0102 Consequences);
   - a second publication PR when a blocked row lands after a resume, or when a publication PR
     closes unmerged (bounded: one per drain);
   - the publication PR waits for the operator to merge it, because campaign merge authority
     covers issue-backed PRs only (named in the final report; the manifest stays `active` and a
     resume verifies the merge and clears the rows).
4. Covered elsewhere — index merge conflicts between parallel ADR PRs: workers never edit the
   index (unchanged attunement step 7 rule); the coupled path: step 6 `coupled` bullet.

## Success

1. A campaign whose rows all reach a terminal state in one run opens at most one index-append
   PR, and none when no row reports `index row pending`.
2. Campaign step 6 names approach (a).
3. Pending rows stay in the manifest until the publication PR merges; the publication branch
   is named for the campaign and drain and recorded before its push; an interrupted or
   ambiguous publication is reconciled before another write, a resume finding the recorded
   branch first; the orchestrator names the open PR for the operator to merge; a late-landing
   row is pending for the next drain; step 5 refill never waits on publication.
4. Attunement and spellcraft descriptions of the uncoupled path agree with step 6.

## Validation

Every contract here is instruction prose with no executable consumer, and rule 4 forbids gates
that assert on prose, so each changed contract is `Mode: task-test-not-applicable`: no
task-specific executable or structural observation can fail meaningfully. Structural gates
still run: `just records` (ADR 0102 shape and the 0087 banner edit), `just plugin-check`,
`just version-check`, `just verify`.
