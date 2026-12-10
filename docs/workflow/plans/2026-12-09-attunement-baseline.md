# Implement the base guardrail comparison

Goal: record the local and CI observations required by #578.
Architecture: attunement selects trusted commands and relevant CI evidence. A Bash helper owns
one isolated local run and its observed termination. The skill records the comparison for later readers.
Tech stack: Git, GitHub CLI, Bash.
Expected implementation size: 160–300 changed lines across helper, fixture and skill.

## Global constraints

Bash 3.2 on macOS and Linux. No additional runtime dependencies.

## File map

- Extend `skills/attunement/SKILL.md` step 5 with CI selection, local observation and the record.
- Add `skills/attunement/scripts/observe-baseline` for the isolated process and classification.
- Add `tests/fixtures/attunement/attunement-baseline-test.sh` for the behavior suite.
- Record the public result semantics in ADR 0106 and set `.claude-plugin/plugin.json` to 7.33.0.
  Attunement owns the observation. Caller reuse has a separate owner in #579.

## Task 1 — observe and classify the isolated run

1. focused-test: write the behavior suite. Set it executable and stage it before the first focused run, then verify the failure names the absent helper.
2. Create a private detached worktree and run setup, prerequisite checks and the guardrail there.
   Snapshot the commit and the parent checkout state in the fixture. Assert order, single run, placement outside the separate temp root and
   cleanup for green and red, setup and prerequisite failures, and an elapsed deadline.
3. Derive the budget from observed cost or fallback. Record elapsed time and child exit separately
   from timeout. Exercise all CI/local combinations and ordinary exit 124.
4. Run `just test attunement-baseline`, deliberately break the classification and observe failure,
   restore and repeat. Run shellcheck and repository formatting checks.

## Task 2 — integrate the record at guardrail discovery

1. Add instructions for authorization, CI observation and exact-SHA validation, cost update,
   failure counts and private logs. Represent unknown or unstarted fields explicitly.
2. task-test-not-applicable: instructions and ADR text have no executable consumer. Read a live
   same-SHA Verify run and apply the skill's CI selection, including absent or pending evidence in
   a dry run. Check ADR structure and version with their repository gates.
3. Run `just shape-check` and the focused suite. The managed pre-push hook and CI cover the full candidate.
