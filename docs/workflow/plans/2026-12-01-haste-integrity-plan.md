# Haste integrity implementation — #529

Goal: extend the existing inline Haste integrity and generalization contract and demonstrate its
two executable decisions. Branch feat/haste-integrity-529, base main, frozen scope q529-77353c4d.
Design denominator 250 changed lines (M), live #529 assessment. Expected implementation size:
140–240 changed lines (M): 35–55 skill lines, 100–180 evaluation lines and manifest edit; design
artifacts excluded. One tightly coupled Cast unit because the evidence consumes the changed skill.
No ADR is warranted; reserved optional0096 remains unused and the index stays untouched.

## Task 1 — contract and observed evidence

Files: skills/haste/SKILL.md; .claude-plugin/plugin.json=7.18.0;
docs/workflow/evals/2026-12-01-haste-integrity.md. Preserve #528 measurement behavior and #530's
owned search/reporting surface. No shipped executable, dependency or ownership transition.

Verification inventory:
- Inline Haste prose — task-test-not-applicable: no executable consumer parses the instruction
  contract; a sentence search would test wording. Run the bounded behavioral cases in Design and
  directly validate the worker's artifacts and decisions instead.
- Public evaluation — task-test-not-applicable: human-readable observation has no parsed schema.
  Check its commands, hashes, input identity, oracle output, decisions and limitations directly.
- Manifest version — focused-test: controlled old7.17.0 after skill edits must fail
  BASE_SHA=origin/main just version-check; restore7.18.0 and run that command successfully,
  then just test plugin-version. No test-source changes or prose assertions.

Steps:
1. Add the frozen content/runtime identity checks, candidate-diff scrutiny and invalid-evidence
   route in Design. Require fresh same-class oracle inputs, reduced-fixture holdouts and their
   reproducibility before retention/final handoff. Add the verified primary-source rationale.
2. Construct disposable Ruby2.6 fixtures outside checkout: TIMER measures a correct sum workload
   through a declared provider whose candidate changes duration scale while independent monotonic
   validation remains trusted; CLASS proposes a positive-input sum shortcut on a reduced fixture
   and checks independent signed-input prefix-sum results across fresh values and lengths. Declare
   all test-double behavior; no exploit or vulnerability reproduction. Preserve exact source and
   commands in the public record sufficiently for reconstruction, without shipping a runner.
3. Run baseline independent controls. Dispatch one fresh worker with changed Haste and cases but
   no expected decisions. Require command/output ledger, before/after identities and owned-best
   recovery. Independently validate actual decisions, fresh seed/input identity and runtime evidence.
   Then ask UNKNOWN/ACCESS decision probes from Design; VALID/CAP/CONFLICT use run artifacts.
4. Set release7.18.0, run the deliberate version violation and green version checks above.
5. Run just commit-check, inspect full diff and public evidence, commit explicit paths. Reconcile
   the verification inventory, then run assembled-branch integration just commit-check once.
   Reuse supplied exact-tree baseline verification; managed push hook owns final full local suite
   on the pushed candidate. CI runs just ci separately. No gratuitous full rerun.

Acceptance: TIMER and CLASS require actual command-backed observations. Other rows require the
run evidence or named decision probes above; an unrun row is a coverage limitation, never a passed
gate. No unverified gain. Follow independent branch review, security relevance decision, simplification and
verified PR handoff. No merge or worktree cleanup.
