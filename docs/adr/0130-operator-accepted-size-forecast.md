# 0130 An operator can accept a reviewed size forecast, and forge rechecks it at every build

## Status

Accepted (2026-12-29)

Amends [0103](0103-forge-build-overrun-checkpoint.md) by one note in its Status section.

## Context

0103 stops an interactive build above four times the fixed design denominator, and the answer binds one
exact range. A plan can forecast more than that from the start. Forge then asks although the build is inside
the reviewed forecast, and asks again at each new range (#640). The question no longer tells the operator which
growth was not planned.

## Decision

1. Forge reports three figures apart for every measured build: the fixed reference with its stop line, the
   forecast reviewed before the build, and the actual size. Lines above the forecast's upper bound are
   unexpected growth.
2. An interactive run asks before the build when the forecast's upper bound is above the stop line. The
   operator can accept the forecast, split, or build without accepting. They can also accept it when forge stops.
3. An acceptance is the operator's explicit answer about that forecast. `WORK:SCOPE` records it with the URL of
   the scope it was asked under, the complexity, hazards and the blob of each design file.
4. Above the stop line, forge goes on without a question only when the acceptance exists, scope, risk and
   design are as recorded, the checks and reviews forge requires up to that commit are done and passed, and
   the size is within the upper bound. The record counts only when the account that holds the claim posted it,
   because anyone can comment on a public issue. It checks all of this at each build. Otherwise 0103's stop applies
   and names the condition that failed.
5. An acceptance answers the size question only. Bands, the 4x multiple, unattended runs, and every other
   blocker and gate keep their rules.

## Consequences

- A planned large change costs one question before the build, when a split is cheapest.
- Any edit to a design file, even a typo, ends the acceptance. That costs one question and needs no judgment.
- A forecast that is wrong too often on the high side weakens the stop. The design review challenges its
  basis, and the operator sees all three figures.
- Growth past the forecast costs two questions: one at the stop, and one after the plan's estimate is
  corrected, because that changes the design.
- Growth after forge's measurement stays unmeasured, as in 0103.

## Considered & rejected

- **Let the reviewed forecast replace the denominator.** judgment: fit. The author of the plan would then
  set the limit that the plan is measured against.
- **Treat approval of the plan or scope as acceptance.** judgment: fit. The operator may not have looked at
  the size, and this authority must be theirs.
- **Let a continue answer cover every later build of the branch.** judgment: cost. Growth after the answer
  would never be shown.
- **Allow a margin above the forecast.** judgment: complexity. The range already carries the margin.
- **Do nothing.** verified: #640 reports nine size questions in three issues, seven of them for builds
  inside the forecast.
