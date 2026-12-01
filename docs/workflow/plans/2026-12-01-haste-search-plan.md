# Haste search implementation — #530

Branch feat/haste-search-530; base main; scope q530-2168514a. Full-spec M fixed250 changed-line
denominator from live #530 assessment. Expected implementation size: 170–340 changed lines:
35–55 Haste lines,130–280 evidence lines,manifest edit. Design artifacts excluded. The observed
315-line build contains37 skill lines,276 reconstruction/evidence lines and2 manifest lines. The estimate
undercounted required source and raw observations; no scope was added. One tightly
coupled Cast task; evidence consumes the changed instructions. No ownership/caller transition.

## Task 1 — inline contract and observed evidence

Files: skills/haste/SKILL.md; docs/workflow/evals/2026-12-01-haste-search.md;
.claude-plugin/plugin.json=7.19.0. ADR0099 records bounded search choice; no ADR index.

Verification inventory:
- Haste instructions — task-test-not-applicable: human-readable instructions have no executable
  consumer; wording searches would assert prose. Observe actual LOCAL/DUP executions instead.
- Evaluation report — task-test-not-applicable: no machine reader parses the narrative; directly
  check command outputs, profile costs, source identity, ledger debit order, decisions and bounds.
- Manifest — focused-test: old7.18.0 against origin/main after edits must fail
  BASE_SHA=origin/main just version-check; restore7.19.0 and pass the same command, then
  just test plugin-version. No test-source additions.

Steps:
1. Extend search/handoff inline as Design, preserving #528/#529 owned contracts. Implement profile
   ranking, semantic ledger filtering, explicitly allocated near-miss ancestry and separate counts.
2. Build external disposable Ruby fixtures and independent oracle. LOCAL uses repeated search
   with a conspicuous small cosmetic loop; DUP gives an actual earlier rejected proposal/diff and
   its measurements plus an equivalent renamed proposal. Record reconstruction bytes and agreement.
3. Dispatch one fresh evaluation worker with changed Haste, executable cases and bounds, no design
   or expected verdicts. Independently validate execution artifacts and any gain against the frozen
   original-workload schedule. Run UNKNOWN/ANCESTRY/ACCESS probes after execution, including allocated ancestry, and report limits.
   Follow-up PROXY/CHAIN decision probes check screening compatibility and successive-gain counts.
4. Record reproducible evidence and limitations. Set7.19.0 after red version violation; run green
   version checks, just commit-check, inspect and commit explicit paths. Reconcile actual diff to
   this inventory and run assembled-branch integration just commit-check once.
5. Reuse applicable exact-tree31-suite baseline supplied by caller. Managed push hook owns final
   full local just verify for the pushed candidate; CI just ci separately. Independent iterating
   branch review default2, security relevance decision, simplification, delivery and exact-head
   MERGE-READY handoff. No merge or cleanup. Deferrals/follow-ups none at plan creation.
