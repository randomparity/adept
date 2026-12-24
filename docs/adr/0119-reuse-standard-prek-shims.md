# 0119 Reuse standard prek pre-commit launchers

## Status

Accepted (2026-12-24)

## Context

Linked worktrees share one hooks directory. In issue #586, `just setup` in a detached
baseline worktree failed because the owning checkout already had a prek pre-commit
launcher, so the guardrail never started (ADR 0112). prek writes the launcher body and
changes it between releases, so a copy kept in this repository goes stale.

## Decision

`just hooks` resolves Git's effective pre-commit file.

- **Absent:** run `prek install`. On Git older than 2.54 prek refuses that in a linked
  worktree; if the hook is still absent, run `prek install --scope repo`, the command prek's
  error names. A failure outside that combination is not retried. If older Git still
  has no hook file after prek reports success, refuse: prek registered the hook in
  configuration, which that Git ignores.
- **Present:** have the installed prek generate its default launcher and its
  `--hook-command prek` launcher in a private temporary directory. Reuse the existing hook
  when it is an executable regular file, not a symlink, whose bytes equal one of them.
  Double quotes around a plain executable path on the `PREK=` line are ignored; prek
  releases differ on them.
- **Anything else:** refuse, and leave the file and the pre-push hook as they are.

A launcher that names another prek path is refused, even though it falls back to `PATH`.
While that other executable exists, commits run it instead of the one setup installed.

Setup refuses two hooks paths before it writes anything:

- An effective `core.hooksPath` that comes from outside the repository's own configuration.
  The next step writes this repository's pre-push hook to that directory, which other
  repositories may then run.
- `core.hooksPath` of `.` or `./`. Git reduces it to a bare filename and looks that up on
  `PATH`, so neither hook would run.

## Consequences

- Setup never rewrites an existing pre-commit hook. After prek moves or changes its
  launcher, setup refuses until someone runs `prek install` in the owning checkout. That
  command also replaces an edited or custom prek launcher, so the diagnostic says to
  inspect the hook first.
- An operator with a machine-wide `core.hooksPath` sets a repository-local one before setup.
- The `--scope repo` fallback installs the hook for every worktree of the repository.

## Considered & rejected

- **Always run `prek install`.** verified: prek 0.6.1 on macOS exits 2 in a linked worktree
  when the shared hook is a prek launcher.
- **Always run `prek install --scope repo`.** verified: issue #586 records that it exits 0 and
  rewrites the shared hook.
- **Match prek's launcher ID line.** verified: prek 0.6.1 writes the same ID for
  `--hook-command false`, a custom command.
- **Keep the expected launcher text in this repository.** judgment: it copies a
  format that prek changes, and needs its own parser.
- **Use directory `.` for `core.hooksPath=.`.** verified: with an executable `./pre-commit`,
  `git commit` fails with "cannot run pre-commit" on Git 2.52.1 and 2.54.0.
- **Leave shared hook directories to prek.** verified: with a global `core.hooksPath` and no
  hook present, prek 0.6.1 registers through repository configuration and exits 0, so the
  pre-push write would still reach the shared directory.
