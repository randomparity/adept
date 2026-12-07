# 0102 — An uncoupled ADR index is published once per campaign drain

## Status

Accepted (2026-12-07)

## Context

Issue #544: where a repository keeps a hand-maintained ADR index that no check gates
(`not coupled`), campaign workers report `index row pending` and the orchestrator appends the
rows. ADR 0087 publishes each fixed planned group's rows on its own branch once the group
closes. A downstream campaign of 61 PRs produced five single-row index PRs, each trailing its
ADR by hours and each paying a full CI run and the repository's local tiers. The issue asks for
at most one row-append PR per campaign, or none, and offers two approaches: (a) batch the rows
into one append at drain, or (b) have `$attunement` recommend generating or gating the index.

## Decision

Take approach (a). Under `not coupled`, the orchestrator records each `index row pending` report
in the row's manifest Outcomes log entry when it reconciles the worker, treating those entries
as a cache of what merged queue PRs' added ADR files already show, and publishes nothing until
the queue drains (every row `closed`, `merged` or `blocked`). At drain it appends the pending
rows of merged rows in one commit on one separate branch and opens one pull request; with no
such row it opens nothing. The branch is named for the campaign identity and a drain number one
greater than the publication branches already in the manifest, and the name is logged in a dated
Outcomes log entry before the push. The campaign's merge authority covers issue-backed pull
requests only, so the orchestrator does not merge this one: it names the open pull request in
the final report for the operator, and its rows stay pending, with the manifest `active`, until
a later run verifies the merge and clears them. Any interrupted or ambiguous publication is
reconciled before another write; every drain and resume looks the recorded branch up (`gh pr
list --head <branch> --state all`) first, and an open publication pull request gains only rows
not already on its branch rather than a second pull request. A row that merges after the branch
is cut stays pending for the next drain. Planned `wN` groups stay approval groups only. This
amends ADR 0087's uncoupled-index clause; the rest of 0087 stands.

## Consequences

A campaign costs one index PR at most, with two exceptions: a blocked row that lands after a
resume costs one more PR at that resume's drain, and a publication PR closed unmerged is
replaced at the next drain.
The index lags every merged ADR until the operator merges the drain's pull request, longer
than under per-group publication; the manifest's pending rows are the record of that lag, and a
campaign with ADRs completes only on the resume that verifies that merge. `$attunement` keeps
recording the coupling verdict without recommending a repository change.

## Considered & rejected

- **Keep per-group publication (ADR 0087).** verified: issue #544's Evidence cites the
  per-group append (`skills/campaign/SKILL.md:781` at `b48acc7`) and reports five single-row
  index PRs in one 61-PR campaign run under it.
- **Approach (b): attunement recommends generating or gating the index.** judgment: it changes
  nothing until a downstream owner acts, so the campaign that reports it still pays one PR per
  group; attunement records facts and leaves policy to the consuming skill.
- **Publish once only when the manifest completes.** judgment: a row blocked indefinitely would
  hold every merged row out of the index indefinitely.
- **Do nothing; let the operator batch manually.** judgment: the cadence is the campaign's own
  contract, so the cost recurs on every campaign until the skill states it.
