# Quest phase evidence

Issue: #513. Scope: q513-22c0eb6b. Full-spec; complexity M; fixed denominator 250.

## Problem

A valid-looking handshake can name an unreviewed head and omit forge or delivery.
Existing private forge handoffs and helper publication do not prove those phases at the merge gate.

## Scope

Use the existing quest, forge ledger, delivery, publication, handoff and merge-gate owners.
Retain bounded refresh recovery and the PR-only restock exception. No merge in this change.
The operator approved the exact empty exclusion/owner set through the campaign.
Assigned release 7.14.5 and optional ADR0093; no ADR index edit.

## Decision

Each authored candidate head proposed for handoff needs a completed branch review covering
its full SHA. An authored commit after that pass, including a documentation note fix, invalidates
coverage for the new candidate; intermediate commits need no separate review. The only derivative coverage is an established bounded base refresh:
a continuous chain of at most two actual two-parent merge commits, first parent the preceding
covered head and second parent the recorded captured base. Git merge-tree --write-tree must
independently prove the candidate tree is the clean merge of those parents; unavailable or
conflicted proof holds. Replacement objects are disabled for merging and proof; grafted or
shallow local history holds inheritance. Required hooks stay enabled. No authored regeneration commit or
ambiguous/conflicted completion inherits review. Existing trusted refresh ownership remains
required; git parent shape alone never grants permission to refresh or publish.

The existing WORK:REVIEW summary adds reviewed-head-sha, forge-evidence, delivery-evidence and
publication fields, plus scope-token: TOKEN matching the current canonical claim. Both heads must match for original publication. Forge evidence is the exact
mode-specific final-review ledger record and current forge-scope-token record, not an empty ledger. Delivery evidence is a completed
exact repository/PR/head delivery record written by deliver after its green exit. Branch review
coverage is recorded at the actual completed review head in the same private ledger. The helper
checks all three records before either preflight or publication, and checks the live PR head
before its comment write. They are phase attestations under the caller's authority, not
cryptographic proof of agent identity or an execution trace.

Handoff resolves the latest complete public WORK:REVIEW from a complete bounded comment read.
A shared parser validates the summary and exact original head, canonical issue token and PR
comment URL, then requires the author to equal the PR author or hold write/maintain/admin access.
Missing, stale, duplicate, malformed, untrusted, or unreadable evidence holds. Public comments
cannot grant themselves authority. No fallback to an older good record after an invalid latest
complete one. A public helper-publication discriminator identifies the required producer route;
trusted-principal fabrication is an accepted residual, never described as cryptographic proof.

The helper owns review-comment-url and review-refresh lines in the handshake. Operator reply
"DECISION: approve that CLI option" authorizes optional --refresh-context PATH on publish-handoff,
consuming the existing private refresh-merge-v1 packet. Only that input selects derivative coverage.
Validate its existing schema, private modes, canonical destination, physical worktree/branch,
current head and active pushed/derive-pending phase. Require the original trusted handshake,
its exact review URL and same scope token. Derive links from the packet, never narrative notes;
check continuity, exact two-parent objects and final head before composing public lineage.
Both consumers share the existing context schema. A context authorizes no new refresh or merge.
The shared read/validation path is also used by refresh-merge and specified by the merge gate.
Ordinary notes cannot exempt an authored note fix. A distinct newly authorized full quest may publish a current exact-head review that supersedes
old refresh lineage. A changed head after publication ends the current scope at a hold for operator
reconciliation: never recreate disposed required-mode review inputs or replay that publication.
A new scope token, canonical claim transition and explicit existing-branch reuse authority are
required before the new full quest creates fresh forge, branch-review and delivery evidence. Verified-publication resume rechecks the same live public evidence before
handoff and does not regenerate disposed private review inputs.

## Success

1. Ordinary publication and handshake succeed with matching forge, review and delivery evidence.
2. Every missing or mismatched phase record and every unreviewed authored head is refused.
3. Cold resume checks the stored public record and exact live head, including trusted author.
4. Base-only refresh inherits coverage through verified continuous lineage; authored regeneration,
   extra parents, missing objects, discontinuity and stale endpoint hold before handshake/merge.
5. The merge gate and campaign require public coverage and phase evidence for their bound SHA.

## Failure model

Deployment: same-repository issue-backed quest/campaign workflows on GitHub, Bash3.2+ BSD/GNU.
Enforce: accidental skipped phases, manual publication, stale records, arbitrary public commenters,
partial/malformed GitHub reads and authored content after review, including cold resume and refresh.
A full100-record page requires a further numbered read within the existing bounds; missing Link
continuation cannot expose an older review. Body byte checks retain supported jq1.6 behavior.
Accept: dishonest writes by the same trusted OS/GitHub principal; phase records cannot authenticate
agent execution. Non-atomic read/write intervals remain bounded by exact-head merge and rereads.
Outside: PR-only restock has no quest forge/review requirement and keeps its own evaluated-head gate.

## Validation

Executable fixtures use real git objects and stub GitHub boundaries. Add red tests for absent or
stale review/forge/delivery records, same-head different scope, duplicate/malformed summary, trusted-author denial and read
failure; positive ordinary and cold-public-evidence cases; actual base-only merge lineage and
authored/regenerated descendants. No automated prose assertions. A fresh instruction evaluator
walks ordinary, verified resume, note-fix and refresh reader paths, checking observable routes.
Run affected suites and just commit-check, then managed pre-push full just ci and independent CI.
