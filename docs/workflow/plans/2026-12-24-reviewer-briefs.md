# Repository reviewer briefs implementation plan

Goal: `$quest` checks a change against the repository's own reviewer briefs.
Architecture: a reference owns format and selection; quest selects; trial-loop or the single pass
dispatches; gauntlet reads. Tech stack: Markdown instructions and Git; no script.
Spec: `docs/workflow/specs/2026-12-24-reviewer-briefs-design.md`. ADR 0127.

Expected implementation size: 180–250 changed lines (M) — about 100 in the new reference, 45 in trial-loop, 45 in quest, 20 in gauntlet, 15 in review-depth, one version line

## Global Constraints

- Only `references/reviewer-briefs.md`, `references/review-depth.md`, the `SKILL.md` files of quest,
  trial-loop and gauntlet, the design records and `.claude-plugin/plugin.json` change. Open PR #601
  also edits quest and gauntlet: keep those edits small.
- `.claude-plugin/plugin.json` version is exactly `7.63.0`.
- No new reviewer name, verdict field, severity rule, budget, run-record key or script.
- No gate or test asserts on prose. The repository is public: no host paths or private names.
- Conventional commits, imperative, subject at most 72 characters.
- Branch `feat/reviewer-briefs-610`; `BASE_BRANCH` `main`.

## Task 1: briefs from selection to disposition (Cast)

One task: a format nobody dispatches, or a dispatch without a format, is not acceptable alone.

**Interfaces.** Consumes quest's forge workspace, check-edit list and outstanding notes; trial-loop's
steps 1 to 6a; review-depth's single pass and escalation. Produces the brief format, the loop input
`repo_briefs` (briefs to dispatch, or finished findings paths after an escalation), the focus token
`repo-brief=<path>`, and `reviewer-briefs:` ledger lines, which no script
parses.

**Verification**

- Contract: format, selection, dispatch, joining and reading of briefs. Mode: task-test-not-applicable.
  They are instructions an agent follows, and no shipped code reads a brief or its states, so no
  executable observation can fail on them; the spec's cases E1–E10 judge them.
- Contract: the declared version. Mode: focused-test.
  `BASE_SHA=$(git rev-parse origin/main) just version-check` fails on the committed design, saying the
  version is not greater than the base's, and passes once `7.63.0` is committed.
- Contract: skills' links to the new reference resolve. Mode: focused-test. `just shape-check` fails while
  a skill links to `references/reviewer-briefs.md` and the file is missing, and passes once it exists.

**Steps**

1. In `skills/quest/SKILL.md` step 6: after the check-edit list paragraphs, add the selection paragraph
   with its link to the reference, the once-per-branch rule and its ledger line; extend the check-edit
   focus text, count line and class table with `reviewer briefs`; pass `repo_briefs` on both routes; add
   the four disclosed states to what is carried as outstanding notes. Run `just shape-check`; it must
   fail on the missing file.
2. Create `references/reviewer-briefs.md`: format, selection commands, states, what a brief cannot do.
   Run `just shape-check`; it must pass.
3. In `skills/trial-loop/SKILL.md`: add the input `repo_briefs` in both forms, a subsection *Repository briefs on the
   first pass* after the step list, a pointer to it in step 1, the states in step 3's audit line and in
   the report.
4. In `skills/gauntlet/SKILL.md`: a short section after *Focus text* on `repo-brief=<path>`.
5. In `references/review-depth.md`: briefs under *Running a single pass*, and the handover under
   *Escalation*.
6. Set the version. Run `just shape-check`, `just version-check` and `just records`; commit.
7. Run the spec's evaluation; its workers read this branch's skill files by path and record the commit.
   Repair and run one confirming pass if a case fails; a second failure parks.

**Acceptance.** The spec's Success items hold when read against the diff, and E1–E10 pass.
**Rollback.** Revert the commits. Briefs in target repositories are then ignored.
