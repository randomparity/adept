# 0103 Return a build overrun above 4x the design denominator to the operator

## Status

Accepted (2026-12-04)

## Context

Issue #543: `$forge` classifies a built diff that exceeds the plan estimate and keeps
building, so no large overrun reaches the operator. A downstream campaign audit found an
M-sized issue (denominator 250) merged at +4,072/-546 lines, and a request of about ten lines
delivered at +512. #304 earlier removed reading the estimate as a ceiling because a run trimmed
lines to fit; that must not return. The fixed design denominator maps `S = 100`, `M = 250`,
`L = 1000` changed lines and is never resized.

## Decision

After the assembled-branch integration check, forge measures the branch's added plus deleted
lines against its fork point, every file included. Above `4 × denominator` it stops and returns
the measured size and a split proposal. An interactive run asks the operator at SCOPE
CHECKPOINT to continue as one PR or split. An unattended run records the overrun and split
candidate in `WORK:TRAJECTORY` and continues as one unit. The check never removes lines.

N = 4 is the smallest integer at which every band's overrun reaches the next band's
denominator (S: 400 ≥ 250; M: 1000 = L): past it, the frozen complexity under-sized the build
by at least one band.

## Consequences

- A fired check costs one operator question; a mechanical bulk change can trip it and is
  answered by "continue".
- Growth after the measurement — forge's final review fixes, `$trial-loop` — is not measured.
- Unattended overruns reach the operator only through the trajectory record and the PR.
- L-sized work has no larger band; 4x still marks a fourfold under-sizing there.

## Considered & rejected

- **N = 3, mirroring spellcraft's blocking design ratio.** judgment: that gate divides
  design-document lines, a different quantity, and at 3x an M build (750) still sits below L's
  denominator, so it fires on builds the band mapping would not call mis-sized.
- **Per-band thresholds at the next band's denominator (S 2.5x, M 4x).** judgment: two numbers
  where one integer already reaches every next band, and L has no next band to name.
- **Park the unattended run.** judgment: it discards a finished build for a decision the
  operator still makes at merge hand-off; quest already records and proceeds on an unattended
  `split` decompose verdict for the same reason.
- **Do nothing.** verified: issue #543's audit lists a 250-denominator PR merged at
  +4,072/-546 with no decision point.
- **Count production lines only.** judgment: needs a per-repository test classifier, and the
  denominator is defined in changed lines with no exclusion.
