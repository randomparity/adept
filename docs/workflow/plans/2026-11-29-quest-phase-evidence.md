# Quest phase evidence implementation

Spec: docs/workflow/specs/2026-11-29-quest-phase-evidence-design.md
Base: main. Issue #513, scope q513-22c0eb6b. Cast: one tightly coupled contract unit.
Expected implementation size: 1200–1400 changed lines (M) — finite reads, physical merge proof and portable recovery cases
The estimate includes recovery-route alignment, package prerequisites, scoped-history freshness,
public body structure, a scaled composite-deadline fixture, complete reserved ledger rows and
independent clean merge-tree checks including hook-generated content. Physical object proof also
disables replacement refs and holds grafted/shallow ancestry; reserved handshake duplicates
are counted by both original/current authority readers. Supported jq1.6 body parsing, conclusive
full-page continuation and terminal remote-readback cases are included. These dominate the shared implementation; the assessment's
250-line design denominator and complexity stay unchanged.

## Task 1: bind phases and final-head coverage

Modify skills/quest/scripts/publish-forge-review, skills/return-to-town/scripts/publish-handoff,
skills/return-to-town/scripts/refresh-merge; add a shared finite validation asset under
skills/quest-log/assets/; modify their tests/fixtures suites. Update skills/quest/SKILL.md,
skills/quest/publication.md, skills/quest/publication-recovery.md, skills/quest-log/SKILL.md,
skills/deliver/SKILL.md, skills/return-to-town/SKILL.md, skills/campaign/SKILL.md and
references/merge-gate.md. Bump .claude-plugin/plugin.json to assigned 7.14.5.

Interfaces: operator reply "DECISION: approve that CLI option" approves exactly optional
--refresh-context PATH on publish-handoff consuming the existing refresh-merge-v1 private packet.
Keep other helper CLIs. New public summary fields are single exact whole lines:
reviewed-head-sha: FULL_SHA, forge-evidence: complete, delivery-evidence: complete,
publication: publish-forge-review-v1, scope-token: TOKEN matching the caller claim. Existing
delivered-head-sha remains. The helper checks the token and emits it once in the summary. Private ledger adds
branch-review-complete: FULL_SHA and delivery-complete: OWNER/REPO#PR @ FULL_SHA.
Forge evidence consumes the existing exact Final review record for the supplied mode/reason
and forge-scope-token: TOKEN written only after a verified forge result.
Refresh-merge passes --refresh-context PATH to handoff preflight/publication. Share its existing
strict schema in skills/return-to-town/scripts/refresh-context.jq; validate packet privacy, bound
identity/physical worktree/branch/head, active phase and original trusted handshake. The helper
writes review-refresh: FROM BASE TO per packet lineage link and review-comment-url: EXACT_PR_COMMENT_URL;
ordinary narrative cannot supply either controlled field or select derivative coverage.
Shared summary parsing lives in skills/quest-log/assets/review-evidence.jq; common public
validation in skills/quest-log/assets/review-evidence.sh, with caller-owned bounded read callbacks. Shared validation takes bounded
captured public comments and git objects; callers own network bounds and write authority.

Verification:
- Mode: focused-test. Phase records, summary schema and live publication head: extend
  tests/fixtures/quest/publish-forge-review-test.sh; absent/stale evidence must refuse before post.
  Red command: just test publish-forge-review. Green: same command.
- Mode: focused-test. Public review trust, complete reads and final-head coverage: extend
  tests/fixtures/return-to-town/publish-handoff-test.sh; missing/stale/malformed/untrusted data and same-head previous-scope evidence
  must refuse before post; real base-only merge passes and authored descendant fails.
  Red and green command: just test publish-handoff.
- Mode: focused-test. Refresh inheritance: extend tests/fixtures/return-to-town/refresh-merge-test.sh;
  incomplete public evidence and authored regeneration refuse before derivative or merge.
  Red and green command: just test refresh-merge.
- Mode: task-test-not-applicable. Workflow instruction routing is human/agent interpretation,
  with no deterministic executable consumer for prose. Use one fresh bounded evaluator over
  ordinary publication, verified resume, refresh and post-review note fixes instead of grepping.

Steps: add focused failures and observe each expected failure; implement shared validation and
migrate all three callers; update lifecycle instructions and reserved release metadata; run
focused suites and just commit-check, review the diff, commit the logical implementation with
Forge-Dispatch: task-1.1. Record each red/green result in the private ledger, inspect all commits
for the dispatch stamp, run assembled affected suites, close Cast with its exact not-required
review record and strict quest handoff. Then independent trial-loop, security, dispel, deliver,
helper review publication and return-to-town. Every authored change after branch review returns
to review before publication. No external merge. Keep worktree/branch for the operator.

Rollback: retain private evidence on every hold; no retries after ambiguous publication. Unknown
lineage or authored regeneration after publication parks the current scope. Operator reconciliation
may authorize a distinct full quest with a fresh scope/claim and explicit existing-branch reuse;
that run obtains fresh forge, exact-head branch review and delivery evidence. Never reconstruct
disposed Party review inputs or replay the old publication. Evaluate this path from a verified
required-mode handoff whose review inputs were disposed, through the changed candidate head.
No deferrals or follow-up candidates at design creation.
