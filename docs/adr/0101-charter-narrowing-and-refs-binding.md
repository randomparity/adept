# 0101 Record charter narrowing as exclusions and bind unowned narrowing with Refs

## Status

Accepted (2026-12-04)

> **Amended by [0104](0104-telemetry-binds-closing-keyword-or-refs-line.md)**
(2026-12-07): the `## Consequences` bullet saying `$bards-tale` telemetry attributes pull
requests by closing keyword only no longer holds; telemetry also binds a whole-line `Refs #N`,
under the rule that record states. The bullet's last clause, that the issue reads as not closed
until an owner closes it, still holds. The rest of this record stands as written.

## Context

Issue #540: a quest's frozen `WORK:SCOPE` charter can restate its issue more narrowly than the
issue asks, and `$deliver` still ends the pull request with `Closes #N`. Nothing records what
was dropped, the operator approves only the exclusion/owner set, and the issue closes with part
of its request undelivered. The issue proposes a separate charter field and a `Refs #N` trailer.

Four helpers (`deliver-write`, `publish-forge-review`, `publish-handoff`, `refresh-merge`) and
the campaign merge gate bind a pull request to its issue through GitHub's
`closingIssuesReferences`, which a `Refs #N` body does not populate.

## Decision

1. Record each issue criterion or cited code site that the completion criteria do not carry as an
   entry in the existing `exclusions` field: `narrowed from issue: <issue section>: <item> —
   owner: <owner | none>`. When nothing is narrowed the field says `narrowed from issue: none`.
   The entries join the exclusion/owner set, so the existing approval, reuse and delta rules
   cover them. Recorded entry text is authoritative: a recheck adopts it verbatim and reports a
   delta only when an issue item is neither carried nor listed, or a listed item is now carried.
2. On a `$quest` delivery, `$deliver` repeats the entries in the PR body and ends with
   `Closes #N` only when the bound charter records `narrowed from issue: none` or every entry
   names an owner other than `none`. Otherwise it ends with a whole-line `Refs #N`, lists the
   unowned entries as follow-up candidates, keeps every closing keyword out of the body,
   confirms after the write that the PR binds as `refs`, and stops before the PR write when a branch
   commit message carries a closing keyword, because merge and rebase merging land those
   messages on the base. A charter without the record gets `Refs`
   with that reason stated; an unreadable charter stops delivery. A caller whose own skill fixes
   the trailer, such as `$counterspell`, keeps it.
3. A pull request binds issue N when its `closingIssuesReferences` names N in the same
   repository, or when that list is empty and the set of whole-line `Refs #<n>` trailers in its
   body is exactly {N}. One jq definition, `pr_issue_binding`, in
   `skills/quest-log/assets/review-evidence.jq`, is the only implementation; every helper calls
   it.
4. After a `Refs`-bound pull request merges, the issue stays open. A `WORK:TRAJECTORY` naming the
   pull request and the unowned entries (or the missing record) is posted and the issue set to
   `status:needs-human`, by the merging skill when a skill merges, otherwise by the next
   `$return-to-town` reconciliation or `$resurrection` pass. No workflow closes it; an issue that
   closed anyway is reopened and gets the same record and label (operator decision, 2026-12-07).

## Consequences

- Narrowing a worker introduces after campaign approval is an exclusion delta, so it reaches the
  operator before design.
- A charter written before this change carries no narrowing record, so its pull request uses
  `Refs` and leaves the issue open, with the reason stated. That is the fail-closed reading.
- The `Refs` binding reads the pull request body. Anyone who can edit the body can already change
  `closingIssuesReferences`, so this adds no new party who can move the binding.
- Dependents blocked by a `Refs`-merged issue stay blocked until an owner closes or re-scopes it.
  Re-running `$quest N` after an owner decision is the route to the remaining entries. A campaign
  records the row as merged with a `Refs` note: delivered, not closed, and not re-dispatched.
- `$bards-tale` telemetry attributes pull requests by closing keyword only, so it reports
  `Refs`-bound work as having no closer and the issue as not closed until an owner closes it.

## Considered & rejected

- **Do nothing.** verified: issue #540 reports 3 of 61 audited campaign pull requests closing
  their issues with part of the request undelivered under the current `Closes` convention.
- **Record and show narrowing but keep `Closes`.** judgment: fixes disclosure but not the closure;
  issue #540's Expected gates automatic closure on the list.
- **A ninth charter field named `narrowed from issue`.** verified: `skills/quest/SKILL.md`
  instructs "do not add a ninth charter field", and `$spellcraft`, `$oathbind` and `$trial-loop`
  take an exact eight-field block; approval already binds the exclusion set.
- **Block delivery until every narrowed entry has an owner.** judgment: a follow-up owner needs a
  filed issue, and automatic follow-up creation is an approved exclusion of #540.
- **Bind `Refs` pull requests by branch name alone.** verified: `skills/seek-quest/SKILL.md`
  treats the `feat/<slug>-<issue>` suffix only as an occupancy hint, and
  `skills/deliver/scripts/deliver-write` compares `headRefName` to the checkout, not to the issue.
- **Keep `Closes` and reopen the issue after merge.** judgment: auto-close fires on merge and
  releases dependents before any reopen, and readers then see a closed-then-reopened issue.
