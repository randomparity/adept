# Remove the grep -q pipeline race

Issue: #550. Scope: q550-8494402f. No ADR: no decision here has a viable alternative inside scope.

## Problem

ShellCheck 0.12.0 adds SC2337: under `pipefail`, `producer | grep -q` can report failure
after a match, because `grep -q` exits on its first match and the producer may then die of
SIGPIPE. CI job 145109550294 reports 44 such sites in nine files, and `just lint` fails on them.

## Scope

Rewrite only those 44 sites so `grep` reads no pipe:

- In-memory text (`printf '%s' "$x" | grep …` or `printf '%s\n' "$x" | grep …`) becomes
  `grep … <<<"$x"`. Grep flags, patterns and the surrounding `if`, `!`, `&&`, `||` stay as
  they are. At the four `printf '%s'` sites the value is non-empty or the pattern cannot
  match an empty line, so the here-string's added newline cannot change a match.
- A command producer (`git ls-files`, `git ls-tree`, `od`) is captured into a variable in its
  own statement, guarded so a producer failure takes the site's own failure path (`fail`,
  `fail_case`, `exit 1`) rather than reading as "no match"; then matched with a here-string.
- Each `.github/scripts/` file receives the byte-identical edit of its
  `skills/tome-of-lore/assets/` twin.

Version: `.claude-plugin/plugin.json` to `7.24.1` (campaign assignment). No ownership moves.

### Failure model

1. **Actors and deployments**
   - Local developers running `just` under Bash 3.2 or later; CI `suite` jobs on ubuntu and macOS.
   - Repositories running the installed `check-records.sh` / `migrate-records.sh` gate.
2. **Invariants and assets at stake**
   - Each rewritten check keeps its match decision for identical input; rewritten test
     assertions still fail when their behaviour breaks; twins stay byte-identical.
3. **Accepted failure classes**
   - `| grep -q` sites the CI log does not list: excluded by the operator ("fixing findings not
     in the CI log"); `grep -q` without `pipefail` is not raced the same way.
   - A failing producer now fails the case by name instead of counting as a mismatch.
4. **Covered elsewhere**
   - ShellCheck pinning and a version gate: excluded, owner none. Twin identity: `just records`.

## Success

1. ShellCheck 0.12.0 over the `just lint` inventory reports no finding at all.
2. `just verify` passes on ShellCheck 0.11.0 locally, and CI `suite` passes on 0.12.0.
3. In each touched suite, one mutated site per rewrite form it contains turns the suite red.
4. `just records` reports the twins identical.

## Validation

- Contract: lint cleanliness (Success 1). Mode: focused-test. Run the 0.12.0 binary as
  `shellcheck -x` over `scripts/list-shell-sources.sh --all -z`. Red now: 44 SC2337. Green:
  exit 0.
- Contract: unchanged match decisions in gate scripts and tests (Success 2, 3). Mode:
  focused-test. `just test list-shell-sources check-public-safety publish-handoff` and
  `just records` (the only runner of both `check-records-test.sh` copies) pass. Mutation per
  Success 3 forms (`-q`, `-qxF`, `-qE`, negated, captured producer): invert the pattern, or
  replace a producer with `false`; the owning suite goes red; restore.
- Contract: twin identity (Success 4). Mode: focused-test. `just records` passes; a one-byte
  twin difference makes it fail.
