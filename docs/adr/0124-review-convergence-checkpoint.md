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

1. `$trial-loop` defines one convergence checkpoint. It fires when blocking findings remain and
   their number did not fall since the previous pass, when a fix caused a blocking finding, when the
   budget ends with a blocker outstanding, and before a fourth or later pass on a branch.
2. It stops before the findings are fixed, and shows the counts per pass, the pattern, the branch's
   size and growth, and four numbered options: split, redesign or narrow, one more pass, ship or
   park. One is recommended.
3. Ordered rules choose the default recommendation. Another choice needs a stated reason.
4. A budget stop whose count is still falling uses the same checkpoint. It recommends one more pass
   while that pass is at most the third on the branch.
5. A count of zero never triggers on the count. A pass compares only with an earlier pass that saw
   different content.
6. Each pass leaves a record: its number, commit, blocking count, and how many blockers a fix caused.
   The caller carries the records between runs, and a park note repeats them, because `prior_rounds`
   holds only totals.
7. One answer approves one option for one change, and one pass at most. No budget, however it was
   raised, skips a later checkpoint. This replaces 0029's rule that a budget-stopped run never
   re-enters the loop: "one more pass" continues that run by one iteration. 0029's definition of an
   approval and its record-before-label order stand.
8. A checkpoint with a blocker outstanding ends the budget, whether or not passes were left. `exit:`
   and the run record therefore need no new value or key.
9. The default budget stays 2 and the ceiling 3.

## Consequences

- An operator sees a developed choice at each stop, and spends more reading on each one.
- A budget of 3 can now stop after pass 2.
- Work that would need a fourth pass stops even when nothing blocks, for example a simplification
  after three passes. Unattended, that is a park that did not happen before; its note recommends
  shipping the reviewed commit.
- Whether a fix caused a finding is the orchestrator's judgment. Nothing checks it, but the record
  shows it.
- The run record cannot tell an early stop from a spent budget. A separate key would be a later change.
- An approved split, redesign or other charter change starts the pass records again. The cumulative
  round figure continues, so the fifth-round rule still applies to the new design.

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
