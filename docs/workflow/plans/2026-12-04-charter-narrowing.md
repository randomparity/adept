# Charter narrowing and the Refs binding — implementation plan

Goal: implement [the design](../specs/2026-12-04-charter-narrowing-design.md) for issue #540.

Architecture: one jq predicate, `pr_issue_binding`, decides whether a pull request binds an issue
by `Closes` or `Refs`; four helpers call it. Skill prose records narrowing in the charter's
`exclusions`, chooses the trailer in `$deliver`, and defines the post-merge `Refs` state once in
`$quest-log`, which the other readers cite.

Tech stack: Bash 3.2, jq 1.7, Markdown skills.

Expected implementation size: 180–240 changed lines (M) — four helper edits of 3–8 lines, four
suite additions of 8–25 lines, one 12-line jq definition, about 70 lines of skill prose, and the
version bump.

## Global Constraints

- Bash 3.2 floor; tab indentation; `set -euo pipefail`; `rg --no-config` in gates.
- No test asserts on prose (anatomy rule 4).
- `.claude-plugin/plugin.json` version is exactly `7.26.0` (the campaign orchestrator reassigned
  the original `7.21.0` reservation after the base moved).
- Sibling campaign rows #543 (quest's tracking-metadata/denominator paragraph after the exclusion
  approval rules) and #545 (quest step 3, the `$spellcraft` invocation paragraph) edit
  `skills/quest/SKILL.md`; do not reflow those paragraphs.
- Guardrails: `just test <pattern>` while iterating; `just verify` via the pre-push hook.

## File map

| File | Owns after the change | Criterion |
|---|---|---|
| `skills/quest-log/assets/review-evidence.jq` | `pr_issue_binding` predicate | 5 |
| `skills/deliver/scripts/deliver-write` | `pr-edit` binding via predicate | 5 |
| `skills/quest/scripts/publish-forge-review` | destination binding via predicate | 5 |
| `skills/return-to-town/scripts/publish-handoff` | destination binding via predicate | 5 |
| `skills/return-to-town/scripts/refresh-merge` | merge binding via predicate | 5 |
| four suites under `tests/fixtures/` | `Refs` accept/refuse cases | 5 |
| `skills/quest/SKILL.md` | narrowing entries in `exclusions` | 1, 2 |
| `skills/campaign/SKILL.md` | table display, merge-gate binding, post-merge | 2, 5, 6 |
| `skills/deliver/SKILL.md` | trailer choice and PR-body listing | 3, 4 |
| `skills/quest-log/SKILL.md` | linking convention and post-merge `Refs` rule | 5, 6 |
| `skills/return-to-town/SKILL.md`, `skills/resurrection/SKILL.md`, `skills/seek-quest/SKILL.md` | read `Refs` binding | 6 |

No compatibility path is retained: every helper moves to the predicate in this change.

## Task 1 — predicate and `deliver-write`

Files: modify `skills/quest-log/assets/review-evidence.jq`, `skills/deliver/scripts/deliver-write`,
`tests/fixtures/deliver/deliver-write-test.sh`.

Interfaces: produces jq `pr_issue_binding($issue; $repo)` → `"closes" | "refs" | "none"`, input
a `gh pr view` object with `closingIssuesReferences` and `body`. Tasks 2–4 consume it with
`jq -L "$ROOT/skills/quest-log/assets" 'include "review-evidence"; ...'`.

Verification:
- `pr-edit` binding — Mode: focused-test. Cases in `deliver-write-test.sh`: `refs` accepted,
  other/multiple/absent/embedded/leading-zero trailer and a closing reference to another issue
  refused. Red: the `Refs #101` case exits 1 before the script
  change. Green: `just test deliver-write`.

