# Deliver behavior-change title rule

Goal: keep Deliver PR title types consistent with listed observable changes.
Architecture: extend the existing owner, Deliver step 2, beside its behavior
section guidance. Its body-only helper and separately verified metadata path
retain their interfaces. Stack: Markdown instructions and existing just gates.

Expected implementation size: 9–16 changed lines (S) — one title-rule paragraph and one manifest version replacement

## Global Constraints

- Prose-only change to `skills/deliver/SKILL.md`; no executable prose assertions.
- Preserve the body-only helper interface, tracking, and CI behavior.
- Reserve `.claude-plugin/plugin.json=7.48.0`; no migration or ADR index edit.
- Bash 3.2 remains the floor; verification covers Linux and macOS through CI.

## File map

- `skills/deliver/SKILL.md`: existing PR creation/body guidance remains owner;
  add the type-selection and edit consistency rule (#563 Expected 1–3).
- `.claude-plugin/plugin.json`: mandatory assigned version 7.48.0.
- This plan and its companion specification record the design and validation.
  No ADR, caller migration, compatibility path, or obsolete path is introduced.

## Task 1 — choose and maintain a consistent PR title

### Interfaces

Consumes: existing Behavior changes section and target repository title type
definitions. Existing issue-backed `pr-edit PR BODY-FILE` stays body-only;
separately claim-verified metadata repair remains the title-edit route.
Produces: instruction-level title choice and edit consistency; no new signature.

### Verification

- Title selection — Mode: task-test-not-applicable. Repository-specific semantic
  classification has no executable consumer; prose matching would only pin text.
- Edit consistency — Mode: task-test-not-applicable. This guides an agent using
  existing write boundaries; no helper or machine-checkable schema changes.
- Assigned version — existing `just version-check` and focused
  `just test plugin-version` validate the unchanged manifest contract.

### Steps

1. Add this complete paragraph after the existing Behavior changes paragraph:

   When `## Behavior changes` lists a change and the repository uses typed PR
   titles, use its convention's type for that change, such as `fix` or `feat`.
   Do not use `refactor`, `style`, or another type when the repository's own
   definitions exclude behavior change from that type. Those definitions govern;
   a repository with no typed-title convention is unaffected. When a `pr-edit`
   introduces or changes a listed behavior change, keep the title consistent
   with this rule. The body-only helper stays unchanged; use the existing
   separately claim-verified metadata path for an issue-backed title correction.

2. Set `.claude-plugin/plugin.json` version to the assigned `7.48.0` before the
   final implementation commit; coordinate base integration before publication.
3. Run the specification's seven controlled cases through a fresh evaluator.
   Inspect routes against the contract, recording observations privately.
4. Run `just shape-check`, `just version-check`, and `just test plugin-version`;
   expect exit 0. The managed commit hook runs `just commit-check`; expect exit 0.
5. Review the diff and commit with a behavioral Conventional Commit type. Run
   assembled-branch integration with `just shape-check` and the existing focused
   version checks. Record the Cast contract reasons and aggregate result.

Acceptance: all three sourced criteria in the specification are satisfied;
existing body-only and claim boundaries remain intact. The managed pre-push
hook owns the final full local `just ci`; independent branch review and Linux /
macOS Verify plus Pages CI follow. No separate pre-push duplicate full run.
Rollback: reverse the skill change and give the rollback PR a fresh manifest
version above its target base, per ADR 0022. No migration or data cleanup.
