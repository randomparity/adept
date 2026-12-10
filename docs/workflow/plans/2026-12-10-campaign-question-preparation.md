# Prepare a recommended campaign repair while its question is open

**Goal.** Let campaign prepare reversible local work while the operator decides,
then adopt it through ordinary quest gates or dispose of proven campaign artifacts.

**Architecture.** Keep question binding and authority at the campaign
coordinator. Use an isolated local checkout for preparation and pass only
candidate input after authorization. Campaign retains the disposal decision.

**Tech stack.** Campaign skill instructions, Git worktrees and the existing
Markdown design and evaluation records.

**Global constraints.** No added tools, dependencies, platform floors, tracker
schema or public states. Preserve #580 resource admission, #581 grant semantics,
quest scope rules and commit-bound review and merge requirements.

Expected implementation size: 125–180 changed lines (M) — local lifecycle and two campaign cross-references plus the recorded replay and version bump.

## File map

| File | Scope criterion and ownership |
| --- | --- |
| `skills/campaign/SKILL.md` | S1–S3. Campaign owns question holds and the preparation branch, including handoff and disposal. Step 5 keeps every normal fix with a quest worker. |
| `docs/workflow/evals/2026-12-10-campaign-question-preparation.md` | S4. Synthetic manifest recording and replay of the changed decisions. |
| `.claude-plugin/plugin.json` | Required plugin capability version 7.47.0 under ADR 0022. |

## Task 1. Implement the preparation lifecycle and trace it

**Interfaces.** Reuse campaign's nonblocking question rules 1–4 for question
identity and answered status, step 5 for worker/resource admission and step 6 for
merge. The private note binds a question to local candidate input. The receiving
quest carries out its existing scope and build workflow and introduces no new
public or machine-read interface.

**Verification**

- Local preparation, authorization, adoption and safe disposal.
  Mode: task-test-not-applicable. The transitions are agent instructions with
  no existing executable interpreter or structured output consumer to assert
  these effects. Record the manual Q582-P/A/S/D/R manifest replay. On the base,
  the explicit preparation path is absent. On the candidate verify held effects,
  normal authorization, stale replies, safe disposal and preservation.
- Release version. Mode: focused-test. Existing `scripts/check-plugin-version-test.sh`
  rejects a change with no increase against its base and accepts an increase.
  Run `just test plugin-version` and require exit 0. Check the realized
  assignment with `BASE_SHA=$(git rev-parse origin/main) just version-check`.

**Steps**

1. Amend the nonblocking rules to link to a bounded local preparation route
   and preserve optional live-row additions for hand-off.
2. Add the local-only eligibility, private identity, candidate handoff and
   end/ownership disposal rules described in the spec. Bind the finished
   state to its writer before checkout release and verify it before adoption
   or disposal. Clarify the step 5 worker-only rule to preserve its ordinary
   fix obligation after preparation.
3. Replay the five recorded cases in the eval plan. Include an accepted repair
   with scope still pending, a stale or ambiguous decision, and a fresh
   coordinator comparing the writer's finished commit to an unchanged or
   subsequently edited checkout.
4. Bump `plugin.json` to 7.47.0. Run `just test plugin-version skill-shape`
   and `git diff --check` for exit 0. Commit with the installed hook. Review
   the assembled change, then run the managed push hook's `just ci` and verify
   both remote OS jobs and the required aggregate check for the published head.

Reverting the skill change stops new preparations. Already retained artifacts
still need individual ownership and writer-end checks before disposal.
