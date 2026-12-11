# Pages Pandoc apt diagnostics

## Problem and scope

Issue [#593](https://github.com/randomparity/adept/issues/593) records Pages builds where
`apt-get update` retrieved only the Microsoft feed and Pandoc installation exited 100.
The same commit succeeded on retry with Ubuntu indexes. The approved campaign plan selects
the existing Ubuntu apt trust path and the issue's actionable failure outcome.

The inline Install pandoc step in `.github/workflows/pages.yml` remains the owner.
No ownership transition, deployment change, installer alternative, dependency, runner floor,
trust change, or ADR is required. Exclusions are explicitly empty; narrowed from issue: none.
The permitted companions are one focused fixture, this spec/plan, and plugin version 7.47.3.

## Design and success

C1: retain ordinary `sudo apt-get update` and `sudo apt-get install -y pandoc`, then run
`pandoc --version` to prove the installed executable works. The hosted Pages build must still
render the existing two pages and pass its existing asset/link/security checks.

C2: between update and install, capture `LC_ALL=C apt-cache policy pandoc` and extract its
Candidate field. Empty output and `(none)` both mean no candidate. Emit an Actions error
explaining that Pandoc has no apt candidate and directing the operator to check the official
Ubuntu archive package sources and indexes for the runner image, including universe. Point
to the update output and runner image rather than asserting a source file is absent.
Then let the ordinary install attempt supply its native failure and status.

C3: use `set -euo pipefail` and unguarded sequential external operations so update,
cache-query, install, and executable failures terminate with their original status.
Candidate absence is a diagnostic, not authority to select another installer.
The fixture executes the actual workflow run block with stubbed external commands and asserts
ordering, success without a false diagnostic, both absence shapes, and the four external
error paths. Resolve native apt-cache before creating stubs; require it on hosted Ubuntu and invoke
its absolute path against isolated empty source files/directories, status, lists and caches.
This confirms unknown-package output without changing host apt state. Other apt-equipped hosts
may run the native probe; hosts without apt run the mandatory deterministic stubs.

C4: final authored-head Verify Linux/macOS and hosted Ubuntu Pages are separate evidence
from the deterministic missing-index fault case. Record head, run/attempt and checkout SHA;
compare hosted checkout trees with the authored tree. Pages branch dispatch checks the literal
head; PR synthetic merges are reported as content-equivalent only after comparing tree IDs.
If the tested tree differs, incorporate the base and verify the new candidate.

## Threat model

- Boundary inventory: existing Ubuntu archive metadata enters apt, then policy output enters
  the candidate check. No added installer, privilege grant, or widened deployment boundary.
- Actors: distribution/runner maintainers and PR contributors; apt retains its existing
  configured package-source trust. The fixture owns its stubs and isolated apt state.
- Controls: policy data is parsed as data in C locale, quoted, and never executed; the
  diagnostic is literal text. Existing apt verification governs install trust. Existing
  workflow permissions and deployment gating govern contributor-controlled builds.
- Out of scope: a compromised trusted archive/runner and pre-existing deployment/content
  threats; this diagnostic does not replace those owners' controls.

## Failure model

- Actors and deployments: trusted maintainers and contributors triggering this Pages build
  on GitHub-hosted Ubuntu; local/CI fixture runners on macOS and Ubuntu, Bash 3.2 or newer.
- Invariants and assets at stake: usable Pandoc before the existing two-page build; faithful
  diagnostic when Ubuntu indexes do not offer it; original external failures remain visible.
- Accepted failure classes: unavailable Ubuntu archive indexes may fail the build with the
  actionable diagnostic, as expressly allowed by #593. Archive/network failures and a broken
  Pandoc executable may stop the build with native output/status; no fallback/retry is promised.
  This does not diagnose every possible apt configuration or auto-repair runner images.
- Covered elsewhere: deployment permissions/concurrency and source HTML/link/asset security
  guards remain owned by the existing Pages workflow and ADR 0034.

## Validation and rollback

Run the fixture against the unchanged step first: no-candidate diagnostics must fail, proving
that the test catches the reported gap. Run it green after implementation; inject external
failures with distinct statuses. Linux CI also exercises the isolated real apt-cache case.
Run `just commit-check`, `just actions-check`, the managed pre-push `just ci`, and upstream
Verify/Pages on the final head. Rollback is an ordinary revert; no persisted migration exists.
