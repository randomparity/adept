# Report design size against the built diff

Issue: #542. Scope: q542-fc6243f4. No ADR: the line rides ADR 0028's free-form payload slot and
adds no parsed field, so no contract changes.

## Problem

`$spellcraft` divides design size by a fixed band, so a 60-line spec for a 10-line change passes.
Nothing compares the design with the change actually built.

## Scope

- `skills/quest/publication.md` step 8: a `light-spec` or `full-spec` run measures, at the
  delivered head, design lines against production diff lines, and writes one line first in the
  run's payload file. Such a run therefore always composes a payload; a `no-spec` run is
  unchanged. The payload already feeds `WORK:REVIEW` and the PR body (ADR 0028), so both carry
  the line with no helper, summary-field, script, or test change.
- Line shape, one line:
  `design size: <d> design lines / <p> production diff lines = <r>x (<lane>, denominator <N>, <base-sha>..<head-sha>)`.
  `<r>` is `d/p` to one decimal, or `n/a` when `p` is 0.
- Measurement is forge's overrun-checkpoint `git diff --numstat` from
  `git merge-base HEAD origin/<BASE_BRANCH>` to the delivered head: added plus deleted lines,
  binary entries 0. `<d>` sums the paths that measurement excludes (`docs/adr/`,
  `docs/workflow/specs/`, `docs/workflow/plans/`); `<p>` sums the files of the production diff
  as `$quest` step 1 defines it. Neither is defined again.
- Report-only: no threshold, finding, or park reads the line; the 2x/3x pre-build gate is
  untouched.
- Version: `.claude-plugin/plugin.json` to `7.31.0`.

Exclusions: blocking thresholds and gate changes (none); absolute ceilings (ADR 0051); `$bards-tale`
aggregation (#161); a new script (none).

### Failure model

1. **Actors and deployments**
   - An agent running `$quest` step 8, alone or under `$campaign`.
2. **Invariants and assets at stake**
   - Publication cannot fail because of the line: it is plain UTF-8 text the helper already
     validates as payload, and no evidence check reads it.
3. **Accepted failure classes**
   - A miscounted line misreports one PR's ratio; nothing gates on it, and the range named in
     the line lets a reader recompute it.
   - Production-file judgment follows step 1's sentence, so borderline files may differ between
     runs. Cost is display only.
4. **Covered elsewhere**
   - Aggregating the line across PRs: #161.

## Success

1. `publication.md` tells a `light-spec`/`full-spec` run to write the line above first in its
   payload, and keeps the `no-spec` payload rule unchanged.
2. The line names forge's measurement and step 1's production diff by link, restating neither.
3. No file under `skills/quest/scripts/` or `tests/` changes.

## Validation

- Contract: payload composition wording (Success 1, 2). Mode: task-test-not-applicable; rule 4
  forbids asserting on prose, so review reads the diff.
- Contract: helper unchanged (Success 3). Mode: task-test-not-applicable; `git diff --stat`
  against `origin/main` shows it, and the existing helper suite in `just verify` still passes.
