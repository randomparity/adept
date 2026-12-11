# Restore linked baseline setup

Use a small pre-commit helper called by the existing hooks recipe. Git locates
the effective path, prek installs a missing hook, and the helper compares an
existing file with the approved shell launcher bodies.
Expected implementation size: 140–240 changed lines (M) — helper, linked fixture,
recipe call, direct pre-push fixture dependency, setup documentation and manifest version.

## Global constraints

Bash 3.2 and BSD/GNU userland on macOS and Linux. Just 1.29 or later.
Use installed Git and prek. Keep diagnostic and repository artifacts public-safe.

## Task 1 — Install or preserve the pre-commit hook

**Interfaces.** `just setup` calls `just hooks`; the hooks recipe passes Git's
effective pre-commit destination to `scripts/setup-pre-commit.sh`. Success
continues the existing pre-push installation. A nonzero return stops setup.

**Verification**

- Mode: focused-test. In `scripts/setup-pre-commit-test.sh`, run setup in a
  detached linked checkout with a disposable shared standard shim. The existing
  recipe invokes prek installation and the fixture fails. After the change
  `just test setup-pre-commit` passes and the original mode and bytes compare equal.
- Mode: focused-test. In that suite, exercise both default forms and direct prek;
  run the real pre-commit event through Git in the linked fixture. Also run the
  event after a fresh real install, allowing file or config-based activation.
  For a missing destination require the ordinary install call and its failures.
- Mode: focused-test. Require a visible failure and preserved state for an
  incompatible regular file, custom launcher, non-executable, or unsafe path.
  Include a file as a hooks directory, a global hooks directory both empty and with an existing
  shim, and a repository-local custom hooks path. Check pre-push remains untouched
  on refusal. Copy the new helper into the temporary repo assembled by
  `scripts/verify-push-test.sh`. Run `just test setup-pre-commit verify-push`.
- Mode: task-test-not-applicable. Read the setup description in `README.md`
  against the running recipe. The repository prohibits tests that assert on prose.
- Mode: focused-test. Set `.claude-plugin/plugin.json` to the reserved 7.47.1.
  Run `BASE_SHA=origin/main just version-check` and require exit zero.

**Steps**

1. Write the fixture first; use disposable repository and temp directories, run the
   old setup and retain the expected shared-hook failure before changing the recipe.
   Clear inherited Git selectors, isolate global/system and command configuration,
   and confine effective hooks to the disposable roots. Stub tool provisioning
   in repeatable cases; reserve real discovery for the already-prepared macOS host.
2. In `Justfile`, resolve the full pre-commit filename through Git and replace
   `prek install` with `./scripts/setup-pre-commit.sh "$pre_commit"`. Implement the helper:
   validate directory traversal and the existing hook type before opening it;
   check the origin scope of an effective hooks-path setting before registration or reuse; `exec prek install`
   for absence; otherwise compare the complete expected scripts using byte
   comparison and accept only executable standard launchers. Keep paths quoted.
3. Run the focused suite, exercise real prek 0.6.1 on macOS, and check setup reaches
   the observer’s distinct real `just verify` phase in a disposable clone at the
   candidate commit. Retain its verdict and FD 3 output. Repeat the refusal
   with an inert foreign hook and require local not-run and empty FD 3 output.
4. Update the setup description and reserved version. Review the diff and run
   the installed commit checks. After exact-head review, the managed pre-push
   hook must verify the pushed candidate. GitHub verifies macOS and Linux.
