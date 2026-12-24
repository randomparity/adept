# Migration pattern regression tests

## Problem

Issue #562 and PR #553 identify two surviving mutations: dated-status recognition
and banner recognition. Existing malformed inputs are far from the date boundary.

## Scope

Add one paired dated-status fixture and one paired debt-banner fixture beside the
existing migration cases in `skills/tome-of-lore/assets/check-records-test.sh`.
Copy the suite to `.github/scripts/check-records-test.sh` without divergence.
Keep the existing fixture helpers, report assertions, Bash 3.2 floor, and cleanup.
No ownership transition is needed: the migrator remains unchanged and the mirrored
suites remain the regression owners. No caller migration or obsolete path exists.
The mandatory version companion is `.claude-plugin/plugin.json` at `7.47.4`.
Authority is issue #562 and approved campaign scope `q562-f6f879bc`; exclusions
are explicitly empty, with `narrowed from issue: none`. No ADR or plan is needed.

### Failure model

For the shipped Bash 3.2-compatible migrator and both suite layouts, malformed
date shapes must remain leftovers while canonical date shapes must not become
leftovers. An assertion matching only an unrelated warning would miss this
regression; assertions must distinguish each record's own report line.
Calendar validity and other status/banner grammar changes are outside this
test change's behavior: the production patterns continue to own their grammar.

## Success

Each new case pairs a canonical date with a malformed date inside parentheses,
checks migration succeeds, requires the malformed record's leftover, and rejects
the canonical record's leftover. Independently loosening either owning pattern
must turn its new assertion red. Production scripts are restored byte-for-byte.
The PR records #553's prior survivors and each new mutation's named assertion failure.

## Validation

- Dated-status leftover routing: `focused-test`, the new status case in both
  suites. Loosen only the dated-status owning pattern; expect the malformed
  status leftover assertion to fail. Restore and run
  `./skills/tome-of-lore/assets/check-records-test.sh`.
- Banner leftover routing: `focused-test`, the new banner case in both suites.
  Loosen only the banner owning pattern; expect the malformed banner leftover
  assertion to fail. Restore and run
  `./skills/tome-of-lore/assets/check-records-test.sh`.
- Twin integration: `just records` runs the adopted suite and compares assets.
- Version assignment: `focused-test`, check with
  `jq -e '.version == "7.47.4"' .claude-plugin/plugin.json`; a different version
  must fail this check before assigning the required value.
- Spec prose: `task-test-not-applicable`; prose has no executable consumer.
- Run `just commit-check` through installed prek; final full local `just ci`
  belongs to the managed pre-push hook on the exact pushed commit. Verify Linux,
  macOS, and Pages CI separately. Keep test fixture state under existing helpers.
