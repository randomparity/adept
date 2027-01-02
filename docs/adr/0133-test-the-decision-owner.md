# 0133 Test the behavior a script owns

## Status

Accepted (2027-01-01)

Clarifies [0054](0054-task-tests-follow-observable-contracts.md) for #680.

## Context

A Python program that operators use to update a controller needs tests. A Python
scenario that checks the update already *is* a test. Building a second controller
to exercise the scenario can leave the updater's actual refusal logic untested.

## Decision

Apply 0054 per decision. Establish the subject from project guidance, callers and
execution context. Resolve uncertainty with the operator. Test production and
operational decisions directly, including those embedded in a purported test.

Use a scenario as evidence about its subject. When only that evidence changes,
explain why there is no separate contract to test and verify the scenario itself
where safe. Preserve required red and green proof for the behavior under test,
independent observations and [0129](0129-agreement-between-observations-and-split-assumption.md)
refusals at the decision owner. Missing permission or equipment leaves a gap.

## Consequences

A mixed file can need both verification modes. Tracing its uses costs time up
front and may require clarification. It can spare a simulator while exposing
an operational decision that a directory rule would overlook.

## Considered & rejected

- **Keep the script rule unchanged.** verified: at `4fbc53f`,
  `skills/forge/SKILL.md:99–103` requires focused tests for changed script
  behavior without distinguishing evidence from its subject.
- **Exempt test directories.** judgment: poor fit for a utility called from a runbook.
- **Require a simulated service for each scenario.** judgment: duplicate maintenance
  for evidence that cannot establish what happened on the device.
