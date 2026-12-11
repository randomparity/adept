# 0117 Reuse standard prek pre-commit shims

## Status

Accepted (2026-12-10)

## Context

Issue #586 reproduced a detached worktree setup failure on macOS with prek 0.6.1.
Git already runs the pre-commit file in the shared hooks directory. Installing from
one linked checkout can affect the other checkouts. Under ADR 0112 a failed setup
leaves the guardrail unrun.

## Decision

Look up Git's effective pre-commit path. At a repository-owned destination, an absent file takes the existing
`prek install` path, including configuration-based registration where prek selects it.
Reuse an executable regular file whose complete contents match a standard version-4
prek pre-commit launcher. Accept the default launcher targeting the installed prek
with its quoted or unquoted path, and the direct `prek` launcher. Read the file as
data. Refuse setup for a hooks-path setting from outside repository configuration,
including when the pre-commit file is absent. The subsequent pre-push write also
uses this directory.
Leave its contents and mode intact. Refuse custom wrappers, unrecognized
contents, non-executable files, symlinks and special files with a diagnostic.

## Consequences

The repository can prepare a linked baseline without replacing another checkout's
pre-commit executable. A new upstream shim format requires inspection before reuse.
The existing pre-push installer and its foreign-hook checks still run after success.

## Considered & rejected

- Retain unconditional installation. verified: on macOS, prek 0.6.1 and Git 2.54.0,
  `prek install` in a detached worktree with a shared shim returned 2.
- Trust the generated ID. verified: `prek install --git-dir <temporary-dir>` and
  the same command with `--hook-command prek` generated different launcher bodies
  carrying the same ID on prek 0.6.1.
- Replace the hook with a repo-scoped installation. verified: issue #586 reports a
  successful installation that changed the shared hook bytes.
