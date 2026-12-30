# Restore linked baseline setup

Goal: `just setup` works in a detached worktree that shares a standard prek hook.
Architecture: the `hooks` recipe resolves the path and installs pre-push as before; a small
helper decides whether to install, reuse or refuse the pre-commit hook by comparing it with
launchers the installed prek generates. Stack: Bash, just, Git, prek.

Expected implementation size: 260–300 changed lines (M) — helper about 75, suite about 190,
recipe, README line, push-suite fixture line and manifest version.

## Global constraints

Bash 3.2 and BSD/GNU userland on macOS and Linux. Just 1.29 or later.
Use the installed Git and prek. Diagnostics and repository artifacts stay public-safe.

## Task 1 — Install, reuse or refuse the pre-commit hook

**Files.** Replace `scripts/setup-pre-commit.sh` and `scripts/setup-pre-commit-test.sh`.
Modify `Justfile` (`hooks`), `scripts/verify-push-test.sh` (its fixture copies the helper
and uses the real prek, because a stub that installs nothing is refused on older Git), `README.md` (hooks line) and `.claude-plugin/plugin.json` (7.50.1).

**Interfaces.** `scripts/setup-pre-commit.sh <pre-commit path>` runs from the worktree root.
Exit 0 means the hook is installed or reusable and its directory
exists. Nonzero stops the recipe.

**Verification**

- Mode: focused-test. Reuse of the default launcher in both quotings and of the direct
  launcher, with bytes and mode kept and one commit check per event. Red: the suite fails
  with `prek install` in the recipe. Green: `just test setup-pre-commit`.
- Mode: focused-test. Absent hook: `prek install` runs, its failure status is kept, and the
  hook then fires. A `git` wrapper that reports 2.53.0 makes the real prek refuse, and the
  fallback installs the hook; after a registration by newer Git it refuses instead. A
  failing prek stub runs once under 2.54.0, in the owning checkout, and when it leaves a hook.
  Same suite.
- Mode: focused-test. Refusal of a custom command, an appended edit, another prek path, a
  non-executable file, symlinks, a directory, a FIFO, a prek that cannot generate launchers,
  a global `core.hooksPath`, `.` and `./`, an empty value and a file used as the hooks
  directory; nothing changes and no pre-push appears. Same suite.
- Mode: focused-test. A repository-local `core.hooksPath` that overrides a global one reuses
  the launcher and installs pre-push beside it. Same suite; `just test verify-push` covers
  the existing pre-push checks.
- Mode: focused-test. `BASE_SHA=origin/main just version-check` fails on an unbumped version
  and passes at 7.50.1.
- Mode: task-test-not-applicable. The README line is prose with no executable consumer, and
  the repository bars tests that assert on prose. Read it against the recipe.

**Steps**

1. Write the suite. Isolate Git and prek configuration in the scratch directory, stub only
   `scripts/setup.sh`, and run the real recipe from a detached linked worktree. Run it with
   the recipe calling `prek install` and confirm that the reuse case fails with exit 2.
2. In the recipe, resolve `git rev-parse --git-path hooks/pre-commit`, take the directory
   from it, and call the helper instead of `prek install`.
3. Write the helper in the order of the spec's behavior table. Create the hooks directory
   with `mkdir -p` before calling prek. Generate the default launcher with
   `prek install --quiet --git-dir <tmp>` and compare it; only if it differs, do the same
   with `--hook-command prek` added. On line 6 of both files, drop double quotes around a
   path of only `A-Za-z0-9_./@:+-`, then compare with `cmp`. Remove the temporary directory
   on exit.
4. Run `just test setup-pre-commit verify-push setup-test`, break each check once to see
   the suite fail, then run the hook-managed `just commit-check` by committing.
5. Do the macOS run from the spec's Validation section. If the helper needs to be undone,
   revert the commit; an existing hook was never written.
