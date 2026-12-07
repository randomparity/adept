# 0104 Telemetry binds a pull request by closing keyword or a whole-line Refs

## Status

Accepted (2026-12-07)

> **Amended by [0105](0105-telemetry-bounds-pr-candidates-at-one-page.md)** (2026-12-07): the
candidate list is the first 100 merged pull requests, not gh's default 30, and a list that
reaches 100 reports `unknown(candidates-truncated)` instead of applying the binding rule.

## Context

ADR 0101's Consequences say `$bards-tale` telemetry attributes pull requests by closing keyword
only, so `Refs`-bound work reports no closer. PR #567 (issue #561) changed `resolve_closing_pr`
in `skills/bards-tale/scripts/collect-telemetry` to accept a `Refs` trailer as well, which makes
that half of the consequence false. Its other half still holds: an issue left open by a
`Refs`-bound merge reads as not closed until an owner closes it. Records are append-only, so
0101 cannot be corrected in place (issue #569).

The attribution rule governs the `pr` value and every PR-side metric in the persisted telemetry
report, and it had a viable alternative, so it meets ADR 0100's trigger.

## Decision

For issue N, telemetry takes as candidates the first 30 merged pull requests that GitHub's search
returns for `N in:body` (`gh pr list`'s default limit; `pr_side_candidates` sets none). A binding
pull request outside those 30 is not seen. A candidate binds N when its body carries either:

- a closing keyword before `#N` — the stem `clos`, `fix` or `resolv` in any case, not preceded
  by a letter and followed only by the letters `e`, `d` or `s` (`Closes`, `fixed`, `resolve`),
  then an optional colon, one or more spaces, and `#N` not followed by a digit; or
- a whole line reading exactly `Refs #N`, case-sensitive, with an optional trailing carriage
  return.

One binding candidate is the issue's `pr`. Zero report `unknown(no-closer)` and several report
`unknown(ambiguous)`. Both forms count as bindings in that tally, so a `Refs`-bound pull request
followed by a later closing pull request for the same issue is ambiguous.

This rule deliberately differs from quest-log's `pr_issue_binding`
(`skills/quest-log/assets/review-evidence.jq`). That definition reads GitHub's
`closingIssuesReferences` and binds through `Refs` only when that list is empty and the body's
whole-line `Refs` trailers are exactly {N}. Telemetry matches the body text and accepts a
`Refs #N` line beside other references, so the two can disagree on a body carrying several
references. They can also disagree on a closing keyword alone, because the text pattern accepts
forms GitHub does not parse as closing keywords, such as `closeds`. ADR 0101's decision 3,
which makes `pr_issue_binding` the only binding implementation for the delivery and merge
helpers, is unchanged; this record governs only the telemetry miner.

## Consequences

- A `Refs`-bound delivery now reports its pull request and PR-side metrics instead of
  `unknown(no-closer)`. The issue still reads as not closed until an owner closes it.
- A narrowed delivery followed by a later closing delivery reports `unknown(ambiguous)` and
  loses its PR-side metrics, where it previously resolved to the closing pull request.
- A body binding several issues through `Refs` lines counts for each of them in telemetry and
  for none of them under `pr_issue_binding`. Telemetry is advisory; a reader comparing it with
  a merge gate's binding can see different answers for such a body.
- Changing either rule does not change the other. Bringing them together needs a new record.

## Considered & rejected

- **Reuse `pr_issue_binding` in telemetry.** verified: issue #561's approved exclusions ruled
  it out for PR #567, and `pr_side_candidates` in `collect-telemetry` fetches only `number` and
  `body`, not `closingIssuesReferences`. judgment: it would also change how closing keywords
  are attributed, which #561 did not ask for.
- **Keep closing-keyword-only attribution.** verified: issue #561 reports `Refs`-bound
  deliveries under ADR 0101 surfacing as `unknown(no-closer)` with no PR-side metrics.
- **Prefer the closing pull request when a `Refs` one also matches.** judgment: picking one of
  several matches is a tie-break the resolver has never made; `unknown(ambiguous)` keeps a data
  gap visible instead of a guessed attribution.
