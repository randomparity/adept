# Haste measurement implementation — #528

Branch `feat/haste-measurement-528`; base `main`; design denominator 250 (M), frozen WORK:SCOPE
q528-9f0d38d4. Expected implementation size: 160–220 changed lines (M): 50–70 skill lines,
110–140 evaluation lines and the manifest edit. Design artifacts excluded. One tightly coupled
Cast unit: evaluation consumes the measurement contract, so do not split implementation workers.
The original 100–180 estimate missed the readable raw-sample layout and required blocked-window
clarifications: observed implementation is 188 changed lines, with the frozen scope unchanged.

## Task 1 — comparison contract and bounded behavioral evidence

Files: modify `skills/haste/SKILL.md`, `.claude-plugin/plugin.json` (7.17.0); create
`docs/workflow/evals/2026-12-01-haste-measurement.md`. No shipped fixture/helper/dependency.
Interfaces: existing Haste comparison, attempt and final-confirmation prose consumes operator
agreement and project harness; evaluation consumes this resulting skill as its sole behavior
instruction and executes disposable workloads. Existing correctness and ownership contracts remain.

Verification inventory:
- Measurement and retention prose — Mode: task-test-not-applicable. No executable consumer checks
  these instructions; a gate searching sentences would test wording. Use the fresh behavioral
  evaluation in the design and independent arithmetic/ledger checks to observe decisions.
- Public evaluation report — Mode: task-test-not-applicable. It is a human-readable observation,
  not a parsed report format; verify raw execution evidence and limits directly.
- Manifest version — Mode: focused-test. Existing `scripts/check-plugin-version-test.sh` and
  `scripts/check-plugin-version.sh`; controlled bad version 7.15.0 with BASE_SHA=origin/main
  must fail after a content change, restore7.17.0 and `BASE_SHA=origin/main just version-check`
  must exit0. `just test plugin-version` must pass.

Steps:
1. Replace the median/spread example with the frozen sampling and two supported decision rules
   specified in Design. Add observable host/layout controls and proxy/original confirmation.
2. Set manifest version7.17.0; run the controlled version violation then restore and run the exact
   version commands above. Do not change test sources or assert on prose.
3. Outside the checkout create executable fixtures using installed Ruby2.6.10. LAYOUT uses a
   disclosed deterministic layout-sensitive service cost with padding-only placement variants,
   identical result oracle and predeclared perturbation. PROXY counts real lookup comparisons
   while candidate performs added real work before returning the correct result. Existing monotonic
   clock measures actual execution. No replayed timing values or sleeps presented as hardware gains.
4. Dispatch one fresh evaluator against changed skill and cases with fixed bounds. Require its
   command/sample ledger; directly check outputs, identities, numeric decisions and budget.
   Record LAYOUT/PROXY and bounded protocol controls in the evaluation. If fixture construction
   cannot show either required timing disagreement, stop and correct the evidence before closure.
5. Run `just commit-check` (exit0), inspect complete diff and public-safety scope, commit explicit
   changed files. Later managed pre-push owns full local verification; CI independently runs ci.

Acceptance: Success and eval gates in the design hold on observed evidence. Rejected experiment
changes are restored to baseline identity; disposable ledgers remain private. Preserve partial,
unfavorable and missing observations. No deferrals or follow-up candidates currently exist.
