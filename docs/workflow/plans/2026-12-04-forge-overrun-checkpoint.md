# Implement the forge overrun checkpoint

Branch: `feat/forge-overrun-checkpoint-543`; BASE_BRANCH: `main`; scope `q543-f1548dab`.
Spec: [forge overrun checkpoint](../specs/2026-12-04-forge-overrun-checkpoint-design.md).
Expected implementation size: 30–45 changed lines (M) — one inserted forge paragraph of about
28 lines, one quest sentence of about 3 lines, and the one-line version bump.
Fixed design denominator: 250 (M), live triage assessment of complexity M for #543.

Goal: a built diff above 4x the fixed design denominator returns to the operator as a
continue-or-split decision. Architecture: prose contract in `skills/forge/SKILL.md`; its only
caller, `$quest` step 5, supplies the two inputs. No script, no new file under `skills/`.

## Global Constraints

- Anatomy rule 4: no test or gate asserts on prose; never add one for this wording.
- No line reduction, whitespace, joining or consolidation to satisfy a number (#304).
- The denominator is never resized. #542 owns spellcraft's design-ratio thresholds.
- `skills/quest/SKILL.md` gets one sentence only; #540 is editing that file concurrently.
- `.claude-plugin/plugin.json` version is exactly `7.25.0` (reassigned; never derived).
- Lines at most 100 characters; Markdown follows neighbouring paragraphs.

## Task 1: overrun checkpoint and caller inputs (Cast)

Files: modify `skills/forge/SKILL.md`, `skills/quest/SKILL.md`, `.claude-plugin/plugin.json`.

### Interfaces

- Consumes: `$quest` step 5's existing forge hand-in; the `WORK:SCOPE` `interaction` field
  and `design denominator` tracking line; forge's existing ledger, Cast integration check,
  Party final review and result record.
- Provides: forge accepts `design denominator` and `interaction`; on firing it writes
  range-keyed `overrun-checkpoint <range>:` and returns measured size, denominator, ratio and
  split proposal; on a passed-back decision URL it writes `overrun-decision <range>: continue`.

### Verification

- Mode: task-test-not-applicable. Surface: the forge discrepancy prose and the quest hand-in
  sentence. Reason: both are instructions read by a model; no executable consumer parses them
  or the two ledger lines, and anatomy rule 4 forbids asserting on their wording.
- Mode: task-test-not-applicable. Surface: `.claude-plugin/plugin.json` version. Reason: the
  existing `just version-check` gate already validates the field's shape and, in CI, the bump.

### Steps

1. In `skills/forge/SKILL.md`, after the paragraph beginning "Whitespace removal" (it ends
   "removes actual unrequested work."), insert a blank line and this paragraph:

   ```markdown
   **Overrun checkpoint.** When the caller supplies the fixed design denominator, measure the
   built branch once, immediately before the result record — after Cast's assembled-branch
   integration check, or after Party's final review closes with its fixes. The measured size is
   the sum of added and deleted lines from `git diff --numstat "$(git merge-base HEAD
   origin/<BASE_BRANCH>)" HEAD -- . ':(exclude)docs/adr/' ':(exclude)docs/workflow/specs/'
   ':(exclude)docs/workflow/plans/'`: tests count, the design records `$spellcraft` already
   bounds do not, a binary entry counts 0 and is named, and the remote-tracking base keeps a
   stale local base from counting upstream commits. Above `4 × denominator`, compared as
   integers — the smallest multiple at which every band reaches the next band's mapped
   denominator ([ADR 0103](../../docs/adr/0103-forge-build-overrun-checkpoint.md)) — append
   and read back `overrun-checkpoint <base-sha>..<head-sha>: <measured> lines > 4 × <denominator>`
   for the measured range and stop before the result record; for Party this precedes step 6
   retention, and step 1's closed-without-retained resume passes through it first. Return the
   measured size, the denominator, the ratio, and a split proposal: the built changes grouped
   into independently shippable units, each naming its commits or files and the completion
   criteria it serves, and the unit this issue keeps.
   Under an `interactive` charter the caller's `SCOPE CHECKPOINT` asks the operator to continue
   as one PR or split; a continue decision recorded in `WORK:SCOPE` provenance changes no other
   charter field and does not restart design. On split the operator names each split-off
   unit's owning issue; the caller re-freezes the narrowed scope with those units excluded
   under their owners and starts a new design cycle, in which those whole units are removed as
   work the frozen scope no longer requires. Under an `unattended` charter the caller records
   the overrun and split proposal in a `WORK:TRAJECTORY` and continues as one unit. On
   continue the caller passes back the URL of the `WORK:SCOPE` or `WORK:TRAJECTORY` comment
   recording it; append and read back `overrun-decision <base-sha>..<head-sha>: continue <url>`
   and write the result record without measuring again. Both records bind only their exact
   range: a range holding a checkpoint without a decision resumes at this stop, where the caller
   first reads the issue for an already-recorded decision before asking again, and any other
   range, including a split's new build, is measured afresh. The check removes no lines and
   resizes no denominator.
   ```

   The ADR link follows the precedent in `skills/deliver/SKILL.md` (`../../docs/adr/...`).
2. In `skills/quest/SKILL.md` step 5, after "For `full-spec`, pass the plan path.", insert:

   ```markdown
   In both design lanes also pass the fixed design denominator and the charter's `interaction`
   value, and route a forge overrun return as forge's overrun checkpoint directs.
   ```

   Reflow only that paragraph's touched lines to the 100-character limit.
3. Set `.claude-plugin/plugin.json` `"version"` to `"7.25.0"`.
4. Run `just plugin-check` (expect exit 0, no warnings), `just version-check` (expect pass on the
   first two rules), then `just verify` (expect exit 0).
5. Commit: `feat(forge): return a large build overrun to scope checkpoint`.

Acceptance: spec Success 1–4 map to steps 1, 1, 2 and 3–4. Rollback: revert the commit; no
state outside the tree is created.

## Design review dispositions

Two valid passes (lenses `operator-cold-resume`, `anatomy-rules`); all findings accepted-fixed:
measurement moved after Party's final-review fixes and audit claims narrowed; split defined
with operator-named owners; durable `overrun-checkpoint:`/`overrun-decision:` ledger lines;
N grounding restated against mapped denominators; base ref `origin/<BASE_BRANCH>`; design
records excluded from the measured diff; unattended branch grounded in the issue, with the
policy-merge consequence stated. Scope audit: approve; F1-F3 accepted-fixed (continue does
not restart design; `origin/` base reason stated; resume reads the issue before re-asking).
No deferrals.
