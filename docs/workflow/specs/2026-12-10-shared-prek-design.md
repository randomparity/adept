# Reuse the shared prek hook during baseline setup

## Scope and success

Issue #586 and [ADR 0117](../../adr/0117-reuse-standard-prek-shims.md) govern the pre-commit
step of `just hooks`, which `just setup` runs last. It succeeds when a detached linked
worktree that shares a standard prek launcher finishes setup, the shared hook keeps its
bytes and mode, and the guardrail starts.

## Behavior

The recipe asks Git for `hooks/pre-commit` and uses that file's directory for the pre-push
hook too. `scripts/setup-pre-commit.sh` then takes the first row that applies:

| State | Result |
|---|---|
| Git returns a bare filename (`core.hooksPath` is `.` or `./`) | refuse, name an absolute path as the fix |
| effective `core.hooksPath` comes from global, system or command scope | refuse |
| hooks directory cannot be created, or its path is a file or empty | fail before prek runs |
| no pre-commit file | `prek install`, with its exit status; one fallback, below |
| symlink, directory, special file or non-executable file | refuse |
| bytes equal a launcher the installed prek generates | reuse, no write |
| any other contents, or prek cannot generate a launcher | refuse |

The fallback runs `prek install --scope repo` when plain `prek install` failed, this is a
linked worktree, Git is older than 2.54 and the hook is still absent.

A refusal exits nonzero, names the hook path, and stops the recipe before the pre-push step.
The existing hook is only read, never run. The existing pre-push checks are unchanged.

## Global constraints

Bash 3.2 and BSD/GNU userland on macOS and Linux. Just 1.29 or later.
Use the installed Git and prek. Diagnostics and repository artifacts stay public-safe.

## Failure model

- **Actors and deployments:** a developer or agent running `just setup` in the owning
  checkout or a linked worktree on macOS or Linux, and CI on a fresh clone.
- **Invariants:** an existing pre-commit hook keeps its bytes and mode; a refusal leaves the
  pre-push hook alone; no hook reaches a directory other repositories use through
  machine-wide configuration.
- **Accepted:**
  - Another process of the same account replaces the hook after the check. That account can
    already edit the hook at any time.
  - A launcher from another prek path or release is refused although it might work. The
    cost is one `prek install` in the owning checkout.
  - A prek without `--hook-command` cannot confirm a direct launcher, so setup refuses it.
  - On Git older than 2.54, another cause of failure in a linked worktree also reaches the
    fallback. Both prek errors are shown and the second status is returned.
  - Git 2.54 or later registers prek in repository configuration, which older Git ignores.
    If an older Git then uses that repository, prek reports success but commits run no
    check. The managed pre-push hook still checks pushes.
- **Covered elsewhere:** ADR 0112 separates setup failure from a guardrail verdict. The
  managed pre-push hook verifies the pushed commit.

## Threat model

- **Boundary:** the existing hook file supplies bytes this repository did not write. Git
  configuration supplies the path. The operator controls both, and the installed tools.
- **Actor:** another local tool, or an earlier setup, that left a custom hook in place.
- **Control:** the file type is checked first, then the full contents are compared. The
  contents are never executed or evaluated.
- **Out of scope:** a hostile process running as the same account.

## Validation

`scripts/setup-pre-commit-test.sh` drives the real recipe and the installed prek in a
detached linked worktree and covers each table row and the fallback. On macOS with prek
0.6.1, also put a default launcher in a disposable clone's shared hooks directory, confirm
that `prek install` exits 2 in a detached worktree, then run setup there and start the
guardrail. With a custom hook instead, setup must fail and the guardrail must not start.
