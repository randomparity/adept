# 0090 Validate restock's public identity before baseline work

## Status

Accepted (2026-11-29)

## Context

Issue #516 traces a first-annotation stop to a locally generated run UUID and a target
Gitleaks `generic-api-key` match. Adept's bundled checker accepts that synthetic projection;
the annotation posting helper performs marker checks, not scanning. Restock's existing
manifest and restart tracking share one run reference, but validation follows baseline work.

## Decision

Keep the existing opaque run identity immutable across manifest, assignments and restart.
After read-only PR discovery, validate the complete first-annotation projection with the bundled
checker and any target-required public-body checker before baseline build/tests or the first PR
tracking mutation. Always revalidate the actual first restock run-start body immediately before publication;
an early pass grants no write authority. Phase 0 and return-to-town keep their publisher
responsibilities. Prior-run repair uses its original identity; new work uses its new manifest.
Treat findings, unavailable required checkers and scanner faults as stops. No automatic identity
rewriting, scanner exemption or tuning follows from a rejection.

## Consequences

A scanner collision stops cheaply, with private evidence identifying the actual checker.
Targets retain their scanner policy; there is no universally accepted identifier format.
A changed body or observed metadata needs a fresh check. Existing pending/applied reconciliation
and the first-annotation/label capability transaction retain their authority.

## Considered & rejected

- **Standardize on the historical shorter value.** verified: synthetic full-annotation replay
  through the target's unchanged `just check-pr-body`, Gitleaks 8.30.1, rejects both UUID and
  16-hex `run_token` values with `generic-api-key`; the shorter workaround is not portable.
- **Change scanners or exempt run identities.** judgment: exceeds the investigation's approved
  scope and weakens a boundary this producer does not own.
- **Keep only the publication-time check.** verified: current restock orders Phase 1c baseline
  before its PR tracking transaction; issue #516 records the resulting wasted baseline.
- **Ship a new identity generator.** judgment: a runtime helper and new format add machinery
  without establishing acceptance under a target's independently configured scanner.
