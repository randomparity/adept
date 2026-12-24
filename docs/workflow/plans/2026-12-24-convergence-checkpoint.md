# Review convergence checkpoint implementation plan

Goal: a review that stops converging offers a developed choice instead of approve or park.
Architecture: `$trial-loop` defines the checkpoint and the pass record; quest carries records and
defines the resume for each answer; campaign relays; quest-log says what a park note holds. Tech
stack: Markdown instructions; no script.
Spec: `docs/workflow/specs/2026-12-24-convergence-checkpoint-design.md`. ADR 0124.

Expected implementation size: 170–250 changed lines (M) — counted per step below: about 120 in trial-loop, 60 in quest, 15 in campaign, 8 in quest-log, one version line

## Global Constraints

- Only the four `SKILL.md` files of trial-loop, quest, campaign and quest-log, the design records and
  `.claude-plugin/plugin.json` change. Keep quest edits small; open PR #601 also edits it.
- `.claude-plugin/plugin.json` version is exactly `7.59.0`.
- The default budget stays 2 and the ceiling 3. No new `exit:` value, run-record key or script.
- No gate or test asserts on prose. The repository is public: no host paths or private names.
- Conventional commits, imperative, subject at most 72 characters.
- Branch `feat/convergence-checkpoint-602`; `BASE_BRANCH` `main`.

## Task 1: the checkpoint and its callers (Cast)

One task: a checkpoint without its resume paths, or the reverse, is not acceptable alone.

**Interfaces.** Consumes the residual blocking figure, `prior_rounds`, forge's `git diff --numstat`
measurement (**Overrun checkpoint**), `$bounty` decompose and quest's `SCOPE CHECKPOINT`. Produces the
`prior_passes` input, the `review pass` record line and the anchor `#convergence-checkpoint`.

**Verification**

- Contract: the checkpoint, its triggers, options and resume paths. Mode: task-test-not-applicable.
  They are instructions an agent follows and no shipped code reads the record line, so no executable
  observation can fail on them; cases E1–E11 judge them.
- Contract: the declared version. Mode: focused-test.
  `BASE_SHA=$(git rev-parse origin/main) just version-check` fails on the committed design, saying the
  version is not greater than the base's, and passes once `7.59.0` is committed.

**Steps**

1. `skills/trial-loop/SKILL.md`:
   - Inputs: past 3 the budget rises one pass at a time, by a checkpoint answer; add `prior_passes`;
     `prior_rounds` also feeds the checkpoint's default.
   - The Loop, step 7: before any edit, write the pass record and check the triggers.
   - Add `### Convergence checkpoint` under *Stop conditions* with the spec's record, triggers,
     contents, default table and answer limits.
   - Stop conditions: the final-budget bullet points to it. *What to report back* returns the records.
     *Caller contract*: carry the records; a stopped run goes on only by "one more pass".
2. `skills/quest/SKILL.md`, step 6: carry the records in the ledger beside the cumulative figure;
   replace the *Approved continuation* resume bullet with one entry per answer; the unattended and
   ledger-lost rules. *On a Blocker*: the park note holds the checkpoint, and the approval note
   repeats its records.
3. `skills/campaign/SKILL.md`, step 5: relay the checkpoint whole; one answer per row and pass; who
   files the split units.
4. `skills/quest-log/SKILL.md`: the `WORK:TRAJECTORY` row names the checkpoint. In the run record, each
   checkpoint question is one `ask-budget`, and each stop with a blocker outstanding one `budget-stops`.
5. Set the version. Run `just shape-check`, `just version-check`, `just records` and the Markdown
   checks; commit.
6. Run the evaluation. Repair and run one confirming pass if a case fails; a second failure parks.

**Acceptance.** The spec's Success items hold when read against the diff, and E1–E11 pass.
**Rollback.** Revert the commits. Posted park notes stay readable.
