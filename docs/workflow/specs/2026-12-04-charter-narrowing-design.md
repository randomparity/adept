# Charter narrowing disclosure and the Refs binding — design

Issue: #540. Decision record: [ADR 0101](../../adr/0101-charter-narrowing-and-refs-binding.md).

## Problem

A quest's charter can carry less than its issue asks. Nothing records the difference, the
operator approves only exclusions, and `$deliver` writes `Closes #N` regardless, so the issue
closes with part of its request undelivered and no follow-up.

## Scope

Changes, by owner:

- **`skills/quest/SKILL.md`, Frozen scope charter.** Before exclusion approval, compare the
  issue's stated expected behavior and acceptance criteria, and each code site its evidence
  section cites, against the completion criteria and surface. Each item not carried becomes an
  `exclusions` entry `narrowed from issue: <item> (<issue section>) — owner: <owner | none>`;
  none narrowed writes `narrowed from issue: none`. An owner is a tracker issue or named party;
  `none` is no owner. The existing approval and reuse rules then cover the entries.
- **`skills/campaign/SKILL.md`.** Plan confirmation's non-goals table derives and shows the same
  entries per row, marking those with owner `none` as leaving the issue open. The merge gate's
  "must close its assigned issue" bullet becomes "must bind" under the shared predicate, and the
  post-merge auto-close check applies the `Refs` rule instead of closing.
- **`skills/deliver/SKILL.md`.** Read the latest complete `WORK:SCOPE` whose token equals the claim
  token. Repeat every narrowed entry in the PR body under `Narrowed from issue`. End with
  `Closes #N` only when the record says `none` or every entry has an owner; otherwise end with a
  whole-line `Refs #N` and list the unowned entries as follow-up candidates. An unreadable charter
  or one without the record uses `Refs`.
- **`skills/quest-log/assets/review-evidence.jq`.** New `pr_issue_binding($issue; $repo)`
  returning `closes`, `refs` or `none` (ADR 0101 decision 3). A `Refs` trailer is a whole line
  `Refs #<n>` with no leading zero, optionally ending in a carriage return.
- **Helpers** `deliver-write` (`pr-edit`), `publish-forge-review`, `publish-handoff`,
  `refresh-merge`: request `body`, and accept `closes` or `refs` from `pr_issue_binding` where
  they accepted a matching closing reference. `refresh-merge` keeps its "exactly one closing
  reference" condition for the `closes` case. `publish-handoff`'s refusal message names both
  trailers.
- **`skills/quest-log/SKILL.md` Cross-issue linking** owns the convention: both trailers, the
  predicate, and the post-merge `Refs` rule (ADR 0101 decision 4).
- **Readers** `skills/return-to-town/SKILL.md` (operator-merge path, post-merge reconciliation,
  hand-off note), `skills/resurrection/SKILL.md` (merged `Refs` PR plans the `Refs` rule, never a
  close), `skills/seek-quest/SKILL.md` (an open PR with a whole-line `Refs #N` occupies N).

Not changed: counterspell's hotfix convention, past pull requests, follow-up issue creation
(approved exclusions), `references/merge-gate.md`.

## Failure model

1. **Actors and deployments** — a quest or campaign worker writing the charter and PR body; a
   campaign orchestrator or operator merging; repository collaborators who can edit a PR body.
2. **Invariants and assets at stake** — an issue closes automatically only when nothing it asked
   for is dropped without an owner; a helper writes only to the issue its PR binds; the
   merge gate's binding check.
3. **Accepted failure classes** — a worker that misjudges what the issue asked: held by the
   exclusion approval and branch review, not mechanically; a collaborator who edits the body to
   rebind: already possible through `closingIssuesReferences`; a pre-change charter yields
   `Refs`: bounded to in-flight work and fails toward leaving an issue open.
4. **Covered elsewhere** — claim ownership: `tracker.sh claim-verify`; head binding: merge-gate.

Threat model: the one widened boundary is the PR body read by four helpers. Control: the
whole-line, exact-set predicate, used only when GitHub reports no closing reference, and
existing claim, branch, cross-repository and head checks still apply. Out of scope: a
collaborator with write access, as above.

## Success

1. A frozen charter's `exclusions` carries `narrowed from issue: none` or one entry, with owner,
   per uncarried issue criterion or cited site.
2. Those entries appear in the interactive approval set and the campaign non-goals table.
3. The PR body repeats them.
4. `$deliver` writes `Closes #N` exactly in the cases above, and `Refs #N` otherwise.
5. Each of the four helpers accepts a `Refs`-bound PR for issue N and refuses one whose trailers
   name another issue, several issues, or no issue.
6. A merged `Refs`-bound PR leaves its issue open and `status:needs-human`, and no reader closes it.

## Validation

- `pr_issue_binding`: `focused-test` in each helper suite (deliver-write, publish-forge-review,
  publish-handoff, refresh-merge) — `refs` accepted, wrong, multiple and absent trailers refused.
- Success 1-4, 6 (skill prose): `task-test-not-applicable` — model instructions with no executable
  consumer; asserting their wording would breach anatomy rule 4. Covered by review.
