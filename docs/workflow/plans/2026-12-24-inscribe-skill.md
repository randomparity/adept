# Inscribe skill implementation plan

Goal: an operator gets reviewer briefs drafted from the repository's own specs and decision records.
Architecture: one instruction file that links to `references/reviewer-briefs.md` for format and selection.
Tech stack: Markdown instructions and Git; no script.
Spec: `docs/workflow/specs/2026-12-24-inscribe-skill-design.md`.

Expected implementation size: 130–180 changed lines (M) — about 150 in the new skill, 4 in the README and cheat sheet, one version line

## Global Constraints

- Only `skills/inscribe/SKILL.md`, `README.md`, `docs/cheatsheet.md`, `docs/workflow/` and
  `.claude-plugin/plugin.json` change.
- `.claude-plugin/plugin.json` version is exactly `7.73.0`.
- The skill links to the format's limits and does not copy them. No script, no supporting file.
- No gate or test asserts on prose. The repository is public: no host paths or private names.
- Conventional commits, imperative, subject at most 72 characters. Branch `feat/inscribe-skill-611`;
  `BASE_BRANCH` `main`.

## Files

| File | Now | After |
|---|---|---|
| `skills/inscribe/SKILL.md` | absent | owns how briefs are drafted, confirmed and written |
| `README.md` | lists skills by group | `inscribe` in the Hygiene row |
| `docs/cheatsheet.md` | situation and skill tables | one situation row, one row after `reincarnate` |
| `references/reviewer-briefs.md` | owns format and selection | unchanged; the skill is a new reader |

## Task 1: the inscribe skill (Cast)

One task: a skill nobody can find, or an entry for a skill that is missing, is not acceptable alone.

**Interfaces.** Consumes the headings `Format` and `Selection` of `references/reviewer-briefs.md`. Produces the
invocation `$inscribe` and files at `.adept/reviewers/<name>.md`.

**Verification**

- Contract: how the skill drafts, confirms and writes. Mode: task-test-not-applicable. It is an instruction an
  agent follows, and no shipped code reads it or a brief, so no executable observation can fail on it; the
  spec's cases E1–E8 judge it.
- Contract: the skill's name, shape and links. Mode: focused-test. `just shape-check` fails while
  the new `SKILL.md` declares a name other than its directory's, and passes once the name is `inscribe`, the
  reference link resolves, and the README and the cheat sheet list it.
- Contract: the declared version. Mode: focused-test. `BASE_SHA=$(git rev-parse origin/main) just version-check`
  fails on the committed design, saying the version is not greater than the base's, and passes once `7.73.0`
  is committed.

**Steps**

1. Run the version check on the committed design; it must fail.
2. Create `skills/inscribe/SKILL.md` with frontmatter name `wrong-name` and run `just shape-check`; it must fail
   and name the mismatch. Set the name to `inscribe`.
3. Write the body: a paragraph on the purpose and the link to the reference; *Bounds* (what it may write, data
   not orders, quoting); then one section for each of the spec's seven steps, in that order, each with the
   rules the spec gives for it, and the outcomes for no sources and for no operator.
4. Add `inscribe` to the Hygiene row of `README.md`, a row "I want my repository's own rules checked in review"
   and a skill row to `docs/cheatsheet.md`.
5. Set the version. Run `just shape-check`, `just plugin-check` and `just records`; commit; run the version
   check again; it must pass.
6. Run the spec's evaluation against the committed skill in scratch repositories outside the checkout, and
   record the commit. Repair and run one confirming pass if a case fails; a second failure parks.

**Acceptance.** The spec's Success items hold when read against the diff, and E1–E8 pass.
**Rollback.** Revert the commits and set a version above the base's. Briefs already written in other repositories stay valid without the skill.
