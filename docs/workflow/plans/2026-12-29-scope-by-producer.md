# Scope by producer implementation plan

Goal: one rule and recipe in `$quest-log` select an authoritative `WORK:SCOPE` by claim token and producer login.
Architecture: `$quest-log` owns both; four readers refer to them. Tech stack: Markdown, with one Bash and `jq` recipe.
Spec: `docs/workflow/specs/2026-12-29-scope-by-producer-design.md`. ADR 0131.

Expected implementation size: 50–90 changed lines (S) — about 45 in quest-log, 6 in each reader, one version line

## Global Constraints

- Only the spec's readers, `skills/quest-log/SKILL.md`, the design records and `.claude-plugin/plugin.json` change.
- The version is exactly `7.75.3`. Bash 3.2 is the floor. No gate or test asserts on prose.
- The rule text uses no replay scenario as an example. The repository is public: no host paths.
- Branch `feat/scope-by-producer-648`; `BASE_BRANCH` `main`; conventional commits.

## Task 1: the rule, the recipe and the readers (Cast)

**Interfaces.** Produces `read_scope <owner/repo> <issue> <token> <login>`: JSON with `url`, `created_at` and `body`,
or `null`; nonzero without output on a failed read. Consumes `claim-list`'s `token` and `producer`.

**Verification**

- Contract: the recipe. Mode: focused-test. A scratch script runs the recipe's block from `SKILL.md` with a stub
  `gh` on the spec's twelve comment sets. Red: no such block. Green: twelve results as the spec names them.
- Contract: the rule and its readers. Mode: task-test-not-applicable. Agents follow them and no code reads them,
  so nothing executable can fail; the spec's replays judge them.
- Contract: the version. Mode: focused-test. `BASE_SHA=$(git rev-parse origin/main) just version-check` fails
  before the bump and passes after it is committed.

**Steps**

1. Run the script and see it fail. Rewrite the token-binding rule, add the recipe, and run the script again.
2. Point the four readers at them; remove what they repeat. Set the version.
3. Run `just shape-check`, `just version-check` and `just records`; commit.
4. Run the seven replays on both texts and post the results on #648. A second failure of one case parks.

**Acceptance.** The spec's Success items hold when read against the diff. **Rollback.** Revert the commits.