Steps:
1. In the suite's fake `pr:view`, replace the `jq -n` line with:
   ```sh
   jq -n --argjson issue "${CLOSING_ISSUE:-101}" --arg name "${CLOSING_REPO_NAME:-widgets}" --arg body "${PR_BODY:-}" --arg none "${CLOSING_NONE:-0}" '{number:42,headRefName:"feat/claim-101",isCrossRepository:false,body:$body,closingIssuesReferences:(if $none=="1" then [] else [{number:$issue,repository:{name:$name,owner:{login:"acme"}}}] end)}' ;;
   ```
   After the `CLOSING_REPO_NAME=other` case add:
   ```sh
   CLOSING_NONE=1 PR_BODY=$'Summary\n\nRefs #101' run_case 0 edit pr-edit 42 "$SCRATCH/body"
   CLOSING_NONE=1 PR_BODY=$'Refs #101\r' run_case 0 edit pr-edit 42 "$SCRATCH/body"
   CLOSING_NONE=1 PR_BODY='Refs #102' run_case 1 '' pr-edit 42 "$SCRATCH/body"
   CLOSING_NONE=1 PR_BODY=$'Refs #101\nRefs #102' run_case 1 '' pr-edit 42 "$SCRATCH/body"
   CLOSING_NONE=1 PR_BODY='See Refs #101 above' run_case 1 '' pr-edit 42 "$SCRATCH/body"
   CLOSING_NONE=1 PR_BODY='Refs #0101' run_case 1 '' pr-edit 42 "$SCRATCH/body"
   CLOSING_NONE=1 run_case 1 '' pr-edit 42 "$SCRATCH/body"
   CLOSING_ISSUE=999 PR_BODY='Refs #101' run_case 1 '' pr-edit 42 "$SCRATCH/body"
   ```
2. Run `just test deliver-write`; expect failure at the first `Refs` case.
3. Append to `review-evidence.jq`:
   ```jq
   def issue_in_repo($repo):
     (((.repository.owner.login // "") + "/" + (.repository.name // "")) | ascii_downcase)
       == ($repo | ascii_downcase);
   def refs_trailers:
     [(.body // "") | split("\n")[] | rtrimstr("\r")
      | select(test("^Refs #[1-9][0-9]*$")) | ltrimstr("Refs #") | tonumber] | unique;
   def pr_issue_binding($issue; $repo):
     if (.closingIssuesReferences | length) > 0 then
       if any(.closingIssuesReferences[]; .number == $issue and issue_in_repo($repo))
       then "closes" else "none" end
     elif refs_trailers == [$issue] then "refs"
     else "none" end;
   ```
4. In `deliver-write` `pr-edit`, request `body` in `--json` and replace the `jq -e` binding with
   `.number==$pr and .headRefName==$branch and .isCrossRepository==false and
   (pr_issue_binding($issue; $repo) != "none")`, run as
   `jq -e -L "$ROOT/skills/quest-log/assets" ... 'include "review-evidence"; ...'`. Before the
   read, fail `review evidence module unreadable` unless `$ROOT/skills/quest-log/assets/review-evidence.jq`
   is a readable regular file. Capture jq's status: 0 proceeds, 1 fails
   `PR does not match checkout and issue`, anything else fails `cannot evaluate PR binding`.
5. Run `just test deliver-write`; expect `ok`. Commit.

## Task 2 — `publish-forge-review`

Files: `skills/quest/scripts/publish-forge-review`, `tests/fixtures/quest/publish-forge-review-test.sh`.

Interfaces: consumes `pr_issue_binding` from Task 1.

Verification:
- destination binding — Mode: focused-test. In the case holding the
  `CLOSING_ISSUE=999 CLOSING_REPO_NAME=other` loop, add a `Refs`-accepted run (post count 1) and
  `Refs #102` / no-trailer refusals (post count 0, no claim gate). Red: the accepted run fails
  before the change. Green: `just test publish-forge-review`.

Steps:
1. Fake `pr view`: add `--arg body "${PR_BODY:-}" --arg none "${CLOSING_NONE:-0}"`, `body:$body`,
   and the same `if $none=="1" then [] else [...] end` closing list as Task 1.
