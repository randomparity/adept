# 0124 Review stops at a convergence checkpoint that offers developed options

## Status

Accepted (2026-12-24)

Amends [0053](0053-one-loop-ending-replaces-the-named-exits.md) and
[0029](0029-budget-stops-resume-on-explicit-operator-approval.md), each by one note in its Status
section.

## Context

A blocked `$trial-loop` run asks the operator to approve or park. Changes reached five passes one
approval at a time, and the agent proposed a split late or not at all (#602). 0053 removed the
loop's only convergence signal because the ceiling was 3, and said that going past it would need a
replacement. 0029 gives an approval one meaning, skip the loop, although operators usually mean "fix
these and look once more".

## Decision

1. `$trial-loop` defines one convergence checkpoint, and every stop with a blocker outstanding goes
   through it. It also stops a run early when the blocking count does not fall or a fix caused a
   blocker, and it comes before any pass past the third on a branch.
2. The loop stops there before it fixes that pass's findings. It offers split, redesign or narrow, one
   more pass, and ship or park, and recommends one by a fixed order of rules.
3. With nothing blocking, ship comes before the size and round defaults, because #602's replay of five
   clean passes needs it. A required fix that no pass has seen makes it one more pass instead.
4. Each pass leaves a record. The caller carries the records between runs, and each park or approval
   note repeats them, because `prior_rounds` holds only totals.
5. One answer approves one option for one change, and one pass at most. No budget, however it was
   raised, skips a later checkpoint.
6. "One more pass" continues the last run by one iteration. This replaces 0029's rule that a
   budget-stopped run never re-enters the loop. A continuation makes no simplification edit, since
   that would need a further pass. 0029's definition of an approval and its record-before-label order
   stand.
7. A checkpoint with a blocker outstanding ends the budget, whether or not passes were left. `exit:`
   and the run record need no new value or key: each checkpoint question counts as `ask-budget`, and
   each stop with a blocker outstanding as one of `budget-stops`.

## Consequences

- An operator sees a developed choice at each stop, and spends more reading on each one.
- A budget of 3 can now stop after pass 2.
- Work that would need a fourth pass stops even when nothing blocks, for example a simplification
  after three passes. Unattended, that is a park that did not happen before.
- Whether a fix caused a finding is the orchestrator's judgment. Nothing checks it, but the record
  shows it.
- The run record cannot tell an early stop from a spent budget. A separate key would be a later change.
- An approved split or redesign starts the pass records again, so the same branch can then have three
  more passes before that stop. The cumulative round figure continues.

## Considered & rejected

- **Do nothing.** verified: at `9868706`, the budget-stop bullet in `skills/trial-loop/SKILL.md` asks
  only for a summary and approval, and `skills/quest/SKILL.md` resumes an approval at step 7.
- **Trigger on size.** verified: #602 reports that 78 of 131 pull requests with three or more passes
  were under 1,000 lines, and a rank correlation of 0.27. Size only shapes the recommendation.
- **Keep a plain approve-or-park question while the count falls.** verified: #602's acceptance allows
  no replay to end in that question alone, and three of its five histories stop at pass 2 or 3 with a
  falling count.
- **Put the counts in `prior_rounds`.** judgment: complexity. Its two-part form is read by other
  callers and by the run record.
- **A hard cap.** judgment: fit. One of the five histories converged at pass 5 without a split.
- **A fresh two-pass run for "one more pass".** judgment: cost. It would buy two passes with one
  approval.
