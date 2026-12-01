# 0098 — Pin shfmt through uv

## Status

Accepted (2026-12-01)

## Context

Issue #534 records a formatter disagreement: CI shfmt 3.15.0 changes three hunks
that local 3.14.1 reverses. Setup only checked presence, and CI installed a
floating Homebrew package. The operator chose 3.14.1 via uv, already used by setup.

## Decision

Provision `shfmt-py==4.2.0` through `uv tool install`. Its executable reports
`v3.14.1`; accept the native distribution's `3.14.1` too. A shared guard checks the
selected executable before formatting and after setup. The recipe resolves one
external PATH file, passes that exact absolute path to the guard and invokes it
in both formatting passes. No formatter flags or shell source classification
change. CI provisions this pin before running gates.

## Consequences

An available formatter at a different version is repaired by setup. If inherited
PATH still selects another executable, setup fails with a PATH remedy instead of
claiming success. Updating the pin requires updating setup, CI and contract tests
together. Existing exact native installations need no replacement.

## Considered & rejected

- **Keep floating packages.** verified: #534's linked Ubuntu job at eda84d2 uses
  3.15.0 and rejects source accepted by 3.14.1; presence cannot establish agreement.
- **Install a Go toolchain or fetch platform release archives.** judgment: uv is an
  existing supported channel and the operator selected its exact package.
- **Always replace an exact native installation.** judgment: executable behavior
  and exact version satisfy the criterion without changing a working installation.