2. Extend the loop to `for setting in CLOSING_ISSUE=999 CLOSING_REPO_NAME=other 'PR_BODY=Refs #102' CLOSING_NONE=1; do`
   with `run_helper required "$REVIEW" env CLOSING_NONE=1 "$setting"` for the two new entries
   (keep `env "$setting"` for the first two), then after the loop:
   ```sh
   new_case
   run_helper required "$REVIEW" env CLOSING_NONE=1 'PR_BODY=Refs #101'
   [ "$STATUS" -eq 0 ] && [ "$(post_count)" -eq 1 ] || { fail "$name" 'Refs-bound PR refused'; return 0; }
   ```
3. Run the suite; expect the new assertion to fail.
4. In the script, request `body` and replace the binding filter with
   `.number==$pr and (pr_issue_binding($issue; $repo) != "none")` under
   `-L "$ROOT/skills/quest-log/assets"` and `include "review-evidence";`; message
   `claim issue does not match PR closing reference or Refs trailer`.
5. Run `just test publish-forge-review`; expect `ok`. Commit.

## Task 3 — `publish-handoff`

Files: `skills/return-to-town/scripts/publish-handoff`, `tests/fixtures/return-to-town/publish-handoff-test.sh`.

Interfaces: consumes `pr_issue_binding`; replaces global `claim_issue_bound` with `pr_binding`.

Verification:
- destination binding — Mode: focused-test. New cases `case_pr_refs_trailer_binds` (posts),
  `case_pr_refs_other_issue_refused` (exit 1, no post). Red: the binding case exits 1 before
  the change. Green: `just test publish-handoff`.

Steps:
1. Fake `pr view`: add `--arg body "${FAKE_BODY:-}"` and `body: $body`; `run_helper` passes
   `FAKE_BODY="${FAKE_BODY:-}"`. Add the two cases modelled on `case_pr_no_closing_issue`
   (`FAKE_CLOSES='[]' FAKE_BODY="Refs #$ISSUE"` expecting status 0 and a `post` event;
   `FAKE_BODY='Refs #999'` expecting 1 and no post) and register them where the other cases run.
2. Run the suite; expect the binding case to fail.
3. In `resolve_head`, request `body` and replace `claim_issue_bound=...` with
   `pr_binding=$(jq -r -L "$ROOT/skills/quest-log/assets" --argjson issue "$issue" --arg repo "$repo" 'include "review-evidence"; pr_issue_binding($issue; $repo)' "$pr_out") || fault 'the claim destination could not be parsed'`.
4. In `resolve_destination`, wrap the closing-reference loop: when `pr_closing_refs` is empty,
   require `pr_binding = refs` or fail with "pull request $repo#$pr declares no closing issue and
   no whole-line 'Refs #$issue' trailer naming only this issue, so the hand-off destination cannot
   be corroborated; add a 'Closes #$issue' or 'Refs #$issue' trailer to the pull request body and
   re-run"; otherwise keep the existing loop and mismatch failure.
5. Replace the final gate with `case $pr_binding in closes | refs) ;; *) fail 'claim issue does not match PR repository and closing reference or Refs trailer' ;; esac`.
6. Run `just test publish-handoff`; expect `ok`. Commit.

## Task 4 — `refresh-merge`

Files: `skills/return-to-town/scripts/refresh-merge`, `tests/fixtures/return-to-town/refresh-merge-test.sh`.

Interfaces: consumes `pr_issue_binding`.

Verification:
- merge binding — Mode: focused-test. A terminal-readback case (phase `merge-pending`, merged)
  with `TEST_BINDING=refs` exits 0; `refs-other` and `refs-multi` exit 1 with no writes. Red:
  `refs` exits 1 before the change. Green: `just test refresh-merge`.

