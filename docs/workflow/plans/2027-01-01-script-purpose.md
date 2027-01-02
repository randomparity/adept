# Classify script decisions

Give developers proof at the production owner without paying for a second system.
One Markdown reference supplies the rule. The existing design, build and review
instructions apply it to verification choices. The JSON manifest delivers the change.

Expected implementation size: 50–95 changed lines (M) — shared rule, five callers and version bump

## Global Constraints

- Use existing instructions and verification modes for Claude Code and Codex.
- Keep production TDD, structural checks, independent proof and live safety gates.
- No new executable, dependency, interface, permission, prose assertion or live access.
- Keep the existing Bash 3.2 and just 1.29 floors. Release plugin 8.8.0.

## Task 1 — Apply and exercise one decision across the four skills

**File map.**

Extend the existing owner of test quality, `references/trial-by-fire.md` (C1–C3).
Replace broad script triggers in `skills/spellcraft/SKILL.md` and `skills/forge/SKILL.md`.
Apply the same rule in `skills/oathbind/SKILL.md` and `skills/gauntlet/SKILL.md`.
Align the report in `skills/forge/implementer-prompt.md` with Forge’s acceptance check.
These four callers keep their responsibilities. Change only the version in
`.claude-plugin/plugin.json` (ADR 0022). No ownership transfer or compatibility path.

**Interfaces.** In the existing verification
entry, carry the subject and decision owner from project guidance, actual callers
and execution context through worker briefs and review. No new fields or signatures.

**Verification**

- **Plugin update. Mode: focused-test.** Existing rule 3 in `scripts/check-plugin-version.sh`
  protects delivery of the changed instructions. This task leaves the gate untouched.
  `BASE_SHA=$(git rev-parse origin/main) just version-check`
  must reject the unchanged version on this design branch and pass with 8.8.0.
- **Role and proof. Mode: task-test-not-applicable.** No executable consumes these
  judgments about who owns behavior or whether evidence is adequate. Existing link
  checks cannot distinguish a hidden production decision from a pure scenario.
  Use the offline cases in `docs/workflow/specs/2027-01-01-script-purpose-design.md`
  for C1–C4. In Q compare the declaration with the deployment call. Its operational
  use contradicts the declared test-only role and must stop automatic classification.
  In U the updater reads ID then rechecks it before writing. A changed second ID
  alone must prevent the write.

**Steps**

1. Observe the version failure above. Set `"version": "8.8.0"` in the manifest and
   repeat the same command. Expect success.
2. Extend “What the check protects” with the role decision, operator clarification
   and offer to save it with permission. Distinguish direct coverage, a small
   external stub and independent live evidence. Address mixed responsibilities.
3. Apply the rule before design, build and review, including isolated prompts.
   Keep refusal cases with the owner. Preserve required TDD and both modes.
   For evidence alone, the worker and Forge confirm there is no separate changed
   product, operational or structural contract even if the scenario runs.
4. Run one fresh offline reader over the candidate instructions and the Python
   inputs U, O, H, M and both Q variants. Ask for planning, implementation and
   review decisions without giving the rubric. Request the worker entry for O.
   Compare actions and answers against the cases. Record observations in the PR.
5. Run `git diff --check` and `BASE_SHA=$(git rev-parse origin/main) just gates`.
   Expect clean exits. Review and commit. The managed push hook owns final
   `just ci` on the pushed commit. Expect successful macOS and Ubuntu CI.

**Acceptance.** Each case identifies the right subject or seeks clarification.
Operational decisions retain direct proof. Evidence alone incurs no duplicate
suite. The unavailable bench leaves an explicit gap. No live action occurs.

**Rollback.** Revert the guidance and advance the plugin version under ADR 0022.
