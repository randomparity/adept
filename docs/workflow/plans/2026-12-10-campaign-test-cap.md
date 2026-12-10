# Apply dispatch-time resource limits

Expected implementation size: 45–80 changed lines (M) across campaign instructions and version.

## Global constraints

Use #580's existing manifest notes, host records and row ownership. Keep dependency, worker
and serial-merge gates. The repository prohibits gates asserting on workflow prose.

## Task 1 — Admission, placement and disposal

Edit skills/campaign/SKILL.md at planning, dispatch, refill and row cleanup. Set
.claude-plugin/plugin.json to 7.45.0. Use the accepted resource decision in ADR 0114.

- Mode: task-test-not-applicable. A model follows the admission and reconciliation instructions.
  Run the spec's recorded-manifest scenarios by hand and record applied rules, inputs and observed choices in docs/workflow/evals/2026-12-10-campaign-test-cap.md.
- Mode: focused-test. Exercise exclusive temp allocation, child environment propagation and
  guarded cleanup in a disposable sandbox. Check distinct directories, a retained active owner,
  replacement refusal and successful disposal of an ended attempt's original directory.
- Run the targeted host detector suites, commit checks, managed pre-push verification and CI.
