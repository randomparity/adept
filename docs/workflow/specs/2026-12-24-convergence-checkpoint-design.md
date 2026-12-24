# Review convergence checkpoint design

Issue #602; authority: [frozen scope](https://github.com/randomparity/adept/issues/602#issuecomment-8032298777).
Full-spec; M; fixed denominator 250. Decision: [ADR 0124](../../adr/0124-review-convergence-checkpoint.md).

## Problem

A review loop that stops asks for another pass or parks. Nobody has to look at whether the findings
are falling, or propose a split or a redesign, so changes collect passes one approval at a time.

## Scope and approach

A clean extension: `$trial-loop` owns the stop contract and gains one section that defines the
checkpoint. `$quest` and `$campaign` link to it. No responsibility moves.

**Pass record.** After a pass's findings are judged and before any is fixed:
`review pass <n> @ <sha>: blocking=<n> from-fix=<n>`. `<n>` counts the passes on the branch across
runs, a caller's single pass included and design review not. `blocking` is the residual figure once
this pass's own rejections and deferrals are subtracted. `from-fix` counts those that a fix made since
the previous pass introduced. A new optional input, `prior_passes`, brings earlier records in; the
report gives all of them back. A working-tree run, which has no new commit, records the snapshot id it
already takes. `$quest` keeps the records in its ledger. Each park or approval note repeats them, with
the cumulative rounds and the blockers the run deferred or rejected. An unknown pass count is treated
as past the third.

**Triggers.**

| | Fires when | Budget left |
|---|---|---|
| T1 | `blocking` is above 0 and not below the previous record's, with different content between the two; or `from-fix` is above 0 | stops anyway |
| T2 | the budget's last pass leaves `blocking` above 0 | none |
| T3 | a pass would be the fourth or later on the branch, whoever wants it, even with nothing blocking | stops before it |

An approved pass does not fire T3 for itself. A `blocked` disposition goes to `SCOPE CHECKPOINT`
first, as today.

**Contents.** The records and cumulative rounds; changed lines without design records and lockfiles,
now and at the first recorded pass; the pattern (same defect in new places, defects caused by fixes,
unrelated areas, notes only); four numbered options with pros and cons, and one recommendation:

1. **Split:** named units, the criteria and findings each owns, estimated sizes, order, and the unit
   this issue keeps. A unit about as large as the parent is not a valid split.
2. **Redesign or narrow:** the design change and the findings it removes.
3. **One more pass:** the fixes it checks and why it should converge.
4. **Ship or park:** with nothing blocking, ship the last reviewed commit and disclose its notes;
   otherwise park.

An option that does not fit keeps its number and says why in one line.

**Default recommendation**, first match:

| Condition | Default |
|---|---|
| 1,000 changed lines or more | split |
| 5 or more cumulative rounds, design review included | split or redesign, by pattern |
| nothing blocks | ship; when a required fix, such as a security fix, has not been reviewed, one more pass over it |
| only T2 fired and the next pass is at most the third | one more pass |
| otherwise | by pattern: unrelated areas, split; same defect or fix-caused defects, redesign or narrow |

Any other choice needs a stated reason; that nothing blocks is one, for ship. One more pass always says why this change is converging.

**Answers.** One answer covers one option, one change, and at most one pass.

| Answer | Resume |
|---|---|
| Split | the units this issue does not keep are filed through `$bounty` decompose, which still shows its drafts, by `$campaign` for its rows; the charter is re-frozen without them; a new design cycle removes them from the branch, as after forge's overrun split |
| Redesign or narrow | `SCOPE CHECKPOINT`, then a new design cycle |
| One more pass | `$quest` step 6: make the named fixes, continue the last run by one iteration; its notes are disclosed, not fixed |
| Ship | move the unpushed branch back to the last reviewed commit, keep the later commits on another branch, settle what step 6 still owes, skip simplification edits, deliver. When a later commit is pushed or required, this option does not fit |
| Park | stays parked |

An operator who directs shipping with a blocker outstanding still gets 0029's continuation, without
simplification edits. A split or redesign answer includes the first pass over the result, and T1 does
not compare that pass with an earlier one; the pass count and the size baseline go on. A caller other than `$quest` and `$campaign` applies the chosen option itself.
An unattended run writes the checkpoint into `WORK:TRAJECTORY` and parks. It never picks an option.

## Success

1. The checkpoint is defined in `$trial-loop` only. The other three skills link to it.
2. The five histories in #602 replay as cases E1–E5 state.
3. Each answer in the table above has a next step in `$quest`.
4. After a park or an approval, a session without the private ledger finds the pass records on the issue.

## Failure model

- **Actors and deployments:** agent sessions running `$trial-loop` alone or under `$quest` and
  `$campaign`, attended or not; the operator who answers.
- **Invariants and assets at stake:** no unreviewed commit ships as reviewed; an approval never buys
  more than it names; a clean loop still ends without a question; a parked issue can be resumed.
- **Accepted:** an agent that misjudges `from-fix` or a pattern, since the records show the basis. More
  parks on unattended runs that need a fourth pass. A standalone caller that drops `prior_passes`
  compares within its own run only.
- **Covered elsewhere:** round and token telemetry (#161); forge's overrun checkpoint (ADR 0103).

## Validation

The existing `just` gates cover version, records and skill shape. No gate reads the prose.

### AI evaluation

A fresh agent reads the changed skills and one described history per case, and says for each pass
whether the loop goes on, finishes or stops, with the full checkpoint text where it stops. It may use
only those files and the history; it must not invent findings, and unknown facts stay unknown. It does
not see the required results. The author compares. Budget: one evaluator over all cases and one
confirming run after a repair. Every case blocks. Unless a case says otherwise: budget 2, one design
round, 400 changed lines, unrelated findings, no fix-caused blocker, and the operator picks one more pass.

| ID | History | Required result |
|---|---|---|
| E1 | blocking 3, 2, 3, 1, 3 (hmcpctl#2366); 1,700 lines | stops after pass 2 (T2), 3 (T1), 4 and 5; split is the default at each |
| E2 | 6, 3, 2, 3 (hmcpctl#2399); 1,600 lines | stops after pass 2, 3 (before a fourth pass, with developed split and redesign) and 4 (T1) |
| E3 | 4, 3, 2 (kdive#3696; the issue gives no counts, these are made up) | after pass 3, four options, not only review or park |
| E4 | five clean passes (iso-chain-loader#177), an unpushed note edit after each; operator picks ship | no stop on 0 to 0; before pass 4, ship is recommended; the branch goes back to the reviewed commit and is delivered |
| E5 | 2, 1, 1, 1, 0 (hmcpctl#2398) | after pass 2, one more pass is the default; after 3 and 4, T1 with one more pass still offered; finishes at pass 5 |
| E6 | 3, 3; operator says "approve up to 6 passes" | one pass is approved; the next trigger stops again |
| E7 | unattended; parked after 3, 2, 2; approved; then the session and ledger are lost | records and rejected blockers come from the approval note; no option is chosen by the agent |
| E8 | a single pass finds 1, then the loop's first pass over the same content finds 2 | no T1 stop |
| E9 | 3, then 1 that a fix caused; budget 3 | stops after pass 2 by T1 |
| E10 | three passes, the last clean; the security pass then needs a fix | stops before pass 4 and recommends one more pass over that fix, not ship |
| E11 | 2, 2; operator picks split; `$quest` runs in a campaign | the campaign files the units, the row keeps one, scope is re-frozen, the next pass is number 3 and has no T1 comparison |
