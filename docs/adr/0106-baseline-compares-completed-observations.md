# 0106 Compare completed guardrail observations at one commit

## Status

Accepted (2026-12-09)

## Context

Issue #578 requires a comparison before dispatch. A failed setup reports nothing about the
guardrail. A process killed at its deadline can have the same exit status as a completed test.

## Decision

Attunement records the base commit with separate local and CI observations. A completed local
command supplies green or red. An unmet prerequisite or failed setup supplies not-run with a
reason. An expired guardrail deadline supplies timed-out. CI supplies green or red only from
conclusive matching guardrail workflow evidence for that commit. The four known pairs have
distinct classifications. An incomplete side yields unknown. Preserve the local observation
even when CI has no answer.

## Consequences

A local failure beside a green CI run is visible as host divergence. A missing failure tally
is recorded as unknown. Later consumers can inspect the evidence behind the comparison.

## Considered & rejected

- Infer local red from any nonzero invocation status. Issue #578 requires separation between a
  setup failure, a guardrail verdict and an expired deadline.
- Compare to the latest green build on the base branch. That build can represent different
  source from the local guardrail.
