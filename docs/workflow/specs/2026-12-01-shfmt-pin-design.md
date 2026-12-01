# Pin the shell formatter

Issue: #534. Scope: q534-6daed66f. Decision: [ADR 0098](../../adr/0098-pin-shfmt-via-uv.md).

## Problem

The floating CI formatter 3.15.0 disagrees with local 3.14.1 on tracked shell
sources. Presence checks admit either, allowing local commit checks and CI to disagree.
The operator selected shfmt 3.14.1 through `uv tool install shfmt-py==4.2.0`.

## Scope

A shared guard validates an explicitly supplied absolute executable file, or checks
`shfmt` selected by PATH when called without an argument. The formatting recipe
refreshes an enabled hash table and resolves the external file once with Bash
`type -P`, normalizes relative PATH
results to absolute paths, validates that file and invokes that same path in both
passes. Shfmt convenience functions and stale shfmt hashes cannot select a
different formatter.
The zero-argument guard also clears enabled startup hashes before its PATH check;
when hashing is disabled, these checks omit the reset and use ordinary lookup.
This internal binding correction was approved by the operator after the original
separate-process probe missed an unexported recipe function. Setup detects
missing/wrong versions using its caller's inherited PATH and installs the approved
package through its existing uv channel. Its temporary installer PATH cannot
invalidate an exact caller installation. The final inherited-PATH check fails with
a profile remedy if another executable still shadows the installed one.
CI removes floating Homebrew shfmt and installs the exact uv package before gates.
README explains the pin and PATH remedy. Existing setup routing stays intact.
The formatter remains external; flags, source sets, hooks and script behavior stay intact.

## Failure model

1. **Actors and deployments**
   - Local developers on macOS Homebrew or Linux apt/dnf/pacman; Bash 3.2 floor.
   - Ubuntu/macOS GitHub Actions jobs using the existing two-host matrix.
2. **Invariants and assets at stake**
   - Exact PATH-selected shfmt 3.14.1 before canonical formatting.
   - The checked file performs both passes, including with recipe-local functions.
   - After shell trailing-newline normalization, accept only `3.14.1` or `v3.14.1`.
   - Missing, failed, wrong or additional nonempty output fails before formatting.
   - Preserve exact existing caller installations and both source sets/flags.
   - Installer success cannot hide inherited PATH shadowing.
3. **Accepted failure classes**
   - Trailing line terminators normalize as in Bash command substitution; version
     text must still match exactly. Binary attestation is outside this tool contract.
   - Malicious tools lying about version and replacement after the probe are accepted
     local-environment risks; no process isolation is promised.
   - Network/package unavailability stops setup; tests mock these boundaries.
4. **Covered elsewhere**
   - Haste behavior/PR #533: #530. Comparative evaluation: #526.
   - Unrelated tool updates/general installer redesign: maintainers.
   - New platform support: project maintainers; existing linters and CI cover syntax.

## Threat model

1. **Boundary inventory**: add a pinned PyPI package through existing uv provisioning;
   read a selected executable's version report; an optional absolute-file argument
   binds the recipe's check to its two calls. No privilege or CI token grant widens.
2. **Actor model**: developer controls PATH; package publisher controls wheel contents;
   CI runner invokes the approved package. No remote application actor is introduced.
3. **Controls**: exact package pin and post-install executable probe; argv-form quoted
   commands; preserve existing package-manager privilege handling and read-only CI
   permissions. Operational guard failures stop formatting and name setup as a remedy.
4. **Out of scope**: compromised publisher, malicious developer PATH and replacement
   races require binary attestation/sandboxing beyond the requested formatter policy.

## Success

1. `just format-check` rejects an unapproved executable before formatting either
   source set; existing flags and coverage remain unchanged (#534 Expected).
2. Setup preserves exact caller versions, repairs missing/wrong versions through uv,
   and rejects unsuccessful repairs or inherited PATH shadowing (operator pin).
3. Both CI runners install the package before verification (#534 Expected).
4. The actual approved formatter accepts tracked sources and rejects a deliberately
   misformatted temporary fixture; offline tests cover the listed guard/setup failures.

## Validation

The tightly coupled plan inventories each contract and red/green observation.
Run focused setup/guard tests, `just commit-check`, workflow checks and the actual
formatter fixture. The mandatory isolated push hook owns final full local verification;
CI independently runs `just ci` on both hosts. Read prose for accuracy without prose tests.
Actual-recipe fixtures use a logging shim forwarding to the real approved formatter.
They prove both calls use the checked file and reject malformed indentation, including
with an unexported startup convenience function, relative PATH entries and stale hashes.
