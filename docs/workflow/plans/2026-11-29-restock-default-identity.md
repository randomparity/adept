# Restock default run identity implementation plan

Expected implementation size: 30–60 changed lines covering startup instructions (8–12),
ordinary fixture data (4–12), evaluation (17–35) and plugin version (1). Scope q520-97415e83
sets the M design denominator at 250 changed lines. Base branch is main.

## Task 1 — Specify and exercise fresh allocation

One Cast unit. Edit the existing startup allocation paragraph in `skills/restock/SKILL.md`.
Keep ownership in Restock and reuse opaque strings throughout manifest, repair and handoff.
Use the existing first-annotation fixture shape and restart excerpts in `tests/fixtures/restock/`.
Record observed results under `docs/workflow/evals/` and set the plugin version to 7.14.3.

- Mode: task-test-not-applicable. Allocation and stop ordering are instructions interpreted
  by an agent. Exercise the unmodified and changed instructions with a fresh-context consumer
  and compare outputs independently. Repository rules prohibit testing the wording itself.
  Use the specification's same-second allocation, restart, legacy and rejection cases.
- Mode: focused-test. Feed byte-identical complete bodies through the two existing offline
  checkers. Positive bodies must exit zero on both, the private credential control must exit 1 on each
  with a finding attributable to that credential. Treat a tool fault as failed evidence. A prior UUID reproduction is existing negative evidence in #520. Record actual
  outcomes, false-pass calibration and limits. Use an owned body-file path with no spaces.
- Mode: focused-test. Run the existing version gate with the base SHA for the metadata edit.

Read back the branch diff and run commit checks, the repository verification suite and managed
push checks. Reverting the instruction restores caller-selected initial allocation; persisted
older and newer identities are already opaque to all downstream consumers.
