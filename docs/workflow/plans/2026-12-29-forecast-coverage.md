# Forecast coverage implementation plan

Goal: an explicit operator decision covers a reviewed size forecast, and every build rechecks it.
Architecture: `$spellcraft` owns the forecast, `$quest` the question and its record, `$forge` the check.
Tech stack: Markdown instructions; no script.
Spec: `docs/workflow/specs/2026-12-29-forecast-coverage-design.md`. ADR 0130.

Expected implementation size: 60–110 changed lines (M) — about 60 in forge, 25 in quest, 5 in spellcraft, one version line

## Global Constraints

- Only `skills/forge/SKILL.md`, `skills/quest/SKILL.md`, `skills/spellcraft/SKILL.md`, the design records and
  `.claude-plugin/plugin.json` change.
- `.claude-plugin/plugin.json` version is exactly `7.75.0`.
- Bands, the 4x multiple, the 2x/3x design gate and ADR 0103's unattended rule stay. No new review round.
- No gate or test asserts on prose. The repository is public: no host paths or private names.
- The rule text uses no example from the replay packets.
- Conventional commits, imperative, subject at most 72 characters.
- Branch `feat/forecast-coverage-642`; `BASE_BRANCH` `main`.

## Task 1: the forecast, the question and the check (Cast)

One task: the check is useless without the record that the question writes.

**Interfaces.** Consumes the plan's `Expected implementation size` line, the `WORK:SCOPE` provenance and
forge's `overrun-checkpoint` and `overrun-decision` ledger lines. Produces a `size forecast:` entry in
provenance and the ledger line `build-size`, which also
holds the result of the check.

**Verification**

- Contract: the forecast's unit, the question, its record and the check. Mode: task-test-not-applicable. They
  are instructions an agent follows. No shipped code reads the entry or the ledger line, so no executable
  observation can fail on them; `collect-telemetry` reads other keys of the same `WORK:SCOPE`, so check once
  that it still finds the complexity; the spec's cases A to N judge them.
- Contract: the declared version. Mode: focused-test. `BASE_SHA=$(git rev-parse origin/main) just
  version-check` fails on the committed design, saying the version is not greater than the base's, and passes
  once `7.75.0` is committed.

**Steps**

1. `skills/spellcraft/SKILL.md`, *Inscribe*, the size line: state its unit, and that it permits nothing without
   the operator's acceptance. Keep "not an implementation budget or ceiling".
2. `skills/quest/SKILL.md`: at the end of step 4, the question, its three answers and the record.
3. `skills/forge/SKILL.md`, *Overrun checkpoint*: write the three figures for each measured build; add the five
   conditions and the author rule; name the failed one at the stop; say what an acceptance does not answer. Link ADR 0130.
4. Set the version. Run `just shape-check`, `just version-check`, `just records`; commit.
5. Run the spec's fourteen cases with the frozen packets and post the results on #642. After a change to the rule
   text run all of them again. A second failure of one case parks.

**Acceptance.** The spec's Success items hold when read against the diff.
**Rollback.** Revert the commits.
