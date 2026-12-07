# Uncoupled ADR index: one publication per drain — plan

Goal: implement [the spec](../specs/2026-12-07-uncoupled-index-drain-design.md) for issue #544.
Architecture: prose edits to three skills, an amendment banner on ADR 0087, a version bump;
no code.
Tech stack: Markdown skills; gates via `just`.

Expected implementation size: 45–65 changed lines (M) — one replaced bullet (~17 lines), four
one-to-three-line edits in campaign, two in attunement, one in spellcraft, a 6-line banner, one
version line.

## Global Constraints

- Plugin version in `.claude-plugin/plugin.json` is exactly `7.32.0` (campaign assignment).
- Lines at most 100 characters; no absolute host paths (`scripts/check-public-safety.sh`).
- No gate or test asserts on prose (repository rule 4).
- ADR 0087 is merged: only a `## Status` amendment banner may be added.

## Task 1: Drain-time publication contract

Files: modify `skills/campaign/SKILL.md`, `skills/attunement/SKILL.md`,
`skills/spellcraft/SKILL.md`, `docs/adr/0087-completion-driven-campaign-refill.md`,
`.claude-plugin/plugin.json`.
Interfaces: consumes ADR 0102 (this branch). Produces nothing another task reads.

Verification:

- Campaign step 4/5/6/8 cadence prose — `Mode: task-test-not-applicable`: orchestrator
  instructions with no executable consumer; rule 4 forbids prose assertions.
- Attunement and spellcraft pointers — `Mode: task-test-not-applicable`: same reason.
- ADR 0087 banner — `Mode: task-test-not-applicable` for its wording; its record shape is held
  by the existing `just records` gate, expected to pass.
- Version `7.32.0` — `Mode: task-test-not-applicable`: the strictly-greater rule needs
  `BASE_SHA`, which only CI sets; CI's required version check covers it.

Steps:

1. In `skills/campaign/SKILL.md` step 6, replace the whole `**\`not coupled\`**` bullet with:

   ```markdown
   - **`not coupled`** (index exists, not CI-gated): workers write only the ADR file and report
     `index row pending`. This is approach (a) of issue #544 (ADR 0102): publish once per
     drain, not per planned group or per row, and do not ask the repository to generate or gate
     its index. Record each `index row pending` report in existing manifest notes when you
     reconcile the worker; the row becomes publishable when its PR merges. When the queue drains
     (step 8) with at least one publishable row, write a publication branch name to the
     manifest, built from the campaign identity and a drain number one greater than the
     publication branches already recorded there, then append every publishable row in one
     commit on that branch and open one pull request; with none, open nothing. Your merge
     authority covers issue-backed PRs only, so do not merge it: name it in the final report for
     the operator, and keep its rows pending until a later run verifies its merge and clears
     them. Reconcile an interrupted or ambiguous publication before another write; on resume,
     first look the recorded branch up with `gh pr list --head <branch> --state all`, and add
     only rows not already on an open publication branch rather than opening a second PR.
     A row that merges after the branch is cut stays pending for the next drain. Eligible worker
     refill never waits for publication. At finalization account for every remaining pending
     row and name any publication blocker instead of claiming publication complete.
   ```

   Campaign cites no ADR by link elsewhere, so name ADR 0102 in plain text.
2. In step 4, change "name finite planned approval/publication groups" to "name finite planned
   approval groups".
3. In step 5 refill item 3, change "Refill precedes a wait for another worker, pending merge, or
   uncoupled index publication;" to "Refill precedes a wait for another worker or pending
   merge;".
4. In step 8, after "End your turn when drained, ... remains." add: "Under a `not coupled` ADR
   index, run step 6's drain publication first; a pending index row also leaves the manifest
   `active`." In the `Status: complete` sentence add ", and no ADR index row is pending" after
   "no Deferrals row is `pending`".
5. In `skills/attunement/SKILL.md` step 5, change "`$campaign`\nstep 7 all branch" (wrapped
   across lines 152–153) to "`$campaign` step 6 all branch". In step 7, change "the
   orchestrator appends rows only after the wave's last PR merges" (wrapped) to "the
   orchestrator appends only rows whose PRs have merged" so the following "— the merge that
   check is blocking" still refers to a merge.
6. In `skills/spellcraft/SKILL.md`, change "the withheld row keeps the PR red and the
   orchestrator's post-wave append never runs, because the gate blocks the merge that would
   trigger it" (wrapped) to "the withheld row keeps the PR red, and the orchestrator's
   drain-time append, which takes only merged rows, never reaches it because the gate blocks
   that merge".
7. In `docs/adr/0087-completion-driven-campaign-refill.md`, after the `Accepted (2026-10-07)`
   line add a blank line and:

   ```markdown
   > **Amended by [0102](0102-uncoupled-index-publishes-once-per-drain.md)** (2026-12-07):
   an uncoupled ADR index is published once per campaign drain, not per closed planned group,
   and planned groups are approval groups only. Everything else in this record stands. Where
   this text and 0102 disagree on index publication, 0102 governs.
   ```
8. Set `"version": "7.32.0"` in `.claude-plugin/plugin.json`.
9. Run `just records`, `just plugin-check`, `just version-check`, `just commit-check`; expect
   each to exit 0. Commit.
