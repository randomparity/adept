# 0091 Allocate public Restock run references from UTC time and an ordinal

## Status

Accepted (2026-11-29)

## Context

Issue #520 reports that an unspecified fresh allocation produced three rejected annotations.
ADR 0090 governs preflight and immutability but leaves the first choice open.

## Decision

Use public UTC time at second precision and a decimal ordinal for fresh Restock identities.
Take the first free ordinal starting at one among the complete references compared with eligible
prior manifests inspected at startup. Preserve the selected opaque value through restart.

## Consequences

A reader can recognize when a reference was allocated. Matching observed references disambiguate
runs within the same second. Disjoint observations do not guarantee uniqueness. Any required
checker may reject an actual body and ADR 0090 still requires a stop.

## Considered & rejected

- **Leave allocation unspecified.** Verified: #520 records the resulting stop on three PRs.
- **Use only an increasing ordinal.** Judgment: after cleanup, unrelated later runs could
  repeatedly start with the same visible reference even on different days.
- **Add a persistent counter or allocator service.** Judgment: coordinating otherwise
  unobserved runs would exceed the requested uniqueness boundary and change persistence.
