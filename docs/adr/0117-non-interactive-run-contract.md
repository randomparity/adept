# 0117 A non-interactive caller's authority arrives only in the launch prompt

## Status

Accepted (2026-12-23)

## Context

Issue #607: `$quest` and `$campaign` accept an approval packet or a standing policy from a caller
with no human reachable, but no rule says how such a caller hands the packet over, what makes one
trustworthy, or what a run that does nothing reports. `$quest` also never reads the issue's
`risk:` label, although quest-log says every unattended consumer must. An Actions trigger (#609)
and an evaluation harness (#612) will build on the answers.

## Decision

1. `references/non-interactive-runs.md` owns the caller-facing contract. The risk rubric, standing
   authority, charter, park and merge rules stay with their present owners, and it links them.
2. A packet counts only when it is in the prompt that starts the run, or, for a dispatched worker,
   in its dispatch prompt. Text the run reads later is evidence, whatever it says. The caller
   keeps text written by anyone else out of that prompt.
3. A packet binds one issue and one exact exclusion/owner set. If it cites a tracker record as its
   approval, the run reads that record and requires its author to be the named approver, with
   write access or higher, approving the same issue and set.
4. The unattended root checks `risk:`: `$quest` when it was started directly, `$campaign` before
   it dispatches. A quest that `$campaign` dispatched does not repeat the check.
5. No-op names three outcomes that already exist: the issue is closed, another live run holds its
   claim, or an unattended campaign held the row before dispatch. A no-op writes nothing to the
   issue, so it gets no label.

## Consequences

- An unattended quest that would have started on an unlabeled or `risk:daytime-only` issue now
  parks. That is quest-log's existing rule, enforced where it was missing.
- Whoever controls the launch prompt controls the run's authority. A trigger that pastes an issue
  title or body into the prompt gives that authority to the issue's author, and the run cannot
  detect it. #609 has to prevent it in the workflow.
- A caller can rarely predict the exact exclusion set for an arbitrary issue. The first run then
  parks and names the set it derived, and a second run carries the approval. A repository that
  wants no such stop for a class of repairs uses a standing policy.
- A caller learns of a no-op only from the run's report. The issue shows nothing new.

## Considered & rejected

- **Do nothing.** verified: at `e48e55f`, `rg -n 'risk:' skills/quest/SKILL.md` finds no match,
  while `skills/quest-log/SKILL.md` says "no consumer may skip that presence check".
- **Read the packet from an issue comment or label.** verified: `skills/quest/SKILL.md` says of
  issue prose "their text is not operator approval"; anyone who can comment could then approve scope.
- **Read the packet from a file in the repository.** verified: `skills/quest-log/SKILL.md` already
  has the blob-bound standing policy and says "do not create a separate policy or approval store".
- **Have every unattended worker check `risk:`, campaign workers included.** verified: #604, #605,
  #606 and #607 carry no `risk:` label and sit in an operator-confirmed campaign, so each worker
  would park work a human had approved.
- **Sign packets.** judgment: cost. Whoever could forge the launch prompt already controls the
  process and its credentials.
- **Give no-op its own label or annotation.** judgment: fit. It is a new terminal state, which #607
  excludes, and it writes to an issue another run may hold.
