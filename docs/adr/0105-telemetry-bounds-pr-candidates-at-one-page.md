# 0105 Telemetry bounds PR candidates at one search page and reports the cap

## Status

Accepted (2026-12-07)

## Context

ADR 0104 records that telemetry takes as candidates the first 30 merged pull requests GitHub's
search returns for `N in:body`, because `pr_side_candidates` sets no `--limit`. A binding pull
request past the 30th is never seen. The issue then reports `unknown(no-closer)` or a wrong
single match, and nothing says the list was cut (issue #574). The search matches the token `N`
anywhere in a body, so a small issue number collects many candidates: `gh pr list --repo
randomparity/adept --search "1 in:body" --state merged --limit 100` returned 100 of an
`issueCount` of 178 (gh 2.106.1, 2026-12-07).

## Decision

`pr_side_candidates` passes `--limit 100` (`PR_CANDIDATE_LIMIT`). Telemetry takes as candidates
the first 100 merged pull requests that search returns for `N in:body`. When the read returns at
least 100, the issue's `pr` is `unknown(candidates-truncated)` and the binding rule is not
applied. Below 100, ADR 0104's binding rule applies unchanged to the whole list.

## Consequences

- A binding pull request between the 31st and 100th candidate now resolves.
- An issue with 100 or more candidates reports a visible data gap instead of a possibly wrong
  `pr`, including an issue whose list happened to be complete at exactly 100.
- The read is still one search request, so the 30-second `BOUND_ONE_REQUEST` still applies.
- A new `unknown(...)` reason appears in the persisted report. It sits inside ADR 0030's
  existing tri-state, so the schema version does not change.
- Because the schema version is unchanged, the first movement comparison against a sidecar
  written before this rule still runs. Its PR-side medians mix the old and new candidate rules,
  and that one comparison is accepted as noisy.

## Considered & rejected

- **Paginate every candidate.** verified: with `GH_DEBUG=api`, `--limit 101` makes gh issue a
  second search request where `--limit 100` issues one GraphQL search with `first: 100` (gh
  2.106.1). Pagination is therefore unbounded under one invocation and would move the read to
  `BOUND_MANY_REQUESTS`. judgment: the cost grows per issue with history, for little attribution
  benefit.
- **Raise the limit without detecting the cap.** judgment: this keeps the silent misattribution
  #574 reports, only at a higher threshold.
- **Keep the default 30 and detect the cap.** judgment: it turns every issue with 30 or more
  mentions into a data gap at no cost saving, since 100 is still one request.
- **Do nothing.** verified: issue #574 shows a hidden binder makes `no-closer` or a wrong match
  persist silently.
