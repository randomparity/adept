# 0115 Scope standing grants to campaign base repairs

## Status

Accepted (2026-12-10)

## Context

Issue #581 records a campaign that waited overnight for authority to file a base repair.
A plan-time decision can cover a later failure whose exact draft is unknown.

## Decision

Offer a separate filing-and-enqueue grant at first plan confirmation. Bind explicit consent to
the campaign, repository, base branch and cause-only scope in the private manifest. Apply it
only to a failure reproduced on the current base tip during the run. This refines when
confirmation is obtained under [ADR 0008](0008-bound-campaign-follow-up-growth.md) for
that repair. Existing deduplication, scope and landing gates continue to apply.

## Consequences

A new issue can be filed before its implementation scope is approved. Cases lacking current
evidence or requiring a wider action use the existing question.

## Considered & rejected

- Ask only at discovery. verified: #581 records an overnight wait at the step 7 decision.
- Infer consent from fix-row approval or protected-base policy. judgment: those decisions
  cover different actions and give the operator no separate choice about a new issue.
