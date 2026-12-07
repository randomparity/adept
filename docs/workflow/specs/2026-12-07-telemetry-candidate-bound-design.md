# Telemetry PR-candidate bound — design

Issue #574. Decision: [ADR 0105](../../adr/0105-telemetry-bounds-pr-candidates-at-one-page.md),
amending [ADR 0104](../../adr/0104-telemetry-binds-closing-keyword-or-refs-line.md).

## Problem

`collect-telemetry`'s `pr_side_candidates` sets no `gh pr list --limit`, so it sees gh's default
30 merged PRs; a binding PR past the 30th silently yields `unknown(no-closer)` or a wrong match.

## Scope

1. `pr_side_candidates` passes `--limit "$PR_CANDIDATE_LIMIT"`, a constant set to 100. That is
   the largest page gh fetches in one search request, which keeps the read under
   `BOUND_ONE_REQUEST`.
2. Where `collect_issue` resolves `pr`, a successful read returning at least
   `PR_CANDIDATE_LIMIT` candidates sets `pr` to `unknown(candidates-truncated)` and does not call
   `resolve_closing_pr`. Fewer candidates resolve exactly as today. Every PR-side metric already
   inherits an `unknown*` `pr` value.
3. The comment above `resolve_closing_pr` cites ADR 0104 for the binding rule and ADR 0105 for
   the candidate bound, replacing the ADR 0101 citation.
4. In the test suite, the fake `gh pr list` serves the first `--limit` entries, defaulting to 30.
5. ADR 0105 is new, and ADR 0104 gains an `Amended by [0105]` banner under `## Status`.
6. With #572 merged in from main, the bound-PR sentence in `skills/bards-tale/SKILL.md` gains one clause
   naming `unknown(candidates-truncated)`.
7. `.claude-plugin/plugin.json` is set to `7.32.6`.

Binding rule and resolver name unchanged; no ownership transition.

### Failure model

1. Actors and deployments: a local operator running `$bards-tale` against one GitHub repository.
2. Invariants and assets at stake: the persisted sidecar's `pr` value and the PR-side metrics.
   A truncated candidate list never yields a resolved `pr`, `no-closer` or `ambiguous`.
3. Accepted failure classes:
   - Exactly 100 candidates reads as truncated even when complete: conservative, like the
     population's `truncated` flag, costing one data gap.
   - Issues whose number appears in at least 100 merged PR bodies lose their PR-side metrics.
     The cost is a visible data gap, not a wrong value.
4. Covered elsewhere: none (restock/resurrection/warding idiom is an approved exclusion).

## Success

- A list of more than 30 and fewer than 100 candidates whose only binding PR sits past the 30th
  resolves to that PR.
- A list of exactly 100 candidates reports `unknown(candidates-truncated)` for `pr` and for the
  PR-side metrics, and makes no `gh pr view` call.
- Lists of at most 30 candidates keep today's results.

## Validation

- focused-test: over-30 binding, which also proves the fake honours `--limit`. Case 305 in
  `tests/fixtures/bards-tale/collect-telemetry-test.sh` has 35 candidates with the binder last.
  Red on the current script, which passes no limit so the fake serves 30: `pr` is
  `unknown(no-closer)`. Green: `just test collect-telemetry`.
- focused-test: at-limit gap. Case 306 has 100 candidates, one of which binds. It expects
  `unknown(candidates-truncated)` for `pr` and `loc_actual`, and no `pr view` of the binder.
  Red: `pr` resolves. Green: `just test collect-telemetry`.
- task-test-not-applicable: the comment citation, the ADR text and the SKILL.md clause are prose
  with no executable consumer (CLAUDE.md rule 4). `just records` checks the ADR's structure.
