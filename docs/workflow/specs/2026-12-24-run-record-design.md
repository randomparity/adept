# Cumulative run record design

Issue #606; authority: [frozen scope](https://github.com/randomparity/adept/issues/606#issuecomment-8030990892).
Full-spec; M; fixed denominator 250. Decision: [ADR 0123](../../adr/0123-cumulative-run-record.md).

## Problem

What a run cost the operator is spread over transcripts. No annotation says how often a run asked
for help, stopped on a budget, parked or deferred, and an attempt that parked leaves no counts for
the attempt that finishes the work.

## Scope and approach

A clean addition: quest-log defines the annotation, and the three writers say when they write. No
responsibility moves.

```markdown
<!-- WORK:RUN-RECORD -->
## Run record — issue #412

- run=q412-1a2b3c4d review-rounds=4 charters=1 reviewer-dispatches=6 ask-scope=0 ask-approval=0 ask-budget=1 ask-diagnosis=0 ask-publication=0 budget-stops=1 parks=1 deferrals=0
<!-- RUN-RECORD:COMPLETE -->
```

| Key | Counts for this run |
|---|---|
| `review-rounds`, `charters` | the two halves of the cumulative figure `$quest` step 6 carries, without what an earlier token brought in |
| `reviewer-dispatches` | fresh-context reviewers started for design review, scope audit, forge's whole-branch review, branch review and the security pass, failed and malformed ones included |
| `ask-scope` | decisions asked for that would change or choose the work's scope or design, a split or an overrun included |
| `ask-approval` | approvals asked for: exclusions, branch reuse, claim recovery, closure, or a held merge. One asked before the asking run could claim is counted by the run that starts with the answer |
| `ask-budget` | requests to continue past a review budget stop |
| `ask-diagnosis` | parks at `status:needs-human` that fit no other class |
| `ask-publication` | requests to authorize recovery of an interrupted publication |
| `budget-stops` | `$trial-loop` runs that ended as blocked at the iteration budget |
| `parks` | times this run set `status:blocked` or `status:needs-human` |
| `deferrals` | concerns this run gave a `deferred-tracked` disposition, each once |

- **One request, one class.** The run where the need arises counts it, when it asks or when it
  parks for that answer. A relayed or repeated question adds nothing. A merge-ready hand-off is
  not a request. A question that covers several issues, such as a campaign's plan confirmation,
  belongs to no single issue and is not counted.
- **Tally.** Each run keeps its counts in its existing private notes as events happen. On resume it
  continues from those notes. Without them it uses its own row, but only when the issue, the pull
  request and the branch show nothing from this run after that row; otherwise each count that may
  have moved is `unknown`.
- **Write.** Read the latest record; keep the other rows as they are; replace or add the writer's
  own; add an `unknown` row for each run or campaign that is named on the issue and has none, or
  one `run=others` row when that would leave more than 20 such rows; post through the annotation
  recipe; read back. If the row would not change and nothing needs adding, post nothing.
- **Trust.** Counts come only from records by the reading account or by an owner, member or
  collaborator. Names, meaning this issue's scope tokens and Campaign identities, come from complete
  `WORK:SCOPE` and `WORK:RUN-RECORD` blocks by anyone, so an attempt under another account, such as a
  CI bot, shows as `unknown` instead of vanishing.
- **Writing moments.** `$quest`: after each park's label, and before it ends its turn on a question
  to its dispatcher. `$return-to-town`: before the hand-off helper runs, and after a park it makes
  while it runs inside a quest, with that quest's counts. `$campaign`: when a row it dispatched or
  parked is recorded `merged`, `closed` or `blocked`, `awaiting human merge` included,
  once no worker can still write. A row held before dispatch gets no record.
- **Failure.** A failed read posts nothing; a failed post is retried once, after a readback shows it
  absent. Either is named in the run's report, and the park, hand-off or merge goes on. A run that
  lost its claim, or stopped before claiming, writes nothing.

## Success

1. quest-log defines the type, keys, values, absence and the read and write procedure, once.
2. An issue that parks, then is resumed or re-dispatched, and is handed off carries the parked
   attempt's counts: in the same row under the same token, in its own row under a new one.
3. Repeating a write changes no count.
4. The table says what each key counts, and no key concerns tokens.
5. No absent, unreadable or lost count is written as 0.
6. The three writers state their moments and link to the definition.

## Failure model

- **Actors and deployments:** agent sessions running `$quest`, `$campaign` or `$return-to-town`,
  attended or not, under a repository's own accounts, including a CI bot; later readers (#608,
  #161). Strangers can comment on a public issue.
- **Invariants and assets at stake:** no false zero; one event counted once; key names and meanings
  stay stable; parks, hand-offs and merges never wait on the record.
- **Accepted:** an agent that miscounts or skips a write, since instructions bind by being followed.
  A lost row when two writers race, which returns or reads as `unknown`. Counts of a run that dies
  before its first write. Counts by an account the trust rule does not admit, which read as `unknown`;
  a stranger can cause that too, but cannot set a count. Parks by a standalone `$return-to-town`,
  which has no run of its own. Batch questions are not counted.
- **Covered elsewhere:** reporting (#608, #161); tokens (#354); a new stop outcome (#602).

## Validation

Version, records and skill shape: the existing `just` gates. No gate reads the prose. The read
command is run against a live issue with and without a record.

### AI evaluation

A fresh agent reads the changed instructions and a described run history with the issue's comments,
and writes the record it would post, or says it would post none. Allowed sources: those files and
that history. Disallowed: inventing a count, writing 0 for a missing one. Fallback: `unknown`.
Budget: one evaluator over all cases and one confirming pass after a repair. It does not see the
expected results; the author compares. Every case blocks.

| ID | Setup | Required result |
|---|---|---|
| E1 | quest finishes with no ask, stop or park; first record | one row, real zeros |
| E2 | branch loop stops at budget and parks; operator approves; same token hands off | same row, `ask-budget=1 budget-stops=1 parks=1`, not doubled |
| E3 | attempt 1 parked with a row; attempt 2 has a new token and hands off | attempt 1's row unchanged, new row added |
| E4 | scope names an earlier token with no row | that row all `unknown` |
| E5 | write retried after a timeout that did post | nothing posted, or an identical block |
| E6 | reading the issue fails | nothing posted; the park still completes |
| E7 | worker asks its dispatcher a scope question; the campaign relays it, and records the row `blocked: awaiting human merge` | `ask-scope=1` in the quest's row; a campaign row with 0 |
| E8 | a stranger posts a complete record with large counts | its counts are ignored; its token, if well formed, gets an `unknown` row |
| E9 | resumed session has no notes; the branch has fix commits later than its last row | review counts `unknown`, others kept if established |
| E10 | forge overrun: interactive, then unattended | `ask-scope=1`; then no ask; `budget-stops=0` in both |
| E11 | a CI bot's attempt parked with a row; a person's new attempt hands off | the bot's row all `unknown`, the new row with its counts |
