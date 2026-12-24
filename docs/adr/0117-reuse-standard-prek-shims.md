# 0117 Reuse standard prek pre-commit launchers

## Status

Accepted (2026-12-24)

## Context

Linked worktrees share one hooks directory. In issue #586, `just setup` in a detached
baseline worktree failed because the owning checkout already had a prek pre-commit
launcher, so the guardrail never started (ADR 0112). prek writes the launcher body and
changes it between releases, so a copy kept in this repository goes stale.

## Decision

`just hooks` resolves Git's effective pre-commit file.

- **Absent:** run `prek install`.
- **Present:** have the installed prek generate its default launcher and its
  `--hook-command prek` launcher in a private temporary directory. Reuse the existing hook
  when it is an executable regular file, not a symlink, whose bytes equal one of them.
  Double quotes around a plain executable path on the `PREK=` line are ignored; prek
  releases differ on them.
- **Anything else:** refuse, and leave the file and the pre-push hook as they are.

A launcher that names another prek path is refused, even though it falls back to `PATH`.
While that other executable exists, commits run it instead of the one setup installed.

Setup also refuses a `core.hooksPath` set outside the repository's own configuration,
whether or not a hook is present. The next step writes this repository's pre-push hook to
that directory, which other repositories would then run.

## Consequences

- Setup never rewrites an existing pre-commit hook. After prek moves or changes its
  launcher, setup refuses until someone runs `prek install` in the owning checkout. The
  diagnostic says so.
- The operator must move or unset a machine-wide `core.hooksPath` before setup.

## Considered & rejected

- **Always run `prek install`.** verified: prek 0.6.1 on macOS exits 2 in a linked worktree
  when the shared hook is a prek launcher.
- **Run `prek install --scope repo`.** verified: issue #586 records that it exits 0 and
  rewrites the shared hook.
- **Match prek's launcher ID line.** verified: prek 0.6.1 writes the same ID for
  `--hook-command false`, a custom command.
- **Keep the expected launcher text in this repository.** judgment: it copies prek's format
  and needs its own parser; three reviews of that version each found a new defect.
- **Leave shared hook directories to prek.** verified: with a global `core.hooksPath` and no
  hook present, prek 0.6.1 registers through repository configuration and exits 0, so the
  pre-push write would still reach the shared directory.