Steps:
1. Fake `pr:view`: build `closingIssuesReferences` as `[]` and `body` as `Refs #101`,
   `Refs #102`, or `Refs #101\nRefs #102` when `TEST_BINDING` is `refs`, `refs-other`, `refs-multi`;
   otherwise the current list and `body:""`.
2. Add after the terminal-history loop:
   ```sh
   for binding in refs refs-other refs-multi; do
   	new_case
   	mutate_context '.state.phase="merge-pending"'
   	touch "$TEST_STATE/merged"
   	export TEST_MODE=good TEST_BINDING=$binding
   	expected=1
   	[ "$binding" != refs ] || expected=0
   	run_case "$expected"
   	no_writes
   	unset TEST_BINDING
   done
   ```
3. Run the suite; expect the `refs` case to fail.
4. In `pr_read`, request `body`, and replace the closing-reference clause with
   `(pr_issue_binding($issue; $repo) as $b | $b == "refs" or ($b == "closes" and (.closingIssuesReferences|length)==1))`
   under `-L "$ROOT/skills/quest-log/assets"` and `include "review-evidence";`.
5. Run `just test refresh-merge`; expect `ok`. Commit.

## Task 5 — skill prose

Files: the seven `SKILL.md` files in the file map.

Verification:
- charter, approval display, trailer choice, linking convention and readers —
  Mode: task-test-not-applicable. Model instructions with no executable consumer; a test could
  only match their wording, which anatomy rule 4 forbids.

Steps:
1. `skills/quest/SKILL.md` `exclusions` bullet: append "including every `narrowed from issue`
   entry below". After the eight-field list add a paragraph **Disclose what the charter narrows**
   with the derivation, entry form (`narrowed from issue: <issue section>: <item> — owner: …`),
   explicit `none`, owner meaning, and ADR 0101 decision 1's verbatim-adoption and delta rule;
   the entries join the exclusion/owner set approved and reused below.
2. `skills/campaign/SKILL.md`: second plan table lists each row's `narrowed from issue` entries
   among its non-goals, derived under quest's rule, with owner-`none` entries marked as leaving the
   issue open after merge; workers receive the manifest's recorded entry text. Step 6 first bullet: "must bind its assigned issue" under quest-log's
   predicate; a `Refs` binding is expected, needs no closure grant, and is not a missing reference.
   Auto-close paragraph: a `Refs`-bound PR applies quest-log's post-merge `Refs` rule instead,
   records the row `merged` with a `Refs` note (not a re-dispatch candidate), and holds the
   issue's dependents for the operator.
3. `skills/deliver/SKILL.md` trailer sentence: replace with ADR 0101 decision 2 — `$quest`
   deliveries only; caller-fixed trailers (`$counterspell`) kept; entries in code spans; no
   closing keyword in a `Refs` body; re-read after the write requiring `refs`; missing record
   gives `Refs` with the reason stated; unreadable charter stops naming the read and its retry.
4. `skills/quest-log/SKILL.md` *Cross-issue linking*: rewrite the PR → issue bullet to define both
   trailers, the predicate and its file, and the post-merge `Refs` rule with its owners (ADR 0101
   decision 4) and its consequences for dependents and for re-running `$quest N`.
5. `skills/return-to-town/SKILL.md`: hand-off default tells a human merger that a `Refs`-bound
   PR leaves its issue open and names the rule; operator-merge path and post-merge reconciliation apply the `Refs` rule instead of
   `MERGED_ISSUE_OPEN` for a `Refs`-bound PR.
6. `skills/resurrection/SKILL.md`: add a bullet for a merged `Refs`-bound PR → plan the `Refs`
   rule; never close.
7. `skills/seek-quest/SKILL.md`: also drop a candidate when an open PR body has a whole line
   `Refs #N`.
8. Run `just shape-check` and `just plugin-check`; expect both green. Commit.

## Task 6 — version

Set `.claude-plugin/plugin.json` `version` to `7.26.0`; run `just version-check`; commit.
