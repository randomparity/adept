# 0103 Return a build overrun above 4x the design denominator to the operator

## Status

Accepted (2026-12-04)

> **Amended by [0130](0130-operator-accepted-size-forecast.md)**
(2026-12-29): an explicit operator decision can accept a reviewed forecast, and a build inside it
continues without the stop. The measurement, the 4x multiple and the unattended rule stand.

## Context

Issue #543: `$forge` classifies a built diff that exceeds the plan estimate and keeps
building, so no large overrun reaches the operator. A downstream campaign audit found an
M-sized issue (denominator 250) merged at +4,072/-546 lines and a request of about ten lines
delivered at +512, most of it from review-driven hardening. #304 earlier removed reading the
estimate as a ceiling because a run trimmed lines to fit; that must not return. The fixed design
denominator maps `S = 100`, `M = 250`, `L = 1000` changed lines and is never resized.

## Decision

Immediately before its result record — after Party's final-review fixes or Cast's integration
check — forge measures the branch's added plus deleted lines against
`merge-base HEAD origin/<BASE_BRANCH>`, tests included, spellcraft's design records excluded.
Above `4 × denominator` it records the stop in its ledger and returns the measured size and a
split proposal. An interactive run asks the operator at SCOPE CHECKPOINT to continue as one PR
or split; on split the operator names owning issues for the split-off units and a new design
cycle removes them whole. An unattended run records the overrun and split candidate in
`WORK:TRAJECTORY` and continues as one unit. The check never removes lines.

N = 4 is the smallest integer at which every band's measured size reaches the next band's
mapped denominator (S: 400 ≥ 250; M: 1000 = L).

## Consequences

- A fired check costs one operator question; a mechanical bulk change can trip it.
- `$trial-loop` growth after the measurement is not measured, so the audited cases are not
  shown to fire; the check bounds overruns present when forge finishes.
- An unattended policy-authorized merge can land a recorded overrun with no operator decision.
- L-sized work has no larger band; 4x still marks a fourfold overrun there.

## Considered & rejected

- **N = 3, mirroring spellcraft's blocking design ratio.** judgment: that gate divides
  design-document lines, a different quantity, and at 3x an M build (750) has not reached the
  next band's mapped denominator (1000).
- **Per-band thresholds at the next band's denominator (S 2.5x, M 4x).** judgment: two numbers
  where one integer already reaches every next band, and L has no next band to name.
- **Measure before Party's final review.** judgment: it would miss forge's own review-fix
  growth, which issue #543 names as the main source of overrun.
- **Park the unattended run.** judgment: issue #543 asks for a trajectory record when unattended,
  and parking discards a finished build that the record already exposes.
- **Do nothing.** verified: issue #543's audit lists a 250-denominator PR merged at
  +4,072/-546 with no decision point.
- **Count production lines only.** judgment: needs a per-repository test classifier, and the
  denominator is defined in changed lines with no exclusion.
