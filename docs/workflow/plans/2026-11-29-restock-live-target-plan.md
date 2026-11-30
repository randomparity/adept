# Restock live target implementation plan

> Execute with $forge in Cast mode: one tightly coupled instruction/caller/evaluation unit.

Branch: feat/restock-live-target-522. Base: main. Scope: q522-0d1f050e / issue #522.
Expected implementation size: 140–220 changed lines (M) — two skill edits and nine shared-
context JSON packets

## Global Constraints

Preserve existing ownership, required checks, expected-head merge guard, one-refresh limit,
MERGED recovery, scoped cleanup and documented base race. Bash 3.2/macOS and Linux CI.
No executable helper, prose gate, ADR index edit or new external interface beyond the sourced
caller target-name context. Mandatory .claude-plugin/plugin.json=7.14.4. Optional ADR0092 unused.
Guardrails: just test return-to-town; just commit-check; managed push owns full just ci.

## Task 1: Replace the PR-only base comparison and exercise its caller

Files: skills/return-to-town/SKILL.md; skills/restock/SKILL.md;
tests/fixtures/return-to-town/restock-live-target.json; .claude-plugin/plugin.json.

Interfaces: caller context gains EXPECTED_BASE_BRANCH=BASE_BRANCH alongside EXPECTED_HEAD_SHA
and EVALUATED_BASE_SHA. The one GraphQL response exposes state, head, target name, live base OID.
No persisted record format changes. Return typed BASE_CHANGED only for readable expected target
advance; ordinary refusal covers retarget/head/read failures. Existing MERGED result unchanged.

Verification inventory:

- Snapshot/agent decisions, caller migration, recovery and reporting (C1-C5):
  Mode: task-test-not-applicable. These are agent instructions, not executable policy; no
  repository consumer executes the prose, so a test searching it would violate anatomy rule4.
  Use the fixed E1-E9 scenario replay and actual jq field projection from the design instead.
- Nine-case JSON packet syntax: Mode: focused-test. `jq -e` on the fixture must pass;
  deliberately truncate a private copy to prove the parser fails. This validates syntax only.
- Manifest version reservation: Mode: focused-test. `just version-check` with BASE_SHA set to
  origin/main must reject the unchanged baseline version before the bump and pass 7.14.4.

Steps:

1. Stage and freeze nine synthetic packets and controller-only expected outcomes. Create an
   input-only projection; record its hash. Supply the identical projection to both arms and
   explicit baseline/candidate skill paths/blob IDs, with no oracle or other-arm output.
2. Replay baseline in a fresh worker; require E1 BASE_CHANGED instead of merge eligibility.
   Include discordant status/head and target pairs E8/E9. Validate fixture JSON and reject
   one deliberately truncated private copy. Never assert on prose in a gate.
3. Keep common status/check snapshot and include its target branch name. Remove its unused
   historical base value. Add PR-only
   GraphQL entry-binding command, using query below, plus jq projection; refuse GraphQL errors,
   partial response, null PR or missing state/head before decisions. OPEN requires the common
snapshot also be OPEN, with the same expected head/target name;
   refuse discordance before using checks. Require nonempty expected name and live target
   name/OID; compare name before OID. MERGED skips
   target availability/equality, retains expected-head and existing binding requirements.

```graphql
query($owner: String!, $name: String!, $number: Int!) {
  repository(owner: $owner, name: $name) {
    pullRequest(number: $number) {
      state mergedAt headRefOid
      baseRef { name target { oid } }
    }
  }
}
```

4. Restock passes expected target name BASE_BRANCH in its immutable context. Preserve its
   existing first/second BASE_CHANGED recovery paragraph and the match-head/race paragraphs.
5. Run E1-E9 against changed skills, inspect raw outputs and citations, and execute the jq
   projection on stale, advanced and null-target packet values. No live merge arm is run.
6. Set reserved manifest version, run focused suite and commit-check, inspect diff, commit.

Acceptance: design C1-C5 all traced to changes and packets; E1 baseline fails, changed E1-E9
pass; parser mutation fails; version gate red/green; required checks pass. If a guardrail fails,
use current causal evidence or $detect-curse before correction. No deferred work currently.

Rollback: revert the logical implementation commit; fixtures leave no temporary live state.

## Requirement walk

C1 -> task steps1/2/3/5; C2 -> steps3/4/5; C3 -> steps3/5; C4 -> steps3/4/5;
C5 -> steps1/2/5. No placeholders, borrowed helpers, or additional implementation tasks.
