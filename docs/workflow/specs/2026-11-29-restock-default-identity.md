# Default public identity for a Restock run

Issue #520 reports that three complete pending trajectories were rejected before baseline.
ADR 0090 established immutable identity, early validation and a local stop. Its accepted
ordinary fixture values demonstrate two examples but leave initial allocation unspecified.

## Allocation and ownership

For a fresh manifest, read the UTC time once at second precision. Use the public run reference
`run-YYYY-MM-DD-HH-MM-SS-N`, where N is the smallest positive decimal integer starting
at 1 that makes the complete string distinct from every eligible identity inspected at startup.
Keep these strings through reconciliation, including those whose manifests are later removed.
Compare exact strings so older opaque identifiers need no parser or migration. A frozen clock,
clock regression or a gap in the ordinals still permits allocation within this scope. Concurrent
runs with disjoint observations or identical time in separate scratchpads can reuse a reference.
The time describes allocation and supplies no authority.

Persist the chosen value in the existing version-1 manifest. On restart, repair pending work
with the persisted prior identity, including older spellings. New work uses its own manifest.
Scanner results never participate in allocation. Both early and publication-time checks,
failure stops, and worker/report bindings stay governed by ADR 0090. A failed required
checker retains the manifest and ends the run. No secret, hostname, clone path, branch,
or repository content contributes to the identifier.

## Failure model

- Actors and deployments — a Restock operator invokes the skill in its isolated scratchpad.
- Invariants and assets — every inspected eligible identity remains distinguishable from new
  work; a prior repair retains its own reference; denial ends the run before baseline or posting.
- Accepted failures — independent observations can collide, since this design has no shared
  allocator. A rejected public projection costs a stopped run under ADR 0090.
- Covered elsewhere — target public-safety owners govern rules and exemptions. The Restock
  operator owns live operations. KDIVE's maintainer owns command-line path quoting.

## Evidence and limits

A fresh-context consumer will apply the changed startup instructions offline. Supply fixed
UTC time, eligible prior identity data and complete synthetic PR metadata. First allocate with
no prior matches. Then allocate a fresh run in the same second with the first eligible identity
captured before cleanup and an eligible reference already occupying ordinal 3. Compare both manifest values with an independent expected ordinal and
check that each whole annotation passes the actual bundled and target checkers. Reload a prior
manifest and recover the original identity independently of the current clock. Include an
opaque legacy identity. Inject a synthetic credential into a separate complete body and require
exit 1 and a credential finding from each checker; observe retention of the original identity and a local stop before
either baseline or any public action. Reject an oracle that accepts duplicate allocations or
changes a persisted identity. Fixtures contain only ordinary public example values.

Run each case once with a single consumer attempt and one invocation per checker on each body,
against pinned inputs in an owned scratch directory. Stub live operations,
record the action sequence and compare it to the expected observations independently. Record
actual outcomes and checker versions in the evaluation. Scope excludes scanner policy and
exemptions, global uniqueness, target recipe quoting, live dependency evaluation and publication.
