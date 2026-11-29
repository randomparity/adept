# Restock next-action summaries (#515)

## Problem

Stopped and non-merged restock reports expose causes, but operators must infer the repair
sequence or resume condition from details. The summary should answer what comes next.

## Scope

Extend existing startup-stop and Phase 5b summary guidance in `skills/restock/SKILL.md`
as one Cast unit. Existing restock reporting remains the owner; no ownership transition,
caller migration, or obsolete path is needed. Add manual evaluations under
`docs/workflow/evals/` and bump `.claude-plugin/plugin.json` to assigned version 7.14.0.
Authority: issue #515 and frozen scope token q515-73b0eb1e.
Excluded by operator decision 'approve': authorization and evaluation changes (restock
maintainer); scanner and identifier investigation (#516). No ADR, migration, or index.

### Failure model

Within ordinary summary and startup-stop reports, a cause may lack a proven repair:
name the missing evidence or operator decision without inventing a fix. Shared causes
may be grouped only when evidence supports the same ordered repair. A startup stop
must not imply unevaluated PRs failed. Baseline reuse needs current evidence identity,
commands, environment, and passing deterministic results. Existing public-safe output
and authorization rules continue to govern what can be shown or executed.

## Success

For each unresolved cause, the summary identifies affected PRs and the next evidenced
action or operator decision. One ordered sequence may serve PRs with the same cause.
Before evaluation, a stop identifies unevaluated PRs (or unavailable discovery), the
resume prerequisite, and baseline verification needed before reuse. The summary alone
answers what comes next, including when only a decision or investigation is supported.
Reporting actions does not authorize filing issues, repairing code, or rerunning checks.

## Validation

- Summary/startup guidance: Mode: task-test-not-applicable. Human-readable instructions
  have no executable consumer; prose assertions would violate repository anatomy rule 4.
  Manually evaluate three synthetic sample summaries: separate follow-ups; two PRs sharing
  one ordered repair; startup failure before three PRs are evaluated. Judge affected PRs,
  evidence-bound next step, ordering, resume/baseline conditions, and preserved authority.
  Include an unknown-cause boundary; evaluate startup with known IDs and, separately,
  unavailable PR discovery.
- Version metadata: Mode: focused-test. Existing `scripts/check-plugin-version-test.sh`
  covers missing/invalid/non-increasing versions; expected red is the existing gate rejecting
  a non-increasing version with `BASE_SHA=origin/main just version-check` after other edits.
  Green: `BASE_SHA=origin/main just version-check` with assigned 7.14.0.
- Run `just commit-check` for assembled artifacts. The managed pre-push isolated `just ci`
  owns final full verification; CI runs Ubuntu and macOS independently.
