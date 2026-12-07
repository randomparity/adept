# Report design size against the built diff

Issue: #542. Scope: q542-fc6243f4. No ADR: the line rides ADR 0028's free-form payload slot and
adds no parsed field.

## Problem

`$spellcraft` divides design size by a fixed band, so a 60-line spec for a 10-line change passes.
Nothing compares the design with the change actually built.

## Scope

- `skills/quest/publication.md` step 8: a `light-spec` or `full-spec` run writes one line first
  in its payload file, so it always composes a payload; `no-spec` is unchanged. The payload
  feeds `WORK:REVIEW` and the PR body (ADR 0028), so `## Review exit payloads` now also appears
  on spec runs with no `$trial-loop` list. No helper, summary-field, script, or test change.
- Line: `design size: <d> design lines / <p> production diff lines = <r>x (<lane>, denominator <N>, <base-sha>..<head-sha>)`.
  `<r>` is `d/p` to one decimal, or `n/a` when `p` is 0. `<N>` is `WORK:SCOPE`'s
  `design denominator:`.
- Measurement is forge's overrun-checkpoint `git diff --numstat` from
  `git merge-base HEAD origin/<BASE_BRANCH>` to the delivered head: added plus deleted lines,
  binary entries 0. `<d>` sums the paths it excludes (`docs/adr/`, `docs/workflow/specs/`,
  `docs/workflow/plans/`), so ADR index rows and edits to existing records count and `<d>` can
  differ from `$spellcraft`'s `wc -l` design size. `<p>` sums the production diff's files as
  `$quest` step 1 defines it; that step's all-files fallback governs only the file limit, so
  `<p>` is 0 when no production file changed.
- Report-only: nothing reads the line; the 2x/3x pre-build gate is untouched.
- `skills/quest-log/SKILL.md` "`WORK:REVIEW` payload shape" says the section appears when the
  run carries exit payloads; extend it by one clause if the surface admits it, else a follow-up.
- Version: `.claude-plugin/plugin.json` to `7.31.0`.

Excluded: thresholds or gate changes; absolute ceilings (ADR 0051); aggregation (#161); scripts.

### Failure model

1. **Actors and deployments**
   - An agent running `$quest` step 8, alone or under `$campaign`.
2. **Invariants and assets at stake**
   - The line passes the helper's payload validation and public-safety scan; no evidence check
     reads it.
3. **Accepted failure classes**
   - A spec run with no list now makes the PR-body payload write; its failure parks with
     retained evidence, as any payload run's does.
   - A miscounted line or a borderline production-file judgment misreports one PR's ratio;
     nothing gates on it, and the named range lets a reader recompute it.
4. **Covered elsewhere**
   - Aggregating the line across PRs: #161.

## Success

1. `publication.md` has spec runs write the line above first in the payload; `no-spec` unchanged.
2. The line names forge's measurement and step 1's production diff by link, restating neither.
3. No file under `skills/quest/scripts/` or `tests/` changes.

## Validation

- Contract: payload wording (Success 1, 2). Mode: task-test-not-applicable; rule 4 forbids
  asserting on prose, so review reads the diff.
- Contract: helper unchanged (Success 3). Mode: task-test-not-applicable; `git diff --stat`
  shows it, and the helper suite in `just verify` still passes.
