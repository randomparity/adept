# Quest forge lanes implementation plan

Issue #587; [scope](https://github.com/randomparity/adept/issues/587#issuecomment-7604460611).
Spec: `docs/workflow/specs/2026-12-10-quest-forge-lanes-design.md`.
Expected implementation size: 65–115 changed lines (S).
File map: quest prose 15–25, publisher 5–10, fixture 43–78, version 2.
Branch `feat/quest-forge-lanes-587`; BASE_BRANCH `main`; no ADR or migration.

## One Cast unit: restore the build-to-publication entry

The changes are one coupled handoff contract; execute directly in forge Cast mode.
Files: `skills/quest/SKILL.md`, `skills/quest/scripts/publish-forge-review`,
`tests/fixtures/quest/publish-forge-review-test.sh`, `.claude-plugin/plugin.json`.
Current and intended owners remain quest for routing, forge for results, publisher for
validation; direct callers remain quest publication and its fixture. No migration or obsolete
path is introduced; the strict handoff and ADR 0016 retained-result contracts are preserved.

### Interfaces

`validate_content()` consumes the existing positional ledger path before its parent privacy
check. `new_case not-required <reason>` supplies fixture-only Cast rows;
`run_helper not-required <reason>` drives the installed publisher. `assert_no_post <name>`
asserts no GitHub write; `$STATE/gh-invoked` additionally reveals premature reads.
The existing publisher argument/result shape and real forge result contract remain unchanged.

### Verification inventory

- Missing ledger diagnostic: Mode: focused-test. Add `case_missing_cast_ledger` covering
  an absent file and absent parent, assert nonzero status, quest §5 / `$forge` next action,
  no improvised records, and no GitHub invocation. Red: current helper reports only invalid
  ledger/directory. Green: `just test publish-forge-review`.
- Trivial-bugfix Cast composition: Mode: focused-test. Add a named fixture using the
  existing not-required result shape and checking verified review text and preserved ledger
  result. Run with the diagnostic cases; the latter supply the meaningful pre-repair failure.
  This fixture uses stub rows and does not prove authorship or actual forge execution.
- Quest lane instructions: Mode: task-test-not-applicable. Human instructions are not an
  executable parser contract; read them and run a bounded fresh evaluator rather than
  asserting document wording. Cases: trivial and governed skip only audit then forge without
  plan; light passes spec only; full passes plan; validated resume does not rerun forge.
- Version: Mode: focused-test. `just version-check` validates reserved `7.47.2`; controlled
  invalid-version mutation is already covered by `just test plugin-version`.

### Steps

1. Write the two named fixture cases, preserving the existing `new_case` stubs and fake gh
   boundary. Comment that their records are fixture-only. Run `just test publish-forge-review`
   and retain its actual red missing-ledger observation; do not alter implementation first.
2. Add this code at the start of `validate_content()` before deriving the parent directory:

   ```bash
   [ -e "$ledger" ] || [ -L "$ledger" ] ||
       fail 'publication ledger is absent; return to quest §5 and run $forge; do not improvise ledger records'
   ```

   Dangling symlinks continue to fail existing private-file validation. Present invalid or
   non-private files retain existing failures. Empty files still fail phase evidence.
3. Change §4's first paragraph to state that no-spec skips only this scope audit and enters
   §5, which runs forge. In §5 explicitly name trivial-bugfix classification and acceptance
   criteria with no plan; state that all new publication handoffs require forge in each lane.
   Preserve existing same-scope handoff resume handling. Set plugin version to `7.47.2`.
4. Run `just test publish-forge-review plugin-version`, relevant `shellcheck` and `shfmt -d`,
   and `just commit-check`; expect all pass. Read prose against the five evaluator cases;
   dispatch one fresh evaluator, allowing one confirmation only after evidence-backed repair.
5. Commit the logical fix after green checks. Run assembled integration with `just test quest`
   once, retaining the result in forge's private ledger. Return the actual Cast result only
   after its verified unit/integration evidence, without fabricating review records.

## Delivery and cleanup

Fresh design review and scope audit precede build. Iterating branch review covers the final
authored head, simplification follows, and any authored simplification returns to review.
Managed pre-push owns final full `just ci`; CI supplies Ubuntu/macOS Verify and Pages build.
No merge or worktree cleanup is authorized; retain the branch for campaign handoff.
No deferrals or follow-up candidates at plan creation. Tests clean their own scratch fixtures.
