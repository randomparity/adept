# Count production files toward the trivial-bugfix limit

Issue: #541. Scope: q541-e2d567a7. No ADR: no decision here changes a contract worth recording.

## Problem

`$quest` step 1 admits a trivial bugfix only when it touches "one or two files", and
`$spellcraft`'s skip rule and `$divination`'s complexity `S` repeat that wording. A repository
whose rules require a sibling test, a functional-test script and a CLI reference-doc update
makes a ten-line fix touch four files, so it loses the no-spec lane and gets a spec longer than
the fix.

## Scope

- `skills/quest/SKILL.md` step 1: the trivial-bugfix bullet reads "one or two production files",
  and one paragraph after the classification list defines the **production diff** in a single
  sentence: the changes to files whose content ships as the behavior the issue changes (source
  code, and instruction files an agent follows, such as a skill's `SKILL.md` or a reference it
  consults), excluding companions the repository's own rules require alongside it (tests,
  functional-test scripts, generated artifacts, mandated documentation, version bumps). No
  per-language list. #542 points at it.
- `skills/spellcraft/SKILL.md` skip rule and `skills/divination/SKILL.md` complexity `S`: say
  "one or two production files" and link to `$quest` step 1 rather than restating the sentence.
- Every hazard exclusion in the three statements is unchanged.
- Version: `.claude-plugin/plugin.json` to `7.29.2` (campaign reassignment). No ownership moves:
  `$quest` already owns classification, and the other two statements already mirror it.

### Failure model

1. **Actors and deployments**
   - An agent classifying an issue under `$quest`, `$spellcraft`, `$divination` or `$campaign`.
2. **Invariants and assets at stake**
   - Hazard exclusions still force design; a SKILL.md edit is not discounted as documentation.
3. **Accepted failure classes**
   - A borderline file (a doc that is the product) is judged by the sentence's "ships as the
     behavior" test; no list settles it. Cost is one lane choice; step 6 re-examines it only
     when a blocking finding survives the review budget.
4. **Covered elsewhere**
   - Light-spec lane and denominators: #542. Hazard wording: excluded, owner none.

## Success

1. The three statements count one or two production files; their hazard lists are byte-identical
   to `origin/main`.
2. The production diff is defined once, in one sentence, in `$quest` step 1, and the other two
   statements link to it.
3. Each new link to `$quest` step 1 resolves to the existing `## 1. Scope the Issue` heading.

## Validation

- Contract: classification wording and the production-diff sentence (Success 1, 2). Mode:
  task-test-not-applicable. The changed surface is prose an agent reads; repository rule 4
  forbids asserting on prose, so review reads the diff against `origin/main`.
- Contract: cross-skill links (Success 3). Mode: task-test-not-applicable. No gate checks
  skill-to-skill anchors (`check-skill-shape.sh` rule 5 covers `references/` links only), and
  adding one is excluded; review resolves each link by hand. `just verify` remains the guardrail.
