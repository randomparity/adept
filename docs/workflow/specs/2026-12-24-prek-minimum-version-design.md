# Minimum prek version in setup

## Problem

`scripts/setup.sh` accepts any prek on `PATH`. `scripts/setup-pre-commit-test.sh` needs
`prek install --hook-command`, which prek 0.6.0 added. With an older prek, `just setup` succeeds
and the full suite then fails in the pre-push hook (issue #626).

## Scope

`setup.sh` declares `PREK_MINIMUM_VERSION='0.6.0'` and checks the prek that the operator's
inherited `PATH` selects, because `just hooks` and the suites run that one. If the inherited
`PATH` has none, setup checks the copy its own `PATH` finds. A version that cannot be read
counts as too old.

When that prek is too old, setup acts before it installs anything:

- **In uv's tool bin directory** (`uv tool dir --bin`): plan `uv tool install prek@latest`. It
  replaces an exact pin; `uv tool upgrade` and plain `uv tool install prek` keep the pin
  (checked with uv 0.12.19). Without `--force`, uv refuses to overwrite a file it does not own.
- **Anywhere else:** exit 1. Another manager owns the copy, and a second one would shadow it or
  be shadowed.

A missing prek installs as today, except that the uv route also asks for `prek@latest`. After the
installs setup resolves prek again and exits 1 if it is still too old. Each prek failure, a failed
uv install included, names the path, the version found, the minimum, and the remedy: upgrade or
remove that copy, then re-run. `--dry-run` runs the same read-only checks, so it prints the
reinstall or fails as a real run would.

`setup-pre-commit-test.sh` keeps its `--hook-command` probe, which tests the capability itself and
also covers hosts that never ran setup. Its message reads the version from `setup.sh`. README
states the behavior. No ownership moves.

### Failure model

1. **Actors and deployments:** a developer running `just setup` or `setup.sh --dry-run` on macOS
   or on Linux with apt, dnf or pacman.
2. **Invariants and assets:** a prek that uv does not own is never replaced, and one that meets
   the minimum is never reinstalled.
3. **Accepted:** a prerelease counts as its release number, since prek's channels serve releases.
   A foreign file in uv's bin directory passes the dry run; the real run fails without
   changing it. A tool missing alongside a foreign old prek is not installed until the re-run.
4. **Covered elsewhere:** a launcher that a newer prek no longer generates is refused by
   `setup-pre-commit.sh` (ADR 0119).

## Success

1. An old uv-installed prek is reinstalled, and setup exits 0 when the new one meets the minimum.
2. An old prek from elsewhere, or one still old after the reinstall, exits 1 with the minimum
   and the remedy.
3. A prek at or above the minimum causes no prek command.
4. The minimum appears as a literal in `setup.sh` only, among the scripts.

## Validation

- **Version check, routes and verdict** — Mode: focused-test. `scripts/setup-test.sh`, with stub
  `prek` and `uv`. Expected red: a 0.4.3 prek gives exit 0 and no uv command. Green:
  `just test setup-test`.
- **Suite message** — Mode: focused-test. Run `scripts/setup-pre-commit-test.sh` with a stub prek
  lacking `--hook-command` and a changed minimum in a scratch copy. Expected red: the message
  keeps the old number. Green: it names the changed one.
- **README and comments** — Mode: task-test-not-applicable. Prose that no program reads.
