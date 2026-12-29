# Agreement and split implementation plan

Goal: a plan records what several observations must agree on, and a split says what it removes.
Architecture: `$spellcraft` owns the record and the review focus, `$forge` checks for the record, and
`$trial-loop` owns the recommendation. Tech stack: Markdown instructions; no script.
Spec: `docs/workflow/specs/2026-12-29-agreement-and-split-design.md`. ADR 0129.

Expected implementation size: 50–90 changed lines (M) — about 40 in spellcraft, 25 in trial-loop, 5 in forge, one version line

## Global Constraints

- Only `skills/spellcraft/SKILL.md`, `skills/trial-loop/SKILL.md`, `skills/forge/SKILL.md`, the design
  records and `.claude-plugin/plugin.json` change.
- `.claude-plugin/plugin.json` version is exactly `7.74.0`.
- No new review pass, verification mode, trigger or script. The checkpoint keeps four options.
- No gate or test asserts on prose. The repository is public: no host paths or private names.
- Conventional commits, imperative, subject at most 72 characters.
- Branch `feat/agreement-and-split-641`; `BASE_BRANCH` `main`.

## Task 1: the record, its review and the recommendation (Cast)

One task: the redesign puts its cases in the record, so neither half is complete alone.

**Interfaces.** Consumes the two verification modes, the design-review focus text and the checkpoint's
options and table. Produces the fields Observations, Agreement, Invalidated by and Refusal.

**Verification**

- Contract: the record, the review focus, forge's check and the split rule. Mode:
  task-test-not-applicable. They are instructions an agent follows and no shipped code reads the fields,
  so no executable observation can fail on them; the spec's cases D1 to S4 judge them.
- Contract: the declared version. Mode: focused-test. `BASE_SHA=$(git rev-parse origin/main) just
  version-check` fails on the committed design, saying the version is not greater than the base's, and
  passes once `7.74.0` is committed.

**Steps**

1. `skills/spellcraft/SKILL.md`:
   - step 2, **Verification** inventory: after the two modes, add the four fields and when they apply;
     add the missing record to the list of plan defects; after an approved redesign, cover the listed cases.
   - step 1, light lane: its Validation section uses the same record.
   - step 3, focus text: add one paragraph for both lanes that has the reviewer follow the calls.
2. `skills/forge/SKILL.md`, inventory check: add the record beside the two modes.
3. `skills/trial-loop/SKILL.md`, *Convergence checkpoint*: extend options 1 and 2, list the fixed
   blocking findings in item 4, bound the inherited-gap rule to the size and round rows, link ADR 0129.
4. Set the version. Run `just shape-check`, `just version-check`, `just records`; commit.
5. Run the spec's ten cases with the [frozen packets](https://github.com/randomparity/adept/issues/641#issuecomment-8186308365)
   (D3 and D4 are linked from the spec's table) and post the results on #641. If one fails, repair and run it once more; a second failure parks.

**Acceptance.** The spec's Success items hold when read against the diff.
**Rollback.** Revert the commits.
