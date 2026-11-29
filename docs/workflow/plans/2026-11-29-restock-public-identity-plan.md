# Restock public identity preflight implementation — #516

Expected implementation size: 80–130 changed lines (M). The estimate covers 30–45 instruction
lines, 30–60 synthetic fixture lines and 15–20 evaluation-result lines and one manifest version
line; design artifacts are excluded. M reflects the identity/publication/restart hazards, not the
amount of prose. Fixed design denominator: 250, from scope q516-b124037d.

One Cast unit: the prose changes and synthetic demonstrations are tightly coupled. Base branch:
main. Work only in the assigned external feature worktree, represented as `$WORK`.

## Task 1: Put validation before the expensive baseline

Files: `skills/restock/SKILL.md`, `tests/fixtures/restock/first-annotation-*.md`,
`tests/fixtures/restock/restart.json`, `.claude-plugin/plugin.json`,
`docs/workflow/evals/2026-11-29-restock-public-identity.md`.

Interfaces: consume the existing manifest `run_token`, read-only PR metadata, bundled
`"<plugin-root>/skills/quest/scripts/check-public-safety" FILE`, and target-required public-body
commands from attunement. The existing PR tracking contract consumes the unchanged run reference.
No new helper, parser, manifest version, caller migration, compatibility path or ownership
transition.

Verification inventory:

- Mode: task-test-not-applicable. The changed contract is agent-executed ordering, immutable
  correlation and scanner attribution. No executable consumer validates this prose or the
  illustrative fixture schema; a wording assertion would violate repository anatomy rule 4.
  Demonstrate the intended path using the spec’s independently executed bounded agent cases,
  recorded stub-tool traces, real scanner calls and manifest/annotation readback.
- Mode: task-test-not-applicable. The version field uses the existing version gate; no new
  validation rule is introduced. `just version-check` and final CI cover its existing structure.

Steps:

1. Clarify that the manifest's run token is a non-secret, immutable run reference. Generate it
   once, distinguish it from eligible inspected manifests and retain prior tokens only for their
   own reconciliation. New allocations, workers, reports and terminal handoffs use their new
   manifest token. A rejection does not authorize automatic token rewriting or scanner changes.
2. Include `headRefOid` in read-only PR discovery. After categorization, build complete pending
   run-start bodies using observed repository, PR, token, head and transition. Resolve
   `<plugin-root>` from the installed skill location (two directories above its directory); invoke
   its bundled checker by absolute path and target-required checkers in their declared target
   context before Phase 1c. Treat findings, missing required scanners and faults as stops; retain
   detailed evidence privately.
3. Keep the capability transaction at publication. Always rebuild and scan the actual first
   restock run-start body immediately before its publication, including identical bytes. Preserve
   Phase 0 and return-to-town publisher ownership/checks; no early check grants label, comment or
   merge authority.
4. Add two accepted readable run-reference annotation fixtures, plus an interrupted
   pending/applied fixture whose manifest preserves the first run reference. These are inputs, not
   a new parser or a universal safe identifier format. UUID/credential probes remain private.
5. Replay both ordinary fixtures with both real checkers and require exit 0 for each. Record
   private invocations/parameters and statuses. Expect private UUID rejection by the target
   checker and acceptance by the bundled checker. Credential probes remain private:
   provider-shaped input must be rejected by both; a generic credential-shaped field remains
   rejected by the target. Read back the interruption data: with the intended new label present
   and applied absent, append the matching applied reference; with the old label present, terminal
   interruption retains that same reference. Neither may consume the second run's reference.
   Execute the spec's independently dispatched bounded cases A–H with a private stub-tool adapter;
   check attempted calls, order, identity and per-case one-attempt/twelve-call/120-second limits.
   Include both missing/faulting and privacy/permission variants. Record only public-safe results
   in the evaluation artifact; retain raw traces and rejected probes privately.
6. Review the diff, set plugin version 7.14.1, run `just commit-check`, `just shape-check` and
   `just version-check` (expect exit 0), then commit the logical instruction/fixture change. Run
   branch review, security review and simplification before the managed pre-push full gate.

Acceptance: the design's five success criteria are evidenced with separate historical/current
scanner attribution and offline demonstrations. Evaluation demonstrates the named adapter
deployment, not general agent compliance. No baseline workload, live PR mutation or target source
edit is part of verification. Rollback is a normal revert; retain private incident evidence.

## Disclosures

No deferrals, follow-up candidates, rejected findings or outstanding notes. Design review notes
were accepted and fixed: installed lookup, accepted-case expectations, first-publication closure,
bounded agent evaluation and separate prior/new startup identity. Accepted residuals: global
uniqueness outside inspected manifests and rejection of a later changed body.
