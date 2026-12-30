# Progress at build and review

Lead with the decision the change should improve. What can the operator now
verify that they could not verify at the last checkpoint? Cite the observation
and its revision, or say that nothing new was demonstrated and name the
remaining uncertainty. A passing suite alone cannot answer that question.

Keep the comparison brief in the existing transcript or checkpoint. Retain
sources in the private run notes. For an unchanged range reuse the diff and
update the evidence and effort. Mark missing facts `unknown` with a reason.
Use zero only for a known absence. The comparison adds no stop or waiver.

## What changed

Name the scope and both revisions. For a branch, record the merge base and
head SHAs at measurement time. Use [forge's overrun calculation](../skills/forge/SKILL.md)
for the progress figures at both build and review, with its design exclusions.
Read additions and deletions from the same `git diff --numstat` rows. For
other targets mark branch size `not applicable`.

- Show **production** and **tests** separately. For each give additions,
  deletions, **net** (added − deleted) and **touched** (added + deleted).
  Identify included paths or unambiguous groups with exceptions. Use the
  repository's actual roles, including shipped instructions in production
  and fixtures and test support in tests.
- Account for each row once. Separate generated output, lockfiles and other
  material so the figures reconcile with the build total. Name binaries
  (zero lines in the gate). When a file's role is unclear or mixed changes
  cannot be separated, show known subtotals and mark affected totals unknown.
- Name both paths of a move. Use the counts Git reports. A detected rename
  counts only edits, zero for a pure rename. Flag a move reported as a
  deletion and addition so the operator can see why touched lines rose.
- Compare snapshots only when the outcome, baseline, file selection rules
  and counting method match. Otherwise retain both observations and mark
  the comparison unknown. Never sum overlapping diffs. Lines touched
  measure the endpoint diff and can hide work that was later undone.

Keep the original gate calculations. Build includes lockfiles and review
excludes them for its recommendation. Neither uses net growth.

## What it took

- Show **review rounds** from the latest cumulative figure in the caller's
  notes or pass audit. It counts design rounds and each branch pass once,
  even a single pass that escalated. A security scan adds no round. Never add
  carried totals, pass records or reviewer dispatches to that figure. Use
  [run records](../skills/quest-log/SKILL.md#the-run-record) as a fallback
  for reporting only when disjoint rows cover exactly the same work through
  this checkpoint.
- Show **redesigns**, **splits** and **repeat attempts** for this outcome.
  Cite the original approval for each redesign or split once across checkpoints,
  child issues and relayed answers. A repeat attempt is a further remedy
  tried for the same unresolved decision. Note what changed and the observed
  result. One attempt can span several commits. A proposal, review, rerun or
  resume alone adds no attempt. Keep these counts separate.
- Compare **cases run** or **test duration** only from existing results tied
  to both revisions. Match suite, selection rules, runner, configuration and
  target. For timing also match resources, parallelism and cache conditions.
  Give the two observations and units. Mark each unavailable or incomparable
  measure unknown. Never infer cases from lines or rerun tests for metrics.
