# 0127 Repository reviewer briefs add focus to `gauntlet`, read from the base branch

## Status

Accepted (2026-12-24)

Amends [0014](0014-select-reviewers-at-the-trial-loop-boundary.md) and
[0122](0122-list-check-edits-for-the-branch-reviewer.md), each by one note in its Status section.

## Context

Issue #610: a repository cannot select invariants by the paths a change touches and have a reviewer
check each one. Project instructions and accepted records already reach every reviewer, but whole, and
the branch can edit the instructions. 0014 rejects
reviewer names that `$trial-loop` does not know, because a claimed schema says nothing about target
parsing, read-only behavior or verdicts. A brief is written by the repository's authors, and the branch
under review can edit it. #611 will draft briefs, so the format has to be stable.

## Decision

1. A brief is data for `gauntlet`, not a reviewer. `--reviewer` still accepts two names only.
2. Briefs live at `.adept/reviewers/<name>.md`: frontmatter `name` and `paths:` (git glob pathspecs),
   then invariants, each with the spec or decision record it comes from.
   `references/reviewer-briefs.md` defines the format and the selection.
3. `$quest` lists and reads briefs at one pinned commit of the remote base branch. The branch's own
   additions, edits and deletions have no effect on its review. They are a fourth class in the
   check-edit list of 0122.
4. A brief whose `paths` match a changed path is selected, at most two per pull request: most matched
   files first, then by name.
5. Each selected brief gets its own `gauntlet` dispatch, beside the ordinary one, which runs without
   any brief. A brief can therefore add a finding but cannot weaken the ordinary review.
6. Briefs run once per branch, on the first pass, on both review depths. The reviews of that pass count
   as one round, with one disposition table and one verdict. Each is a reviewer dispatch in the run
   record of [0123](0123-cumulative-run-record.md), whose keys do not change.
7. A brief that was skipped, unusable or failed never stops a run. A silent brief worker is a hold like
   any other ([0010](0010-shared-worker-liveness-recovery.md)). Each condition has its own state, as
   [0025](0025-a-skip-reports-the-condition-not-the-cause.md) requires.
8. It is instruction text. No script ships.

## Consequences

- A fix for a brief's finding is not rechecked against that brief. The confirming pass reviews the
  whole branch, but without the brief. The same holds for later commits, a redesign included.
- A matching change costs up to two more full reviewers on its first pass, and they may repeat what the
  ordinary review found.
- A new or corrected brief first applies to branches reviewed after it reaches the base branch.
- A brief with broad `paths` can push a narrow one over the cap. The skipped one is disclosed.
- Renaming a frontmatter key or moving the directory breaks existing briefs and needs a new record.

## Considered & rejected

- **Do nothing.** verified: at `c6d49e5`, `skills/trial-loop/SKILL.md` accepts `gauntlet` or
  `detect-evil` only, and no step in `skills/quest/SKILL.md` reads review guidance from the target
  repository.
- **Write the invariants in the project instructions.** judgment: fit. It needs no new format, but every
  change then pays for every invariant, nothing accounts for each one, and the branch can edit the file.
- **Harness-native agent files.** judgment: fit. Each harness has its own location and format, and such
  a file is a reviewer with its own instructions and verdict, which 0014 refuses.
- **Read briefs from the working tree.** judgment: security. The branch could then rewrite the check
  that applies to it.
- **Read briefs at the merge base.** judgment: security. An author could start the branch from a commit
  older than the brief. The remote base branch is as well protected, and current.
- **Put the brief text in the focus.** verified: at `c6d49e5`, `skills/gauntlet/SKILL.md` classifies
  every token ahead of the `CHARTER` label that resolves to a file as a review target, and explicit
  paths displace `--base`. A path in a brief would replace the branch as the target.
- **Add the briefs to the ordinary review.** judgment: security. One dispatch is cheaper, but then a
  brief's text reaches the only review the branch gets.
- **Run briefs on every pass.** judgment: cost. It closes the first gap above for up to two more
  reviewers per pass; the operator chose the first pass only.
- **Prefer the brief with the fewest matches.** judgment: fit. It favors narrow briefs, but a brief about
  one incidental file would beat the one about most of the change.
- **A script for the selection.** judgment: complexity. It is three Git commands and a short file to read.
