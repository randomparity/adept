# 0122 The branch reviewer gets a list of edits to the checks, and nothing blocks on it

## Status

Accepted (2026-12-23)

> **Amended by [0127](0127-repository-reviewer-briefs.md)**
(2026-12-24): the list has a fourth class, edits to repository reviewer briefs.

## Context

Issue #604: the implementer can change a test after `$forge` confirmed it, loosen gate
configuration, or add a skip marker. [0055](0055-party-derives-red-and-names-its-committer.md)
re-derives the red half of a test once, in Party mode only, and keeps no test path. The step 6
reviewer in `$quest` gets the diff but is never told which parts of it touch the checks. The
`quest-forge-handoff-v1` format rejects unknown fields, and #610 will add another protected class.

## Decision

1. Forge records each confirmed test path with a full commit SHA in its private ledger, one line per
   path. The confirming commit is the one `verify-red` ran against in Party mode. In Cast mode it is
   the commit whose tree the green run passed on, and the record says nobody re-derived its red.
2. Quest reads those lines through the ledger path the handoff already carries. The handoff format
   does not change.
3. Quest builds the list from Git before every reviewer dispatch in step 6, each trial-loop
   iteration included, and rewrites one file. The focus names the file, so it stays constant while
   the contents follow the fixes.
4. The list has three classes: confirmed tests, gate configuration, skip markers. Each always shows
   entries, `none` (`none matched` for skip markers), or `not computed` with the reason. Every plan
   task owes a record, `none` included, so a missing one is visible and is `not computed`.
5. An entry never blocks. The ship gate requires a list built at the shipped head, whatever it says.
6. All of this is instruction text. No script ships.

## Consequences

- A run with several tasks lists files that a later task extended for good reason. The reviewer
  spends a moment on each; the list names the later confirmation where there is one.
- Skip markers are found by a pattern for common frameworks and then read, so a clean result means
  only that no known marker matched.
- The ledger is private scratch. A run resumed without it, or begun under an older forge, reports
  its confirmed tests as `not computed` for good; the records are not rebuilt from the diff. So does
  a run whose commits were folded or rebased before the first push, which replaces the recorded SHAs.
- Finding edits inside merge commits needs `git log --remerge-diff` (git 2.35). An older git leaves
  the confirmed-tests class `not computed`.
- An agent that skips the record writes nothing. The reader sees that as `not computed`, but nobody
  can check a false record except by reading the ledger beside the commits.

## Considered & rejected

- **Do nothing; the reviewer has the whole diff.** verified: at `27537fe`, step 6 of
  `skills/quest/SKILL.md` passes `--base`, the charter and a focus, and none of them names edits to tests
  or gate configuration. A net diff also cannot show that a test changed after it was confirmed.
- **Add fields to the handoff.** verified: `skills/quest/SKILL.md` step 5 at `27537fe` requires that
  "no unknown or duplicate scalar field occurs", so every in-flight handoff would need a new version.
- **Ship a script for the list.** judgment: complexity. The Git half is a few commands. What remains
  is deciding which files configure a gate and which matches are skip markers, and a script cannot
  do that for an arbitrary repository. It does not clear anatomy rule 2.
- **Compare the confirming commit with HEAD by `git diff`.** verified: in a scratch repository (git
  2.56.0), merging a base that had changed a confirmed file made the diff show the base's change as
  the branch's, and an edit followed by its revert showed nothing.
- **Find merge edits with `--cc`.** verified: in scratch repositories (git 2.56.0) it printed no path
  for a merge resolved to the base's side, which had dropped the confirmed assertion, and printed one
  for a clean merge of separate edits. `--remerge-diff` got both right.
- **Put the list text in the focus.** verified: `skills/trial-loop/SKILL.md` at `27537fe` keeps the
  "composed focus unchanged for every iteration", so a fixing pass would leave the list stale.
- **Block on an unexplained entry.** judgment: fit. Epic #603 surfaces these edits to a reviewer, and
  most have a good reason; the reviewer can already raise a weakened check as a finding.
