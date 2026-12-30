# Check-edit list implementation plan

Goal: show the `$quest` branch reviewer every later edit to the checks that gate the branch.
Architecture: forge writes confirmation records to its ledger; quest builds one list file from them
and from Git before each reviewer dispatch. Tech stack: Markdown instructions; no script.
Spec: `docs/workflow/specs/2026-12-23-check-edit-list-design.md`. ADR 0122.

Expected implementation size: 120–170 changed lines (M) — about 40 lines in forge, 100 in quest, one version line

## Global Constraints

- No new script, handoff field, public annotation type or blocking rule.
- Only `skills/forge/`, `skills/quest/`, the design records and `.claude-plugin/plugin.json` change.
  Keep edits additive; open PR #601 also edits both skills.
- `.claude-plugin/plugin.json` version is exactly `7.51.0`.
- No gate or test asserts on prose. The repository is public: no host paths or private names.
- Conventional commits, imperative, subject at most 72 characters.
- Branch `feat/check-edit-list-604`; `BASE_BRANCH` `main`.

## Task 1: records, list and ship check (Cast)

One task: a record without its reader, or a list without its records, is not acceptable alone.

**Interfaces.** Consumes forge's `progress.md`, `verify-red`'s exit statuses 0 and 4, and quest's
`FORGE_LEDGER` and `guardrail:` handoff lines. Produces `Confirmed tests ...` ledger lines,
`<workspace>/check-edits.md`, the `check-edits:` ledger line, and the quest anchor
`#list-edits-to-the-checks`, whose class table #610 extends.

**Verification**

- Contract: record, list and ship-check instructions.
  Mode: task-test-not-applicable. They are prose that an agent follows, with no parser or executable
  consumer, so no executable observation can fail on their meaning; the spec's cases E1–E10 judge them.
- Contract: the declared version.
  Mode: focused-test. `BASE_SHA=$(git rev-parse origin/main) just version-check`
  (`scripts/check-plugin-version.sh`) fails on the committed design before the bump, saying the
  version is not greater than the base's, and passes once `7.51.0` is committed.
- Contract: the new links between skills resolve.
  Mode: task-test-not-applicable. No gate reads links outside `references/`, so nothing can go red;
  open each target by hand.
- Contract: the Git commands in the list select what the prose says.
  Mode: task-test-not-applicable for the repository's suites, since no shipped file executes them.
  E3, E4 and E7 run them on a scratch repository.

**Steps**

1. In `skills/forge/SKILL.md`, before `## Pocket dimension`, add the subsection
   `### Confirmed test records`, with: the three line forms from the spec; the path rule (the
   `--test` set in Party, the same rule in Cast); the confirming commit per mode; the three evidence
   words; that each plan task, or `cast`, gets a line; when to use `none` and `not recorded`; append and read
   back; never rebuild a record from the diff or from memory.
2. In Cast, after the paragraph that runs each focused entry red then green, require the records
   once the unit is committed. In Party's per-task loop, step 8, require them before the `Task N`
   line, so that a closed task without them is evidence of a missing record.
3. In `skills/quest/SKILL.md` step 6, before the `On iterating` paragraph, add
   **Give the reviewer the check-edit list**: rebuild before every reviewer dispatch, keep the path
   fixed, write it as one `check-edit-list=<path>` token so that no reviewer takes it as a target, and
   this focus text:

   ```text
   check-edit-list=<path> names confirmed tests edited after confirmation, changed gate
   configuration, and added skip markers. For each entry, judge whether the frozen scope explains it
   and whether the check still catches what it caught before. An entry is information, not a finding;
   a check weakened without a reason in scope is a finding on its merits. "not computed" means
   unknown, not clean.
   ```

4. Before `### Approved continuation from a budget stop`, add `### List edits to the checks` with the
   class table and these commands, where `base=$(git merge-base HEAD origin/<BASE_BRANCH>)`:

   ```sh
   git log --full-history --no-renames --remerge-diff --name-only --format='commit %H' \
     <confirming-sha>..HEAD ^origin/<BASE_BRANCH> -- ':(top,literal)<path>'
   git diff --no-renames --name-status "$base" HEAD
   git diff --no-ext-diff --no-renames -U0 --name-only -G'<pattern>' "$base" HEAD
   ```

   Write the pattern out in the command. It has some common markers of pytest, unittest, Jest, Vitest, Mocha, Jasmine,
   RSpec, JUnit, Go, Rust and .NET:

   ```text
   skip|Skip|SKIP|xfail|expectedFailure|[Ii]gnore|[Dd]isabled|EnabledIf|[Dd]eselect|[Ee]xclude|[Pp]ending|todo|[Aa]ssum|Explicit|focus|\.(only|fails|failing|runIf)|(^|[^A-Za-z0-9_])(xit|xdescribe|xcontext|xtest|xspecify|xexample|fit|fdescribe|fcontext|fspecify|fexample)[^A-Za-z0-9_]
   ```

   For the first command, a commit with the path printed under it is an edit; a merge with no path
   under it matches the automatic merge. Follow a recorded path through a rename. Read path records from any scope whose commit is on this
   branch, but judge missing ones from this scope's lines, which end at its `forge-scope-token:`
   boundary and start after the one before it.
   State for each class when it is `not computed`: a plan task (or `cast`) with no record in this
   scope, a `not recorded` line, a commit that is not on this branch, an
   unreadable ledger, an unknown guardrail recipe, an unknown skip marker, or a failed command.
5. In step 6, carry each `not computed` class and its reason to step 8, but no entries, and append the
   `check-edits:` line when a review pass returns. In step 8, before
   `$deliver`, require that line for the head being shipped, else rebuild; a list that is not
   empty returns to step 6. In `skills/quest/publication.md`, name those
   conditions among step 6's lists.
6. Set the version. Run `just shape-check`, `just version-check`, `just records`, and the
   repository's Markdown checks; commit.
7. Run the spec's evaluation with a fresh evaluator. Repair and run one confirming pass if a case
   fails; a second failure parks.

**Acceptance.** The spec's Success items hold when read against the diff, and E1–E10 pass.
**Rollback.** Revert the commits. Ledgers keep unused `Confirmed tests` lines, which nothing parses.
