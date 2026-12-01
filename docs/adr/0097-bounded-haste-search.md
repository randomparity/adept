# 0097 Bound Haste search using profile and ledger evidence

## Status

Accepted (2026-12-01)

## Context

Issue #530 requires original-workload localization, semantic duplicate rejection, budgeted
near-miss exploration and correct-and-faster reporting while retaining the verified best.

## Decision

Extend Haste's inline search loop. Profile before the first attempt and rank total-cost potential.
Summarize prior mechanisms and results before proposing an experiment; skip semantic duplicates
without debiting attempts. Permit recorded near-miss ancestry or combinations only within an
explicit exploration allocation from the existing agreement. Compare every result with verified
best and retain the existing measurement, integrity, correctness and rollback gates. Report
all evaluated attempts, duplicate skips and verified gains separately.

## Consequences

The operator and agent must distinguish proposal novelty from new wording and exploration parent
from accepted best. Skips cost reasoning but no evaluated attempt; failed evaluations still consume
allowance. No database, population, shipped runner or new persistent state is introduced.

## Considered & rejected

- **Keep the present search guidance.** judgment: insufficient to require the profile/ledger
  decisions and reporting requested by #530.
- **Strictly greedy ancestry.** judgment: excludes explicitly budgeted near-miss exploration that
  #530 asks to permit, though verified best remains the acceptance comparator.
- **Automated novelty database/evolution framework.** judgment: unnecessary machinery for the
  bounded instruction-only workflow and outside approved shipped-tool scope.
