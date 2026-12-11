# Deliver titles follow listed behavior changes

## Problem

Issue #563 identifies a gap between Forge's behavior-change commit types and
Deliver's PR titles. Deliver lists behavior changes but does not relate them to
the repository's title type definitions, including after a body edit.

## Scope

Extend Deliver step 2 beside its existing `## Behavior changes` instructions.
When that section lists a change, choose the repository's title type for that
change. A type such as `refactor` or `style` is excluded when the repository's
own convention defines it as excluding behavior change. Repositories without a
typed-title convention keep their existing behavior.

Keep the section and title consistent when `pr-edit` introduces or changes a
listed behavior change. The helper remains body-only; a necessary title edit
uses the existing separately claim-verified metadata path. Deliver owns this
rule; Forge's commit guidance remains unchanged. No caller migration or obsolete
path removal is necessary.

A paragraph beside the section is the smallest coherent extension. Duplicating
it at creation and editing sites invites drift. An automated title gate or a
new helper interface exceeds the issue's prose-only approach. No new decision
meets both ADR conditions: the requested existing-owner extension has no viable
in-scope alternative future contract. Reserved ADR 0118 remains consumed unused.

## Success

- A PR listing behavior changes receives an appropriate type under the target
  repository's own typed-title definitions (#563 Expected 1 and 2).
- A body edit introducing or changing those listed changes preserves title
  consistency through the existing metadata path (#563 Expected 3).
- An untyped repository receives no new title convention (#563 Expected 2).

## Global Constraints

- Prose-only change to `skills/deliver/SKILL.md`; no executable prose assertions.
- Preserve the body-only helper interface, tracking, and CI behavior.
- Reserve `.claude-plugin/plugin.json=7.48.0`; no migration or ADR index edit.
- Bash 3.2 remains the floor; verification covers Linux and macOS through CI.

## Failure model

- Actors and deployments: Deliver agents creating or updating PRs in typed and
  untyped repositories; authenticated issue-backed and standalone delivery.
- Invariants and assets at stake: public title semantics agree with listed
  behavior under the repository's definitions; claim checks remain in force.
- Accepted failure classes: model noncompliance remains possible with prose
  guidance; bounded behavioral evaluation and independent review supply evidence.
- Covered elsewhere: behavior-section accuracy and issue binding stay owned by
  existing Deliver guidance, including stopping and reporting a completed body
  write with title correction outstanding if its separate claim check refuses
  the write (ADR 0077); repository structural checks stay owned by `just`.

## Validation

The changed contracts are instructional judgments, with no executable consumer
that decides whether a title's meaning matches a repository-specific convention.
Use `task-test-not-applicable` for the title-selection and edit-path contracts;
a Markdown search or snapshot would assert wording rather than behavior.

A fresh evaluator reads the candidate instruction and traces controlled inputs:
(1) conventional typed refactor title plus listed new capability; (2) compatible
feat title; (3) body-only edit adding a behavior change to a refactor PR;
(4) repository explicitly permitting behavior-changing refactor titles;
(5) untyped repository; (6) section `none`; (7) issue-free edit replacing
only listed defect corrections with a new capability in a repository defining
fix for defects and feat for capabilities, expecting fix to become feat.
Case 3 also traces a successful body write followed by a foreign claim at title
correction: stop and report the completed body write and outstanding title. Observe
chosen title, convention source, and edit route. Forbidden traits: hard-coded
ban overriding local definitions, invented typed convention, helper interface
change, missing issue-backed claim verification, or unnecessary title rewrite.
These portable scenarios are review evidence, never a repository prose gate.

AI surface: the delivery agent consumes repository convention, diff and section,
and produces a title or metadata-edit plan. Allowed sources are those existing
inputs; it must preserve local type meanings and claim boundaries. With no typed
convention it uses existing title behavior. One bounded fresh evaluation is the
normal cost; one confirmation after an evidence-backed correction is the cap.
Success is the observable route in the controlled scenarios, inspected by the
author against this sourced contract; no numerical model-quality claim is made.
