# Quest forge lanes implementation plan

Issue #587; [scope](https://github.com/randomparity/adept/issues/587#issuecomment-7605071636).
Spec: `docs/workflow/specs/2026-12-10-quest-forge-lanes-design.md`.
Expected implementation size: 75–125 changed lines (S).
File map: quest/forge prose 19–29, publisher 5–8, fixture 49–86, version 2.
Branch `feat/quest-forge-lanes-587`; BASE_BRANCH `main`; no ADR/migration.

## One coupled Cast unit

Files: `skills/quest/SKILL.md`, `skills/forge/SKILL.md` entry routing,
`skills/quest/scripts/publish-forge-review`,
`tests/fixtures/quest/publish-forge-review-test.sh`, `.claude-plugin/plugin.json`.
Quest owns routing, forge owns results, publisher owns validation; no ownership migration or
obsolete path. Preserve strict handoff formats, resume routes and ADR 0016 retention.

### Interfaces

`validate_content()` consumes the existing positional ledger before parent validation.
`new_case not-required <reason>` supplies fixture-only rows; `run_helper <mode> <source> env`
drives the installed helper. `$STATE/comment-body`, `OUTPUT`, `STATUS` and `LEDGER` expose
publication/readback. `assert_no_post <name>` and absent `$STATE/gh-invoked` prove local refusal.
No argument, result or persistent format changes.

### Verification inventory

- Unavailable ledger diagnostic: Mode: focused-test. `case_missing_cast_ledger`, defined below,
  fails red on old generic ledger/directory advice. Green: `just test publish-forge-review`.
  Companion `case_trivial_bugfix_cast` preserves publication; remove only its result row,
  observe its assertion fail, restore and pass. Stub rows never prove actual forge execution.
- Quest instructions: Mode: task-test-not-applicable. Instructions have no executable parser
  contract; no prose grep test. Read directly and run the spec's bounded AI cases with a fresh
  evaluator, inspecting its actions against the complete case traits. The same mode covers
  forge's matching trivial receiving instruction. Retain the first evaluator's conflict
  observation and use its sole confirming pass after the approved receiving correction.

The design commit already carries reserved version `7.47.2`. Verify it directly with
`jq -e '.version == "7.47.2"' .claude-plugin/plugin.json`; `just version-check` is general policy.

### Steps

1. Add these cases before the final case invocations, and invoke both before the final totals:

   ```bash
   case_trivial_bugfix_cast() {
       local name='trivial-bugfix Cast result reaches verified publication' reason result
       reason='Cast for trivial-bugfix with explicit acceptance criteria and no plan'
       new_case not-required "$reason"
       result="Final review: not-required (reason $reason, ledger $LEDGER)"
       # Fixture-authored records exercise composition, not actual forge execution.
       run_helper not-required "$reason" env GH_MODE=success
       if [ "$STATUS" -ne 0 ] ||
           [ "$OUTPUT" != https://github.com/acme/widgets/pull/42#issuecomment-73 ] ||
           ! grep -qxF "$result" "$LEDGER" ||
           ! grep -qxF "    forge review: not required ($reason)" "$STATE/comment-body" ||
           ! grep -qxF "review-publication-verified: $OUTPUT" "$LEDGER"; then
           fail "$name" 'Cast result was not preserved through verified publication'
           return
       fi
       ok "$name"
   }
   case_missing_cast_ledger() {
       local name='unavailable ledger returns to the owning build step' mode kind source
       for mode in required not-required; do
           for kind in missing-file missing-parent file-parent; do
               new_case "$mode"
               source=$REVIEW
               [ "$mode" = required ] || source='review was not required after verified scope'
               case $kind in
               missing-file) rm "$LEDGER" ;;
               missing-parent) LEDGER="$REPO/missing/progress.md" ;;
               file-parent) LEDGER="$SUMMARY/progress.md" ;;
               esac
               run_helper "$mode" "$source" env GH_MODE=success
               if [ "$STATUS" -eq 0 ] || ! assert_no_post "$name" ||
                   [ -e "$STATE/gh-invoked" ] ||
                   ! grep -qF 'quest §5' "$REPO/error" ||
                   ! grep -qF "\$forge for a new handoff" "$REPO/error" ||
                   ! grep -qF 'park an existing handoff' "$REPO/error" ||
                   ! grep -qF 'check path/access' "$REPO/error" ||
                   ! grep -qF 'do not improvise ledger records' "$REPO/error"; then
                   fail "$name" "$mode/$kind did not fail locally with phase-aware direction"
                   return
               fi
           done
       done
       ok "$name"
   }
   ```

   Add `cd "$REPO"` at the start of `run_helper`'s existing command-substitution subshell to
   execute the installed helper from its consumer checkout. Apply repository tab indentation.
   Run the positive controlled violation before enabling the diagnostic case, restore and pass.
   Then enable the diagnostic case and run `just test publish-forge-review`; retain its red.
2. At the start of `validate_content()`, before deriving the parent directory, add:

   ```bash
   local missing_ledger
   missing_ledger='publication ledger is unavailable; check path/access; return to quest §5: '
   missing_ledger+="run \$forge for a new handoff; park an existing handoff with lost evidence; "
   missing_ledger+='do not improvise ledger records'
   [ -e "$ledger" ] || [ -L "$ledger" ] || fail "$missing_ledger"
   ```

   Existing symlink, present-file privacy and phase checks remain authoritative.
3. §4 explicitly skips only the audit and enters §5. §5 names trivial-bugfix classification,
   acceptance criteria, direct Cast without a plan/discovery, and forge for each new handoff.
   Preserve light/full/governed inputs and validated same-scope resume behavior.
   Before forge's governed-entry paragraph, add the matching receiver:

   ```text
   When the caller supplies the `trivial-bugfix` classification and acceptance criteria,
   require no plan path and skip plan discovery. Use those criteria as one Cast work unit
   and todo, constructing its verification inventory. For this invocation, skip the later
   plan/light-spec reading and per-plan-task todos; work directly from the criteria and
   inventory. An unrelated retained plan is not this caller's work.
   ```
4. Run `just test publish-forge-review plugin-version`, affected shellcheck/shfmt, exact-version
   jq and `just commit-check`; expect exit0. Consume only the one remaining fresh evaluator
   confirmation over the spec cases, using absolute paths to both corrected skills in a
   candidate plugin copy from a separate consumer checkout. Record the source-copy hashes.
   If a required trait still fails, checkpoint without another evaluation. Commit the green fix.
5. Run assembled integration `just test quest` once, retaining actual forge unit/integration
   evidence. Return the Cast result only after these pass. Never fabricate evidence to publish.

## Delivery

Fresh design review and scope audit precede build. Iterating exact-head branch review and
simplification follow; any authored simplification returns to review. Managed pre-push owns
final full `just ci`; CI covers Ubuntu/macOS Verify and Pages. No merge/cleanup authorized.
No deferrals or follow-up candidates. Fixtures clean their own temporary state.
