# 0123 The run record holds one row per run, and a writer replaces only its own

## Status

Accepted (2026-12-24)

## Context

Issue #606 wants what a run cost the operator in one machine-readable place: review rounds,
reviewer dispatches, requests for operator help, budget stops, parks, deferrals. Under the
annotation convention the latest complete block of a type wins, so a record must carry earlier
counts forward or lose them. `$quest`, `$campaign` and the `$return-to-town` hand-off all write it,
runs park and resume, and a write can be retried. #608 will parse it.
[0030](0030-retrospective-telemetry-contract.md) defines absence for the telemetry document only.

## Decision

1. One annotation type, `WORK:RUN-RECORD`, is posted on the issue. quest-log defines it.
2. It holds one line per run, as `key=value` pairs. A quest's key is its scope token; a
   campaign's is its Campaign identity. An attempt that starts under a new token gets a new row.
3. Values are absolute counts for that run, never increments. A writer copies the other rows
   unchanged and replaces its own, so writing twice changes nothing.
4. Each count is a whole number or `unknown`. An issue with no record, and a key a row lacks, are
   unknown too. A total with an unknown part is unknown.
5. Counts are taken only from comments by the reading account or by an owner, member or
   collaborator. The names of runs and campaigns are taken from anyone's `WORK:SCOPE` and
   `WORK:RUN-RECORD` blocks, and a writer adds a row of `unknown` for each name no row covers,
   or one `run=others` row when that would leave more than 20 such rows.
6. The run in which a request arises counts it, once, in one class. A campaign that relays a
   worker's question does not count it again.
7. A budget stop is a `$trial-loop` stop. Forge's overrun checkpoint
   ([0103](0103-forge-build-overrun-checkpoint.md)) is not one: interactively it asks a scope
   question, and unattended it neither asks nor stops.
8. The record is telemetry. Nothing routes on it, and a failed read or write never holds a park, a
   hand-off or a merge. A writer that cannot read the previous record posts nothing.
9. It is instruction text. No script ships, and `publish-handoff` is unchanged.

## Consequences

- An issue with several attempts shows what each one cost; the reader adds the rows up.
- Two writers posting at once can lose a row. The writing moments are ordered so that this needs a
  break in the protocol; the lost row returns with its run's next write, or as `unknown`.
- GitHub does not mark a CI bot as a collaborator, so a person who continues its work sees its row as
  `unknown`. A stranger can also turn a total unknown that way, but cannot change a count.
- A run that dies between writes leaves an `unknown` row, or none if no later run writes.
- Renaming a key or changing what it counts breaks #608 and needs a new record. Adding a key does
  not: older rows lack it, which reads as unknown. The stop that #602 plans would be a new key.
- Each park, hand-off and question to a dispatcher adds a comment to the issue, and so does each
  campaign row that ends.

## Considered & rejected

- **Do nothing.** verified: at `d4a2906`, none of the annotation types in quest-log's table counts
  requests, stops or parks, and `WORK:REVIEW` carries only the last review run's `iterations:`.
- **One set of running totals.** judgment: fit. A retried or resumed writer cannot tell from a total
  whether its own events are already in it.
- **A separate block per event.** judgment: fit. Latest-complete-wins returns one block, so every
  reader would need its own rule for combining them.
- **Extend `WORK:TRAJECTORY`.** verified: at `d4a2906`, `$counterspell` and `$resurrection` also tell
  their runs to post that type. The latest one would then lack the counts unless those skills
  carried them too, and they are outside this change.
- **A script that composes the record.** judgment: fit. The counts come from the agent's own
  events, so a script could only format them; [0069](0069-the-park-path-stays-prose.md) left park
  notes to the shared posting recipe on similar grounds.
- **Leave a missing run out.** judgment: fit. A reader would take the sum of the visible rows for
  the whole cost.
