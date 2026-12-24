# Minimum prek version in setup

## Problem

`scripts/setup.sh` accepts any prek on `PATH`. `scripts/setup-pre-commit-test.sh` needs
`prek install --scope`, which prek 0.6.1 added; it fails with 0.6.0, the version its message
names. With an older prek, `just setup` succeeds and the pre-push hook then fails.

## Scope

`setup.sh` declares `PREK_MINIMUM_VERSION='0.6.1'` and checks the prek that the operator's
inherited `PATH` selects, because `just hooks` and the suites run that one. If the inherited
`PATH` has none, setup checks the copy its own `PATH` finds. Version components compare as
numbers; an unreadable version counts as too old.

When that prek is too old, setup acts before it installs anything:

- **In uv's tool bin directory** (`uv tool dir --bin`): plan `uv tool install prek@latest`. It
  replaces an exact pin; `uv tool upgrade` and plain `uv tool install prek` keep the pin
  (checked with uv 0.12.19).
- **Anywhere else:** exit 1. Another manager owns that copy; a second would shadow it or be
  shadowed.

A missing prek installs as today, with `prek@latest` on the uv route. After the installs setup
resolves prek again and exits 1 if it is still too old. Each prek failure, a failed uv install
included, names the minimum and the remedy: upgrade or remove the old copy, then re-run.
`--dry-run` makes the same checks, so it prints the reinstall or fails likewise.

`setup-pre-commit-test.sh` probes for `--scope` instead of `--hook-command`, and its message
reads the version from `setup.sh`. README states the behavior.

### Failure model

1. **Actors and deployments:** a developer running `just setup` or `setup.sh --dry-run` on macOS
   or on Linux with apt, dnf or pacman.
2. **Invariants and assets:** a prek outside uv's bin directory is never replaced, and one that
   meets the minimum is never reinstalled.
3. **Accepted:** a prerelease counts as its release number; the channels serve releases. uv
   replaces a foreign old prek in its own bin directory if it already manages prek, and
   otherwise refuses, which fails setup after a clean dry run.
4. **Covered elsewhere:** a launcher that a newer prek no longer generates is refused by
   `setup-pre-commit.sh` (ADR 0119).

## Success

1. An old uv-installed prek is reinstalled, and setup exits 0 when the new one meets the minimum.
2. An old prek from elsewhere, or one still old after the reinstall, exits 1 with the minimum
   and the remedy.
3. A prek at or above the minimum causes no prek command.
4. Only `setup.sh` declares the minimum; the suite reads it there.

## Validation

- **Version check, routes and verdict** — Mode: focused-test. `scripts/setup-test.sh`, stub `prek`
  and `uv`; the minimum and 0.10.0 pass. Expected red: a 0.4.3 prek gives exit 0 and no uv
  command. Green: `just test setup-test`.
- **Suite message** — Mode: focused-test. Run `scripts/setup-pre-commit-test.sh` with a stub prek
  lacking `--scope` and a changed minimum in a scratch copy. Expected red: the message keeps
  the old number. Green: it names the changed one.
- **README and comments** — Mode: task-test-not-applicable. Prose that no program reads.
