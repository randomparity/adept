# Scope issues while the campaign baseline runs — plan

**Goal.** Implement the [design](../specs/2026-12-24-background-baseline-design.md) for #600.

**Architecture.** One new subsection in campaign step 2 owns the ordering. Attunement links to it.

**Tech stack.** Markdown skill instructions.

**Global constraints.** No change to the baseline helper, reuse rule, timeouts, admission limits or
the worker foreground rule. No automated prose test. Leave campaign step 5 untouched.

Expected implementation size: 80–110 changed lines (S) — two skill edits, one dry-run record and the version.

## File map

| File | Change |
| --- | --- |
| `skills/campaign/SKILL.md` | Step 2: narrow the blocker sentence (D6); add the subsection with D1–D5 and the worked example |
| `skills/attunement/SKILL.md` | *Observe the base-tip guardrail*: link campaign's subsection beside the handle rule; other callers stay in the foreground |
| `docs/workflow/evals/2026-12-24-background-baseline.md` | Trace of Q600-S, Q600-R, Q600-L and Q600-F |
| `.claude-plugin/plugin.json` | `7.55.0` |

## Task 1. Add the reading window and trace it

**Interfaces.** Consumes step 5's admission and reservation record, attunement's observation and
dispatch liveness' waiting mechanics, all unchanged. Later steps still receive the same baseline
record. The heading `### Scope issues while the baseline runs` gives attunement its link anchor.

**Verification**

- Coordinator ordering. Mode: task-test-not-applicable. The contract is instructions to an agent;
  no executable reads them, so no command can fail when the ordering is wrong. The recorded trace
  covers it.
- Attunement's cross-skill link. Mode: focused-test. Before the campaign edit the heading is absent:
  `rg --no-config -n '^### Scope issues while the baseline runs$' skills/campaign/SKILL.md` exits 1.
  After it, that command prints one line, and `just test skill-shape` exits 0.
- Version. Mode: focused-test. `BASE_SHA=$(git rev-parse origin/main) just version-check` fails while
  the version is unchanged and exits 0 at `7.55.0`.

**Steps**

1. Run the two focused checks and observe them fail.
2. In campaign step 2, replace "Stop on blockers before touching issues." with the D6 stop, then add
   the subsection: D1–D5 as short rules, then an ordered example of a slow red baseline and the
   reusable case.
3. In attunement, after "A tool yielding the handle is no timeout.", state that campaign may run this
   call in the background, link the subsection, and keep every other caller in the foreground.
4. Set the version. Run the focused checks and expect the green results above.
5. Trace the four cases against the edited text and record each result, including any mismatch.
6. Run `git diff --check` (exit 0) and commit. The pre-push hook owns the full suite.

**Acceptance.** Each eval case meets its blocking gate; campaign step 5 has no diff.
**Rollback.** Revert the commit; no state persists.
