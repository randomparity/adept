# Forge build overrun checkpoint — design

Issue: #543. Lane: full-spec. Design denominator: 250 changed lines (M).
Decision record: [ADR 0103](../../adr/0103-forge-build-overrun-checkpoint.md).

## Problem

`$forge` classifies a built diff that exceeds the plan estimate and keeps building. Nothing
returns a large overrun to the operator, so one issue can absorb several issues' work in one
PR: an audit of 61 campaign PRs found one M-sized issue (denominator 250) merged at
+4,072/-546 lines, and another delivering +512 lines for a request of about 10. The issue
attributes most of that growth to review-driven hardening.

#304 removed the reading of the estimate as a ceiling because a run trimmed lines to fit. That
stays: the remedy here is a decision point, never line reduction.

## Design

**Measure.** When the caller supplies the fixed design denominator, forge measures the built
branch once, immediately before its result record: after Cast's assembled-branch integration
check, or after Party's final review closes with its fixes. The measured size is the sum of
added plus deleted lines from

    git diff --numstat "$(git merge-base HEAD origin/<BASE_BRANCH>)" HEAD -- . \
      ':(exclude)docs/adr/' ':(exclude)docs/workflow/specs/' ':(exclude)docs/workflow/plans/'

Tests count: the denominator is defined in changed lines with no test exclusion. The design
records spellcraft writes are excluded, because spellcraft already bounds them against the same
denominator. A binary entry (`-`) counts 0 and is named. `origin/<BASE_BRANCH>` keeps a branch
that merged a newer base from counting upstream commits. No denominator — `no-spec`, or a
standalone forge run without one — means no check.

**Threshold.** The check fires when `measured > 4 × denominator`, compared as integers. Under
the `S = 100`, `M = 250`, `L = 1000` mapping, 4 is the smallest integer at which every band's
measured size reaches the next band's mapped denominator (S: 400 ≥ 250; M: 1000 = L). It
catches overruns present when forge finishes; growth added later by `$trial-loop` is an
approved exclusion, so whether the audited PRs would have fired at that point is unknown.

**Return.** On firing, forge appends and reads back
`overrun-checkpoint <base-sha>..<head-sha>: <measured> lines > 4 × <denominator>` in its
ledger, stops before the result record (for Party, before step 6 retention, which step 1's
closed-without-retained resume reaches only through this stop), and returns: measured size,
denominator, displayed ratio, and a split proposal — the built changes grouped into
independently shippable units, each naming its commits or files and the completion criteria it
serves, and the unit this issue keeps.

**Decide.** The caller applies the charter's `interaction` value:

- `interactive` — the caller's SCOPE CHECKPOINT asks the operator: continue as one PR, or split.
  Continue: the caller records the decision in `WORK:SCOPE` provenance; it changes no other
  charter field, so the design cycle does not restart. Split: the operator names each split-off
  unit's owning issue (a quest never splits its own issue); the caller re-freezes the narrowed
  scope with those units excluded under their owners and starts a new design cycle, in which
  forge removes those whole units as work the frozen scope no longer requires.
  Their commits stay in the branch history.
- `unattended` — charter criterion 3: the caller posts a `WORK:TRAJECTORY` carrying the measured
  size, ratio and split candidate, then continues as one unit.

On continue, the caller passes back the recording comment's URL; forge appends and reads back
`overrun-decision <base-sha>..<head-sha>: continue <url>` and writes its result record
without measuring again. Both records bind only their exact range. A range with a checkpoint and
no decision resumes at that stop, so a cold session reads the latest `WORK:SCOPE` or
`WORK:TRAJECTORY` for a recorded decision before asking or posting again; any other range,
including a split's new build, is measured afresh.

**Caller sync.** `$quest` step 5 passes the denominator and `interaction` to forge in both
design lanes and routes the return as above. One sentence; #540 is editing the same file.

## Failure model

1. **Actors and deployments**
   - a model running `$forge` under `$quest`, interactive or under `$campaign`
   - the operator answering a SCOPE CHECKPOINT
2. **Invariants and assets at stake**
   - #304's rule: no line reduction or consolidation to satisfy a number
   - the fixed denominator is never resized
   - an interactive run does not write forge's result past a fired check without a decision
3. **Accepted failure classes**
   - growth from `$trial-loop` after forge's measurement goes unmeasured: approved exclusion
   - a mechanical change (rename, generated file) can trip the threshold; the cost is one
     operator question, which "continue" answers
   - binary changes count 0: rare here and named in the report
   - an unattended policy-authorized campaign merge can land a recorded overrun with no operator
     decision; the trajectory record is criterion 3's whole requirement
4. **Covered elsewhere**
   - spellcraft design-size ratio thresholds — #542
   - scope expansion outside the frozen charter — forge's existing SCOPE CHECKPOINT rule

## Success

1. forge's discrepancy section states the measurement command, its timing, its exclusions,
   `4 × denominator` with its grounding, the ledger lines, the returned fields, and the
   interactive (continue, split) and unattended outcomes.
2. That section keeps #304's prohibition and states that the check reduces no lines.
3. quest step 5 passes the denominator and `interaction` to forge in both design lanes.
4. `.claude-plugin/plugin.json` is `7.25.0`; `just verify` and `just plugin-check` pass.
