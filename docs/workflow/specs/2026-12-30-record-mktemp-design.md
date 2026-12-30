# Isolate the late mktemp failure in record tests

## Problem and decision

In #673, parallel runs can reset or advance each other’s counter under `TMPDIR`.
That can skip the intended per-section check and make developers repeat verification.

Keep one bit of state beside the case’s own `mktemp` stub in `$d.bin`. A numeric
counter there would also isolate runs, but only the first call matters. The stub
checks a quoted path derived from its own invocation name at runtime. It creates
the marker before delegating once to real `mktemp`, failing if creation fails.
Later calls report the existing injected failure. Remove both shared deletions.
The scratch owner already handles retention and cleanup. No caller changes or exclusions.

## Global Constraints

Use Bash 3.2 on macOS and compatible Bash on Linux. Keep both copies executable
and byte-identical. Add no dependency. Apply the ADR 0022 patch bump to 8.6.3.

## Failure model

- Actors and deployments — local developers and CI running independent scratch trees.
- Invariants and assets — one real call per late case, subsequent failures, specific
  per-section E-TMPFILE evidence and untouched files outside the fixture.
- Accepted failure classes — sharing an explicit scratch tree cannot isolate even
  the fixture repositories. Callers supplying scratch must use distinct fresh trees.
- Covered elsewhere — `just records` checks parity and modes. The suite tests scratch cleanup.

## Threat model

- Boundaries — existing PATH lookup invokes a generated stub. No added or widened boundary.
- Actors — trust the runner, toolchain and private scratch. Other runs can share TMPDIR.
- Control — use the quoted stub path as data. The old shared path is never accessed.
- Outside scope — a writer inside private scratch can already replace the stub.

## Success

Run both copies concurrently under one temporary root. Each must exit zero with
220 passes, including the late failure and its per-section assertion. Verify a sentinel
at the old counter survives. This catches deletion even when the runs happen to pass.
