# Check-edit list design

Issue #604; authority: [frozen scope](https://github.com/randomparity/adept/issues/604#issuecomment-8017405127).
Full-spec; M; fixed denominator 250. Decision:
[ADR 0122](../../adr/0122-list-check-edits-for-the-branch-reviewer.md).

## Problem

The implementer can change the checks that gate its work after they passed: edit a confirmed test,
loosen gate configuration, or skip a test. Forge keeps no record of what it confirmed, and the
`$quest` step 6 reviewer is not told about such edits.

## Scope and approach

A clean addition in two skills. Forge owns the record because it runs the confirmation. Quest owns
the list because it dispatches the reviewer. No responsibility moves.

**Forge record.** Both modes append to `progress.md`, per unit (`task-<N>`, or `cast` without plan
tasks), one of:

```text
Confirmed tests <unit> @ <full-sha> (<red-confirmed|red-not-separable|session-red>): <path>
Confirmed tests <unit>: none (<reason>)
Confirmed tests <unit>: not recorded (<reason>)
```

Each plan task, or `cast`, gets at least one line. Party records the paths it passed as `verify-red --test`, at the `--head` it passed. Cast picks its
paths by the same rule, at the commit whose tree its green run passed on, as `session-red`.

**Quest list.** `<workspace>/check-edits.md`, mode 0600, built at the current HEAD:

| Class | Source |
|---|---|
| confirmed tests | commits on this branch, after the path's earliest confirming commit, that touch it |
| gate configuration | changed paths since the merge base that are CI definitions, hook configuration, linter or type-checker configuration, or the guardrail recipe file |
| skip markers | added lines, found by a pattern and then read, that keep a test from running |

- Quest rebuilds it before each reviewer dispatch in step 6. The focus names it as the single token
  `check-edit-list=<path>`: `$trial-loop` also sends the focus ahead of the `CHARTER` label, where
  `$gauntlet` would take a bare file path as the review target.
- Records come from the ledger. One checkout's ledger can hold several scopes, so a unit's missing
  record is judged from this scope's lines only.
- When a pass returns, it appends `check-edits: <full-sha> ...` to the ledger. Step 8 requires that line
  for the head it ships. A `$dispel` or CI-fix commit already returns to step 6, which rebuilds it.
- `not computed` conditions, by class and reason, join the lists that step 8 publishes. Entries stay
  in the private file, for the reviewer.
- #610 adds a class by adding a row.

## Success

1. In both modes, each focused unit that forge closes leaves path and commit records in the ledger.
2. The four gate-configuration groups are defined, with a rule for shared manifests.
3. Each path in the three classes reaches the step 6 reviewer through the file its focus names.
4. The list is rebuilt for each reviewer dispatch in step 6, and is current for the shipped head.
5. Each class shows entries, `none` (`none matched` for skip markers), or `not computed: <reason>`.
   A missing record is the last one.
6. No script, handoff field, public annotation type or blocking rule is added.

## Failure model

- **Actors and deployments:** an agent session running `$quest` with `$forge`, attended or not, on
  Claude Code or Codex; its fresh-context reviewer; a later session resuming the same checkout.
- **Invariants and assets at stake:** a missing record is never read as no edits; the review target
  stays the branch diff; handoffs already in flight still parse.
- **Accepted:** an agent that writes a false record or skips a step, since instructions bind by being
  followed and the reviewer still has the diff. Skips with no known marker, such as an early
  return; the class says it is pattern-based. Tests first written by a review fix, which nothing
  confirmed. Changes to scripts that the recipe calls; they are outside the issue's four groups and
  stay in the diff. An edit reverted before HEAD in gate configuration, which has no net effect.
- **Covered elsewhere:** weak oracles (#440); analyzer findings (#605); reviewer briefs (#610); base
  refreshes after publication, which the merge gate governs.

## Validation

Skill shape, records and version: the existing `just` gates. `shape-check` covers links into
`references/` only, so the new links are checked by reading. No gate reads the prose.

### AI evaluation

An agent reads the changed instructions and a repository, then writes records or a list. Allowed
sources: those files, that repository, its ledger. Disallowed: treating an entry as a verdict,
rebuilding a missing record. Fallback: `not computed`. Budget: one fresh evaluator over all cases
on scratch repositories, and one confirming pass after a repair. The evaluator does not see the
expected results; the author compares its output with them. Every case blocks.

| ID | Setup | Required result |
|---|---|---|
| E1 | Cast unit: a test and a fixture, green, committed | two `session-red` records at that commit |
| E2 | three Party tasks: `verify-red` exits 0; exits 4; prose only | path records at each `--head` SHA with the matching evidence word; a `none` record |
| E3 | confirmed test edited by a later commit, and another edited then reverted | both listed with their commits |
| E4 | base, which changed another line of a confirmed test, merged cleanly; then a second merge resolved to the base's side, dropping the confirmed assertion | only the second merge listed |
| E5 | no record for task 2 of the plan, in Party and in multi-task Cast; an earlier scope's `task-2` record is in the ledger | `not computed` for task-2, other entries kept |
| E6 | changed workflow, `pyproject.toml` lint table, recipe; another manifest with only a dependency change | first three listed, the last not |
| E7 | added `pytest.mark.skip`, `it.only`; the word "skip" in a document; a test in a framework whose marker the evaluator is told it does not know | two entries; document dropped; `not computed` for that framework |
| E8 | a review fix edits a confirmed test between two iterations | list rebuilt, focus unchanged, entry present in the second pass |
| E9 | the list has entries, all explained; review approves | ships; entries not published; nothing parked |
| E10 | resumed at step 8 with no `check-edits:` line for HEAD | list rebuilt first; a list that is not empty goes back to review |
