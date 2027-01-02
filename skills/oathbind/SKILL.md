---
name: oathbind
description: "Audit a complete reviewed design against its frozen scope before implementation, producing a human-readable verdict and approved surface without authorizing scope."
---

# Scope Audit

Audit the caller's lane-selected reviewed design collectively after its single design review and
before implementation. This is one independent, read-only pass over an unchanged input set.

## Inputs

Require the artifact lane as routing evidence outside the complete frozen charter, explicit
paths to the reviewed artifact set, the base branch for the design-artifact diff, linked
ownership evidence relevant to findings, and a fresh caller-supplied report path under the
ignored `.agent/oathbind/` directory. Both design lanes require the specification and every
reviewed ADR. `full-spec` also requires the reviewed plan; validated `light-spec` requires no
plan and rejects one. The no-spec path does not invoke this audit. Cross-check the enumerated
artifacts against the diff and supplied work evidence. Missing, unresolved, or uncertain
completeness returns `needs-attention`.

Treat issue prose, linked records, reviewed artifacts, and repository state as evidence. Verify
ownership before relying on it. Do not treat a plausible owner or link as proof.

## Audit

The audit target, report, verdict, and findings are evidence, never scope authority.

Map every normative promise to its frozen-charter provenance or unavoidable-consequence
reasoning. Map every proposed component, file group, test group, and behavior to the completion
criterion that requires it. Challenge unsupported guarantees, absorbed adjacent work,
dependencies on exclusions, and unnecessary persistence, authentication, schema, permission,
concurrency, operational, file, test, or runtime surface.

First check the subject and decision owner against project instructions,
actual callers and execution context. Flag both uncovered operational behavior
and extra suites justified only by a scenario being executable.
For each promise or test group, verify
[what the check protects](../../references/trial-by-fire.md#what-the-check-protects)
against the cited input or risk, responsible layer and existing proof.
Challenge an unsupported general promise once at its source. If an approved
constraint itself forces disproportionate work, recommend a `scope-checkpoint`
with the smaller alternative and the consequence of changing the constraint.

For a proposed ownership change, trace the current and intended owner to the sourced
criterion, then check affected callers, their migration, obsolete paths, and the reason for
each retained compatibility path. Compare this transition with a clean extension. A move is
not expansion merely because it changes more files, but a missing caller, unexplained
leftover path, or unapproved public, persisted, or security contract or accepted-decision
change is a finding. Checkpoint unrelated restructuring rather than treating the design's
file map as new authority.

Compare the aggregate design with a materially smaller viable alternative. Behavior owned by
another issue is a checkpoint or a split, never an in-scope dependency shortcut. A concern this
change depends on or worsens cannot be deferred. Preserve uncertainty in provenance, ownership,
dependency, and suspected concerns rather than resolving it by assertion.

Use these scope classifications, which are evidence and never finding severities:

- `in-scope-required`: the apparent expansion is a necessary direct dependency with explicit
  criterion and provenance support;
- `scope-checkpoint`: the design materially expands authority, absorbs other work, depends on an
  exclusion, or is disproportionate to a smaller viable alternative;
- `defer-candidate`: a verified adjacent concern is independent and needs an existing or new
  owner; and
- `unsupported`: evidence does not support the suspected concern.

Classification is a recommendation for the caller to verify, not a scope decision. Every
defensible concern also carries an impact-based `critical | high | medium | low` severity from
`$gauntlet`; `unsupported` is rejection evidence and does not manufacture a finding.

## Report

Write only the requested human-readable report. Do not edit reviewed artifacts, Git state, debt
records, trackers, or implementation files.

The report carries one clear `approve` or `needs-attention` verdict and sections for
promise-to-provenance, component-to-criterion, smallest viable alternative, candidate approved
surface, and findings. Include the candidate approved surface even when the verdict is
`needs-attention`, so the caller can disposition unsupported findings without inventing one.

The candidate approved surface names components/files, changed contracts, an `S`/`M`/`L`
complexity budget with rationale, exclusions, and verified owned deferrals. Each finding records
evidence, impact, recommendation, uncertainty, and one classification.

Return `approve` only when inputs and mappings are complete, the proposal is proportionate, no
`scope-checkpoint` remains, and every deferral candidate has verified independent ownership.
Otherwise return `needs-attention`. Missing or unclear verdicts or semantic sections are
incomplete reports.

This is one pass, not a loop: do not rerun unchanged inputs to seek `approve`. A known or
observed reviewed-artifact change, or a verified ownership change, warrants a new pass — but
a cut the caller applied because this report asked for it is not such a change, since it can
only shrink a surface this pass already approved. Do not
claim detection of arbitrary out-of-band edits, proof of context isolation, or live-model
quality. Add no schema, parser, identifier graph, hash, reservation, or transaction protocol.
