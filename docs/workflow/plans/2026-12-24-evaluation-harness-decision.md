# Evaluation harness decision implementation plan

Goal: merge the decision that pieces 2 to 4 of #612 build on.
Architecture: one decision record; no code. Tech stack: Markdown.
Spec: `docs/workflow/specs/2026-12-24-evaluation-harness-decision-design.md`. ADR 0128.

Expected implementation size: 2–2 changed lines (S) — the version line; the record is a design artifact

## Global Constraints

- Only `docs/adr/`, `docs/workflow/` and `.claude-plugin/plugin.json` change.
- `.claude-plugin/plugin.json` version is exactly `7.64.0`.
- The evaluation repository is never named. The repository is public: no host paths or private names.
- Commits and the pull request use `Refs #612`, never a closing keyword.
- Branch `feat/evaluation-harness-decision-612`; `BASE_BRANCH` `main`.

## Task 1: publish the record (Cast)

**Interfaces.** Consumes nothing. Produces ADR 0128, which later issues cite by number and point.

**Verification**

- Contract: the declared version. Mode: focused-test.
  `BASE_SHA=$(git rev-parse origin/main) just version-check` fails on the committed design, saying the
  version is not greater than the base's, and passes once `7.64.0` is committed.
- Contract: the decision's content. Mode: task-test-not-applicable. It is a record people read; no shipped
  code consumes it, so no executable observation can fail on it. The spec's Success list judges it.

**Steps**

1. Run the version check on the committed design; expect the failure above.
2. Set the version to `7.64.0` and commit. Run the check again; expect exit 0.
3. Run `just records` and `just public-safety`; expect exit 0 from both.
4. Read the record against each Success item of the spec.

**Acceptance.** Every Success item holds. **Rollback.** Revert the commits; nothing depends on the record yet.
