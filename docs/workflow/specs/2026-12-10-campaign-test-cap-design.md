# Size campaign guardrails and isolate their temporary files

## Global constraints

Issue #580 implements #576 R4 in the campaign orchestrator. Keep existing worker limits,
serial landing, dependency and merge checks. Attunement owns observations. No host remediation.

## Contract

At each initial or replacement dispatch and each refill, probe candidates on the actual
execution host. Use the installed detector with TMPDIR set to the exact candidate root.
Consider the effective temp parent and an existing writable external worktree parent,
in that order. Never create a worker directory inside a checkout. Use the first verified
non-tmpfs disk-backed candidate with more than 262,144 free inodes and at least 1 GiB free.
Exclusive creation must succeed. On failure try the remaining candidate, then degrade;
hold if the default cannot create a temporary file. A fresh private directory on that
filesystem belongs to exactly one dispatch attempt.

The test-run cap is the minimum of the worker cap and four per-run budgets: two logical
CPUs, two GiB memory, one GiB free temp space, and 262,144 free inodes. Floor divisions;
a positive sub-budget CPU or memory count admits one. An unknown capacity field limits
the result to one. A readable zero resource count holds admission. When no candidate
qualifies use the effective default temp directory with a ceiling of one; known zero free
bytes or inodes there holds admission until a later observation. No fallback path is owned.

Reserve one potential full run per dispatched quest until its observed end and completion of every
command using it, including independently outstanding commands and uncertain dispatches. Nested operations under a reservation run full local suites sequentially. An
orchestrator operation that may invoke a full local guardrail also needs a reservation before
it starts. A lower cap drains existing work without interrupting it. Record the applied formula, its constants and fallback/hold rule, probe inputs,
choice, cap, held owners, physical parent and child paths and original filesystem identities in existing private manifest notes before dispatch. Deliver the
exact TMPDIR to command environments including setup, baselines, tests and managed push
hooks. Remote workers require facts and environment from the host that executes those commands.

## Failure model

A recent green baseline says nothing about current free space. A worker report, green PR,
clean checkout, or silent worker supplies no ownership release. On resume retain uncertain
reservations. Before removing an allocated directory verify the exact attempt, observed end,
parent and original directory identity. Leave replacements, symlinks and unverifiable paths
alone. Collision-resistant exclusive creation and owner-only permissions keep attempts apart.
Partial allocation or dispatch may leave temporary files; record their disposition. A fallback
directory is shared and is never a cleanup target. Operating-system free counts are snapshots.

## Trust boundaries

Use the campaign’s private manifest and an operator-owned parent or sticky system temp
parent that protects the allocation from other users. Treat a reported path as data.
Store parent/child device and inode at allocation and check against those saved facts
before disposal on the owning host. Defer if safe containment, ownership, mount boundaries
or identity are uncertain. Do not follow symlinks or remove shared roots. Same-account
hostile modification during cleanup is outside this cooperative worker model.

## Validation

Replay live admission, two workers sharing a filesystem, a downward cap change, an exhausted
default and fallback on unknown filesystem data. Verify an actual child command inherits the
private path. At row cleanup exercise retained, released, replaced and shared paths. Capture
the applied rule, inputs and outcomes in docs/workflow/evals/2026-12-10-campaign-test-cap.md.
Include allocation failure, a surviving child command and a replacement after resume.
