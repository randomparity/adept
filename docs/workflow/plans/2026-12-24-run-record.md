# Cumulative run record implementation plan

Goal: keep one record on the issue of what its runs cost the operator.
Architecture: quest-log defines a new annotation type; quest, campaign and return-to-town each state
when they write it. Tech stack: Markdown instructions; no script.
Spec: `docs/workflow/specs/2026-12-24-run-record-design.md`. ADR 0123.

Expected implementation size: 90–140 changed lines (M) — about 75 lines in quest-log, 15 in quest, 10 each in campaign and return-to-town, one version line

## Global Constraints

- No new script, park composer, token field or `status:` value; `publish-handoff` is unchanged.
- Only `skills/quest-log/SKILL.md`, `skills/quest/`, `skills/campaign/SKILL.md`,
  `skills/return-to-town/SKILL.md`, the design records and `.claude-plugin/plugin.json` change. Keep
  the edits to quest small; open PR #601 also edits it.
- `.claude-plugin/plugin.json` version is exactly `7.52.0`.
- No gate or test asserts on prose. The repository is public: no host paths or private names.
- Conventional commits, imperative, subject at most 72 characters.
- Branch `feat/run-record-606`; `BASE_BRANCH` `main`.

## Task 1: definition and its three writers (Cast)

One task: a definition nobody writes, or a writer with no definition, is not acceptable alone.

**Interfaces.** Consumes quest-log's `post_annotation` recipe and `WORK:SCOPE` tokens, the
`<rounds>/<charters>` figure of quest step 6, and the campaign manifest's private notes. Produces the
`WORK:RUN-RECORD` type and the anchor `#the-run-record`, which the writers link and #608 reads.

**Verification**

- Contract: the record's definition and the writers' moments.
  Mode: task-test-not-applicable. They are prose that an agent follows, and no shipped code parses
  the record until #608, so no executable observation can fail on them; cases E1–E11 judge them.
- Contract: the read command returns the latest trusted record, or `none`, and the names from every block.
  Mode: task-test-not-applicable for the repository's suites, since no shipped file executes it. Run
  its filter by hand on a live issue without a record and on fixture JSON with a stranger's and a bot's record.
- Contract: the declared version.
  Mode: focused-test. `BASE_SHA=$(git rev-parse origin/main) just version-check` fails on the
  committed design before the bump, saying the version is not greater than the base's, and passes
  once `7.52.0` is committed.

**Steps**

1. In `skills/quest-log/SKILL.md`, add a `WORK:RUN-RECORD` row to the annotation type table: posted on
   the issue; when a run parks, asks its dispatcher, hands off, or a campaign row ends; one row of counts per run.
2. After `### WORK:REVIEW payload shape`, add `### The run record` with the spec's example, key table,
   one-class rule, value and absence rules, tally rule, write procedure, failure rule, and this read:

   ```bash
   gh issue view "$N" --repo "$REPO" --json number,comments --jq '
     def block($t): .body | test("(?m)^<!-- WORK:" + $t + " -->$")
       and test("(?m)^<!-- " + $t + ":COMPLETE -->$");
     ([.comments[] | select(block("RUN-RECORD"))
       | select(.viewerDidAuthor or (.authorAssociation | IN("OWNER", "MEMBER", "COLLABORATOR")))
       | .body] | last // "none"),
     "named on the issue:",
     ("\\bq\(.number)-[0-9a-f]{8}\\b" as $run
       | "[0-9A-Za-z-]{1,64}-[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}" as $campaign
       | [.comments[] | select(block("SCOPE") or block("RUN-RECORD")) | .body
           | match($run, $campaign; "g").string] | unique[])'
   ```

   Say that a nonzero exit is a failed read, which is not `none`, and that a campaign's row key is
   `campaign:` and the identity.
3. In `skills/quest/SKILL.md`: in **Keep the durable facts durable**, add the run-record tally to the
   facts to keep; in SCOPE CHECKPOINT, write the record before ending the turn on a question to the
   dispatcher, and after an unattended park; in *On a Blocker*, add step 3, write the record after
   the label.
4. In `skills/return-to-town/SKILL.md`, *Record the author handshake*: before the helper, a quest's
   hand-off writes the record with the quest's counts, as `unknown` where its tally is lost. A park
   this skill makes inside a quest writes it again. Restock's PR-only mode and a caller that is not a
   `$quest` run skip it.
5. In `skills/campaign/SKILL.md`: keep each row's own counts in the manifest's private notes; write
   them when a row it dispatched or parked is recorded `merged`, `closed` or `blocked`,
   `blocked: awaiting human merge` (step 6) included. A row held before dispatch writes nothing.
6. Set the version. Run `just shape-check`, `just version-check`, `just records` and the Markdown
   checks; commit.
7. Run the evaluation with a fresh evaluator. Repair and run one confirming pass if a case fails; a
   second failure parks.

**Acceptance.** The spec's Success items hold when read against the diff, and E1–E11 pass.
**Rollback.** Revert the commits. Posted records stay as inert comments.
