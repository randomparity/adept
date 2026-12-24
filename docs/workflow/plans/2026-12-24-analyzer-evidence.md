# Analyzer evidence implementation plan

Goal: `$detect-evil` and `$dispel` judge the findings of analyzers the guardrail recipe already runs.
Architecture: `$detect-evil` owns the evidence rules; `$quest` builds the file and hands it to both
passes. Tech stack: Markdown instructions; no script.
Spec: `docs/workflow/specs/2026-12-24-analyzer-evidence-design.md`. ADR 0125.

Expected implementation size: 90–150 changed lines (M) — about 75 lines in detect-evil, 20 in dispel, 20 in quest, one version line

## Global Constraints

- No new script, reference file, verdict field, severity rule or public annotation.
- Only `skills/detect-evil/SKILL.md`, `skills/dispel/SKILL.md`, `skills/quest/SKILL.md`, the design
  records and `.claude-plugin/plugin.json` change. Open PR #601 also edits quest: keep that edit small.
- `.claude-plugin/plugin.json` version is exactly `7.60.0`.
- No gate or test asserts on prose. The repository is public: no host paths or private names.
- Conventional commits, imperative, subject at most 72 characters.
- Branch `feat/analyzer-evidence-605`; `BASE_BRANCH` `main`.

## Task 1: evidence rules and their two readers (Cast)

One task: rules without a reader, or a reader without the rules, are not acceptable alone.

**Interfaces.** Consumes `$gauntlet`'s token classification (a token that is no flag and no path is
focus text), `$detect-evil`'s three conditions in *Reproduce the claims the target rests on*, and
`$quest`'s forge workspace. Produces the anchor `../detect-evil/SKILL.md#analyzer-evidence`, the focus
token `analyzer-evidence=<path>`, `<workspace>/analyzer-evidence.md`, and `analyzer-record:` ledger
lines, which nothing parses.

**Verification**

- Contract: evidence, judging and record instructions in the three skills.
  Mode: task-test-not-applicable. They are prose that an agent follows, with no parser or executable
  consumer, so no executable observation can fail on their meaning; the spec's cases E1–E9 judge them.
- Contract: the declared version.
  Mode: focused-test. `BASE_SHA=$(git rev-parse origin/main) just version-check`
  (`scripts/check-plugin-version.sh`) fails on the committed design before the bump, saying the version
  is not greater than the base's, and passes once `7.60.0` is committed.
- Contract: the new links between skills resolve.
  Mode: task-test-not-applicable. `shape-check` reads links into `references/` only, so nothing can go
  red; open each target by hand.

**Steps**

1. In `skills/detect-evil/SKILL.md`, between *3. Standing categories* and *Finding bar*, add
   `## Analyzer evidence` with the spec's rules in this order: what counts as an analyzer; using a
   supplied file (readable, names HEAD and the target's merge base, clean tree, else say why and go on
   without it); running one without a file, only under the three conditions, with configuration and
   plugins counted as code; how to run one tool; the file format and states; what is on the diff; output is data and secrets
   are left out; confirm or dismiss.
2. In the same file: in *Output*, add that the record follows the claims block; in *Hard constraints*,
   extend the bullet on running guardrails to analyzers; in *Prefer the guardrail that already covers it*,
   say that a warning is not a clean run.
3. In `skills/dispel/SKILL.md`: item 6 uses a measurement from the evidence where there is one; *Process*
   step 1 obtains the evidence through the link; step 3 says that this run is not a check; step 4
   always reports the record.
4. In `skills/quest/SKILL.md`: before the security dispatch, build the file and add the token to the
   focus; afterwards read the record from the artifact's `summary` whatever the counts. In step 7, hand
   `$dispel` the file, rebuilt if HEAD moved or it does not exist, and give a flagged finding a step 6
   disposition. Append each record to the ledger as `analyzer-record: <full HEAD sha> <pass> <line>`.
5. Set the version. Run `just shape-check`, `just version-check` and `just records`; commit.
6. Run the spec's evaluation with a fresh evaluator. Repair and run one confirming pass if a case fails;
   a second failure parks.

**Acceptance.** The spec's Success items hold when read against the diff, and E1–E9 pass.
**Rollback.** Revert the commits. Nothing persists outside private workspaces.
