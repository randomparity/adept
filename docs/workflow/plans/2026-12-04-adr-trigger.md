# ADR trigger requires a contract condition — plan

Goal: implement [the spec](../specs/2026-12-04-adr-trigger-design.md) for issue #545.
Architecture: two prose edits to skill instructions plus the version bump; no code.
Tech stack: Markdown skills; gates via `just`.

Expected implementation size: 25–35 changed lines (S) — one replaced paragraph, one changed
line, one version line.

## Global Constraints

- Plugin version in `.claude-plugin/plugin.json` is exactly `7.24.3` (campaign assignment;
  reassigned from `7.19.5` after the base moved).
- Lines at most 100 characters; no absolute host paths (`scripts/check-public-safety.sh`).
- No gate or test asserts on prose (repository rule 4).

## Task 1: Two-condition ADR trigger

Files: modify `skills/spellcraft/SKILL.md`, `skills/quest/SKILL.md`,
`.claude-plugin/plugin.json`.
Interfaces: none consumed or produced.

Verification:

- Spellcraft trigger prose — `Mode: task-test-not-applicable`: instruction prose with no
  executable consumer; rule 4 forbids prose assertions.
- Quest restatement — `Mode: task-test-not-applicable`: same reason.
- Version `7.24.3` — `Mode: task-test-not-applicable`: the strictly-greater rule needs
  `BASE_SHA`, which only CI sets, so `just version-check` passes locally at both the base version
  and `7.24.3`; CI's required version check covers it.

Steps:

1. In `skills/spellcraft/SKILL.md` step 1, replace the paragraph starting "For decisions with
   viable alternatives" (through its five-item section list) and the paragraph starting "That
   list selects on the **kind**" with:

   ```markdown
   Write or update an ADR under `docs/adr/` for a decision that meets two conditions: it has
   viable alternatives, **and** it governs a contract a later reader must not unknowingly
   reverse — a public or persisted interface, a security or failure policy, an ownership
   boundary across modules (layer boundaries, interface splits), or something costly to undo
   (migration sequencing, rollback strategy). The record carries:

   - Status
   - Context
   - Decision
   - Consequences
   - Considered & rejected

   Both conditions select on the **kind** of decision, never its size: a decision meeting
   both earns a record even when it is small, because a decision with no record is worse than
   a record that is too long. Never skip that ADR to keep it short — what scales to the
   decision is the record's length. A decision meeting only the first condition — such as a
   choice local to one function — is recorded in the spec, or in a code comment beside the
   code it governs, not in an ADR.
   ```

2. In `skills/quest/SKILL.md` step 3, change "plus an ADR only when a decision has viable
   alternatives, and writes no plan." to "plus an ADR only when a decision meets
   `$spellcraft`'s ADR trigger, and writes no plan." Rewrap only that sentence's lines.
3. Set `"version": "7.24.3"` in `.claude-plugin/plugin.json`.
4. Run `just verify`; expect exit 0 (version-check notes the bump rule needs `BASE_SHA`).
5. Commit: `feat(spellcraft): require a contract condition for an ADR`.

Acceptance: the spec's four Success bullets hold on read-back. Rollback: revert the commit.
