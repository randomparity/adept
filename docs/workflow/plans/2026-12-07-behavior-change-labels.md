# Label observable behavior changes — plan

Goal: `$deliver` PRs carry a `## Behavior changes` section, and `$forge` commits that change
observable behavior are not typed as behavior-preserving.

Architecture: two prose edits to existing skill paragraphs and one sentence in forge's
implementer prompt. No script, no new file outside the design records.

Tech stack: Markdown skills; `just` guardrails.

Spec: [design](../specs/2026-12-07-behavior-change-labels-design.md).

Expected implementation size: 15–30 changed lines (S) — two paragraph edits, one sentence and a
version bump.

## Global Constraints

- Plugin version: `.claude-plugin/plugin.json` `version` set to exactly `7.30.0`
  (orchestrator reassignment; `7.27.0` was consumed when the base moved).
- Edit only `skills/deliver/SKILL.md`, `skills/forge/SKILL.md`,
  `skills/forge/implementer-prompt.md` and `.claude-plugin/plugin.json` (campaign file scope).
- Plain factual wording; none of "critical", "crucial", "essential", "significant",
  "comprehensive", "robust", "elegant". Lines at most 100 characters.
- No test or gate asserts on the new prose (CLAUDE.md rule 4).

## Task 1: Deliver section; forge commit-type rule

Files: modify `skills/deliver/SKILL.md` (step 2, the paragraph ending "Avoid inflated words
such as ..."), `skills/forge/SKILL.md` (`## Guardrails`, end of section),
`skills/forge/implementer-prompt.md` (step 5 "Commit to [BRANCH_NAME]"),
`.claude-plugin/plugin.json`.

Interfaces: consumes nothing; later readers rely on the heading text `## Behavior changes`, the
`none` line, and the definition "observable behavior change" (output, exit code, accepted input,
network behavior, a default, an invocation's contract).

Verification:

- Contract: deliver PR-body section, its placement above `Narrowed from issue` and the trailer,
  and keep-current on `pr-edit`. Mode:
  task-test-not-applicable — instruction prose with no executable consumer; rule 4 forbids
  asserting on it.
- Contract: forge commit-type rule with repository-convention precedence, mirrored in the
  implementer prompt. Mode: task-test-not-applicable — same reason.
- Contract: plugin version `7.30.0`. Mode: focused-test — `BASE_SHA=$(git merge-base HEAD
  origin/main) just version-check`: non-zero before the bump (tree differs, version unchanged),
  exit 0 after it.

Steps:

1. In `skills/deliver/SKILL.md`, after the sentence ending `"elegant".`, insert (rewrapped to
   the paragraph's width):

   > Every PR body carries a `## Behavior changes` section, placed above any `Narrowed from
   > issue` heading and the trailer. List one bullet per observable behavior change — a change
   > to output, exit code, accepted input, network behavior, a default, or an invocation's
   > contract — or write the single line `none`. Draw it from the diff, and from the spec's
   > Scope and the branch review's findings when the delivery has them. Keep the section
   > current with the diff: when a later push adds an observable behavior change, update the
   > section in place without altering the rest of the body, including any appended
   > `## Review exit payloads`; any `pr-edit` body rewrite keeps the section present and
   > current.

2. In `skills/forge/SKILL.md` `## Guardrails`, after the flaky-test paragraph ending "a red
   guardrail blocks the commit, where a flaked task test does not." and before
   `## Context checkpoint` (so that paragraph's "The rule above" still means the red-guardrail
   rule), add the paragraph:

   > A commit containing an observable behavior change — output, exit code, accepted input,
   > network behavior, a default, or an invocation's contract, as `$deliver`'s `Behavior
   > changes` section lists them — is not typed `refactor`, `style`, or any other type the
   > repository's commit convention defines as excluding behavior change; it takes the
   > convention's type for that change, such as `fix` or `feat`. The repository's own type
   > definitions govern, and a repository with no typed convention is unaffected.

3. In `skills/forge/implementer-prompt.md`, under step 5 "Commit to [BRANCH_NAME]", add at the
   list's indentation: "A commit that changes observable behavior — output, exit code, accepted
   input, network behavior, a default, or an invocation's contract — is not typed `refactor`,
   `style`, or another type the repository's convention defines as excluding behavior change;
   it takes the convention's type for that change. The repository's own type definitions
   govern, and a repository with no typed convention is unaffected."
4. Set `.claude-plugin/plugin.json` `version` to `7.30.0`.
5. Run `just verify`; expect exit 0. Commit as `feat(deliver): label observable behavior
   changes` (it changes the skills' contract, so it is not typed `refactor` or `docs`).

Rollback: revert the commit; nothing persists outside the four files.
