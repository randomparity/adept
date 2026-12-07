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
  `exclusions` entry `narrowed from issue: <issue section>: <item> — owner: <owner | none>`;
  none narrowed writes `narrowed from issue: none`. An owner is a tracker issue or named party;
  `none` is no owner. Entries supplied by a caller are adopted verbatim (ADR 0101 decision 1).
- **`skills/campaign/SKILL.md`.** Plan confirmation's non-goals table derives and shows the same
  entries per row, marking owner-`none` entries as leaving the issue open; the manifest's recorded
  entries are what workers receive. The merge gate's "must close its assigned issue" bullet
  becomes "must bind" under the shared predicate. The post-merge check applies the `Refs` rule
  instead of closing, records the row merged with a `Refs` note, and holds its dependents.
- **`skills/deliver/SKILL.md`.** ADR 0101 decision 2: on a `$quest` delivery read the latest
  complete `WORK:SCOPE` whose token equals the claim token, repeat the entries under `Narrowed
  from issue` (item text in code spans), and choose the trailer. A `Refs` body carries no closing
  keyword, and neither does any branch commit message (checked before the PR write); after the
  create or edit, re-read the PR and require `pr_issue_binding` = `refs`.
- **`skills/quest-log/assets/review-evidence.jq`.** New `pr_issue_binding($issue; $repo)`
  returning `closes`, `refs` or `none` (ADR 0101 decision 3). A `Refs` trailer is a whole line
  `Refs #<n>` with no leading zero, optionally ending in a carriage return.
- **Helpers** `deliver-write` (`pr-edit`), `publish-forge-review`, `publish-handoff`,
  `refresh-merge`: request `body`, and accept `closes` or `refs` from `pr_issue_binding` where
  they accepted a matching closing reference. `refresh-merge` keeps its "exactly one closing
  reference" condition for `closes`. `publish-handoff`'s refusal names both trailers.
  `deliver-write` reports a jq fault separately from a mismatch.
- **`skills/quest-log/SKILL.md` Cross-issue linking** owns the convention: both trailers, the
  predicate, and the post-merge `Refs` rule with its owners (ADR 0101 decision 4).
- **Readers** `skills/return-to-town/SKILL.md` (hand-off note tells a human merger the issue stays
  open; operator-merge path and post-merge reconciliation apply the `Refs` rule),
  `skills/resurrection/SKILL.md` (a merged `Refs` PR plans the `Refs` rule, never a close),
  `skills/seek-quest/SKILL.md` (an open PR with a whole-line `Refs #N` occupies N).

Not changed: counterspell's trailer convention, past pull requests, follow-up issue creation
(approved exclusions), `references/merge-gate.md`, and `$bards-tale` telemetry, which reports
`Refs`-bound work as having no closer (ADR 0101 consequences).

## Failure model

1. **Actors and deployments** — a quest or campaign worker writing the charter and PR body; a
   campaign orchestrator or operator merging; repository collaborators who can edit a PR body.
2. **Invariants and assets at stake** — an issue closes automatically only when nothing it asked
   for is dropped without an owner; a helper writes only to the issue its PR binds; the
   merge gate's binding check.
3. **Accepted failure classes** — a worker that misjudges what the issue asked: held by the
   exclusion approval and branch review, not mechanically; a collaborator who edits the body to
   rebind: already possible through `closingIssuesReferences`; a pre-change charter yields
   `Refs`: bounded to in-flight work and fails toward leaving an issue open, with the reason stated.
4. **Covered elsewhere** — claim ownership: `tracker.sh claim-verify`; head binding: merge-gate.

Threat model: two boundaries widen. The PR body is read by four helpers; control: the
whole-line, exact-set predicate, used only when GitHub reports no closing reference, and
existing claim, branch, cross-repository and head checks still apply. The issue's `WORK:SCOPE`
comment now selects the trailer, and anyone who can comment can post a block carrying the
published token; control: `$deliver` reads only the block authored by the claim's producer,
fences entry text so it cannot close another issue, and re-reads the PR binding after writing.
Out of scope: a collaborator with write access, as above.

## Success

1. A `$quest` charter's `exclusions` carries `narrowed from issue: none` or one entry, with owner,
   per uncarried issue criterion or cited site.
2. Those entries appear in the interactive approval set and the campaign non-goals table.
3. A `$quest` PR body repeats them.
4. `$deliver` writes `Closes #N` exactly in decision 2's cases on a `$quest` delivery, and a
   whole-line `Refs #N` with no closing keyword otherwise.
5. The predicate accepts `closes` and `refs` bindings and refuses a different, multiple, absent or
   leading-zero trailer and a closing reference to another issue; each helper accepts a
   `Refs`-bound PR and refuses one naming another issue.
6. Once the merging skill, `$return-to-town` reconciliation or `$resurrection` runs, a merged
   `Refs`-bound PR's issue is open and `status:needs-human`, and none of the named readers closes it.

## Validation

- `pr_issue_binding` (Success 5): `focused-test`. Every predicate case in the deliver-write suite;
  one accept and one refuse case in each of the publish-forge-review, publish-handoff and
  refresh-merge suites.
- Success 1-4, 6 (skill prose): `task-test-not-applicable` — model instructions with no executable
  consumer; asserting their wording would breach anatomy rule 4. Covered by review.
