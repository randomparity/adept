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

Take approach (a). Under `not coupled`, the orchestrator records each merged row's pending
index row in the existing manifest notes and publishes nothing until the queue drains (every
row `closed`, `merged` or `blocked`). At drain it appends every pending row in one commit on one
separate branch and pull request; with no pending row it opens none. Planned `wN` groups stay
approval groups only. An interrupted or ambiguous publication is reconciled before any other
write, and an open publication pull request is updated rather than duplicated. Pending rows
clear only once that pull request has merged. A row that merges after the drain's publication
branch is cut stays pending for the next drain. While a row is pending the manifest stays
`active`. This amends ADR 0087's uncoupled-index clause; the rest of 0087 stands.

## Consequences

A campaign with no late-landing row costs one index PR at most. A blocked row that later lands
after a resume costs one more PR at that resume's drain, which is the only source of a second.
The index lags every merged ADR until drain, longer than under per-group publication; the
manifest's pending rows are the record of that lag. `$attunement` keeps recording the coupling
verdict without recommending a repository change.

## Considered & rejected

- **Keep per-group publication (ADR 0087).** verified: issue #544 reports five single-row
  index PRs in one 61-PR campaign under it.
- **Approach (b): attunement recommends generating or gating the index.** judgment: it changes
  nothing until a downstream owner acts, so the campaign that reports it still pays one PR per
  group; attunement records facts and leaves policy to the consuming skill.
- **Publish once only when the manifest completes.** judgment: a row blocked indefinitely would
  hold every merged row out of the index indefinitely.
- **Do nothing; let the operator batch manually.** judgment: the cadence is the campaign's own
  contract, so the cost recurs on every campaign until the skill states it.
