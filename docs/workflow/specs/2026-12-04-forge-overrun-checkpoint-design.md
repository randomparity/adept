# Forge build overrun checkpoint — design

Issue: #543. Lane: full-spec. Design denominator: 250 changed lines (M).

## Problem

`$forge` classifies a built diff that exceeds the plan estimate and keeps building. Nothing
returns a large overrun to the operator, so one issue can absorb several issues' work in one
PR: an audit of 61 campaign PRs found one M-sized issue (denominator 250) merged at
+4,072/-546 lines, about 18x, and another delivering +512 lines for a request of about 10.

#304 removed the reading of the estimate as a ceiling because a run trimmed lines to fit. That
stays: the remedy here is a decision point, never line reduction.

## Design

**Measure.** When the caller supplies the fixed design denominator, forge measures the built
branch once, after the assembled-branch integration check passes and before Party's final
whole-branch review or Cast's `not-required` record:

    git diff --numstat "$(git merge-base HEAD <BASE_BRANCH>)" HEAD

The measured size is the sum of added plus deleted lines over every entry. A binary entry
(`-`) counts 0 and is named in the report. Every file counts, tests included: the denominator
is defined in changed lines with no exclusion, and the audited 4,618 figure counted the same
way. No denominator — `no-spec`, or a standalone forge run without one — means no check.

**Threshold.** The overrun branch fires when `measured > 4 × denominator`, compared as
integers. N = 4 is the smallest integer at which every band's overrun reaches the next band's
denominator (S: 400 ≥ 250; M: 1000 = L), so a run past it has built work the frozen complexity
would have sized as a larger band. Both audited overruns exceed it. It is not spellcraft's 3x
design gate: that gate divides design-document lines, a different quantity (#542 owns its
ratios).

**Return.** On firing, forge stops before the review or result step and returns to the caller:
measured size, denominator, displayed ratio, and a split proposal — the built changes grouped
into independently shippable units, each naming its plan tasks or files and the completion
criteria it serves, and which unit this issue keeps. Forge removes no lines and resizes
nothing.

**Decide.** The caller applies the charter's `interaction` value:

- `interactive` — the caller's SCOPE CHECKPOINT asks the operator: continue as one PR, or split.
  Continue: the caller records the decision in `WORK:SCOPE` provenance and resumes forge at the
  stopped point, passing the decision. Split: the caller re-freezes the narrowed scope and
  starts a new design cycle under forge's existing scope-expansion rule.
- `unattended` — the caller posts a `WORK:TRAJECTORY` carrying the measured size, ratio and
  split candidate, then resumes forge as one unit. Parking would discard a finished build for
  a decision the operator still makes at merge hand-off, the same reasoning quest applies to an
  unattended `split` decompose verdict.

A resumed forge that carries a recorded decision does not re-measure in that design cycle.

**Caller sync.** `$quest` step 5 passes the denominator and `interaction` to forge in both
design lanes and applies the decide rule above. One sentence; #540 is editing the same file.

**ADR.** [0103](../../adr/0103-forge-build-overrun-checkpoint.md) records the threshold, the
unattended branch and the rejected alternatives.

## Failure model

1. **Actors and deployments**
   - a model running `$forge` under `$quest`, interactive or under `$campaign`
   - the operator answering a SCOPE CHECKPOINT
2. **Invariants and assets at stake**
   - #304's rule: no line reduction or consolidation to satisfy a number
   - the fixed denominator is never resized
   - an interactive run does not continue past a fired check without the operator's decision
3. **Accepted failure classes**
   - growth after forge's measurement (final review fixes, `$trial-loop`) goes unmeasured:
     review-driven growth handling is an approved exclusion
   - a mechanical change (rename, generated file) can trip the threshold; the cost is one
     operator question, which "continue" answers
   - binary changes count 0: rare here and named in the report
4. **Covered elsewhere**
   - spellcraft design-size ratio thresholds — #542
   - scope expansion outside the frozen charter — forge's existing SCOPE CHECKPOINT rule

## Success

1. forge's discrepancy section states the measurement, its timing, `4 × denominator`, the
   grounding, the returned fields, and the interactive and unattended outcomes.
2. The section keeps #304's prohibition and states that the check reduces no lines.
3. quest step 5 passes the denominator and `interaction` to forge in both design lanes.
4. `.claude-plugin/plugin.json` is `7.20.0`; `just verify` and `just plugin-check` pass.
