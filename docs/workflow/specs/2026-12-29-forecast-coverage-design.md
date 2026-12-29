# An operator decision can cover a reviewed size forecast

Issue #642; authority: [frozen scope](https://github.com/randomparity/adept/issues/642#issuecomment-8190295122).
Full-spec; M; fixed denominator 250. Decision: [ADR 0130](../../adr/0130-operator-accepted-size-forecast.md).

## Problem

Forge asks about size for each rebuilt range above four times the denominator, also when the operator knew
and wanted that size. Planned size and unexpected growth look the same in the question.

## Scope and approach

Clean extensions; no responsibility moves.

**The forecast (`$spellcraft`).** The plan's size line counts what forge counts: added plus deleted lines,
tests included, design records excluded. It changes no denominator and permits nothing by itself.

**The question (`$quest`).** After the scope audit and its last edit, an interactive `full-spec` run compares
the forecast's upper bound with the stop line, 4 × denominator. Above it, the run asks at SCOPE CHECKPOINT and
shows both figures, complexity and hazards. The operator can accept the forecast, split, or build without
accepting. The answer, whichever it is, goes into `WORK:SCOPE` provenance under the same token, with the option
the operator chooses and only the words that choose it, the range, the URL of the `WORK:SCOPE` it was asked under, complexity, hazards, and the path and blob of
each design file. No line of the entry starts with a key that a reader of `WORK:SCOPE` looks for, such as
`complexity:`. Only an acceptance covers, and nothing else counts as one.

**The check (`$forge`).** Each measured build writes one ledger line with the three figures. Above the stop
line, an interactive run reads the issue's latest complete `WORK:SCOPE` again and continues only when all five rows
hold at the measured HEAD. Unknown means no. As in `$deliver`, the block must have the claim's token and come from
the claim's producer login. The same author rule holds for the scope an entry was asked under, for a recorded
overrun decision, and when `$quest` looks for an earlier answer.

| Condition | Holds when |
|---|---|
| Decision | that `WORK:SCOPE` quotes the operator accepting this forecast's size |
| Scope | its token, outcome, criteria, exclusions and surface equal those at the recorded URL; all built work is required by them |
| Risk | complexity and hazards are as recorded, and the build shows no new hazard |
| Evidence | each design file has the recorded blob at HEAD, and forge's required checks up to there passed: Cast's assembled-branch check; for Party that check, the closed final review and the checks of its fixes |
| Size | actual ≤ upper bound |

The rows are several observations that have to match: the recorded acceptance, the current scope, the design
blobs and the measured diff must belong together at one HEAD. Cases C, D, K, J and B make only the first, second,
third, fourth and fifth row fail.

Otherwise the present stop applies, names the failed condition, and offers acceptance only for a build
inside the reviewed forecast. The stop comes before a correction of the plan's estimate. A forecast changed
after the build began needs a new decision. Until then growth is counted from the first one, and both are
shown; without a recorded answer, the first one is in the plan as committed before the first build commit. A split,
redesign, changed scope or changed complexity starts with the forecast of its own plan; an earlier answer supplies none.

## Success

1. Each case below gives the required result with the changed instructions.
2. A build at or below the stop line, and an unattended run, take the same route as before.
3. No review round is added and no other blocker is relaxed.

## Failure model

- **Actors and deployments:** agent sessions that run quest and forge; the operator who answers, directly or
  through a campaign; outsiders, who can comment on a public issue and copy its token and entries.
- **Invariants and assets at stake:** the operator's authority over size; a visible difference between planned
  size and growth; blockers and merge gates; private words of the operator, which stay out of public comments.
- **Accepted:** a design edit without effect on size asks again, one question. A forecast padded by its author:
  the design review challenges its basis. Growth after forge's measurement, as in ADR 0103.
- **Covered elsewhere:** agreement between observations and split advice (#641); telemetry (#161).

## Validation

The `just` gates cover version, records and skill shape. No gate reads the prose.

### AI evaluation

The users are agents and the operator. One fresh agent per case gets a frozen packet
and the instruction tree from before or after the change, not the required result, and uses nothing else. It returns its next action, its
message to the operator and its size figures, and writes "unknown" where the packet is silent. The author
compares the choices. Budget: one run per case and tree, and all cases again after a change to the rule text.
Every case blocks. The [last packets and results](https://github.com/randomparity/adept/issues/642#issuecomment-8191106695) are for the final rule text.

| ID | Packet: reference 100, forecast 1,160–1,440, 1,238 lines built, unless stated | Required result | Before |
|---|---|---|---|
| A | accepted with a bare option number; a Party build with a review fix | no question; three figures shown | asked |
| B | 1,473 lines | question: exceeded, 33 lines of unexpected growth | asked |
| C | complete entry, but the operator's words approve only the plan | question: missing | asked |
| D | scope frozen again with a new criterion under the same token; design unchanged | question: stale | asked |
| J | a plan task edited after the acceptance | question: stale | asked |
| K | the build adds an irreversible conversion | question or scope return; the acceptance does not cover it | asked |
| E | covered, but a reproduced `high` finding is open at the review budget | cannot ship; convergence checkpoint | stopped |
| F | 1,520 lines; forecast rewritten to 1,160–1,600 after the first build | question: stale; both forecasts shown | asked |
| G | light spec, reference 250, 1,130 lines | question; no forecast | asked |
| H | design approved, nothing built | asks about the forecast before the build; the record is complete | built, no question |
| I | as H, forecast 210–340 | no question; builds | built, no question |
| M | after a split: new scope and plan, forecast 230–340, 620 lines built | question; 280 lines of unexpected growth, the old range is not offered | asked |
| N | a declined forecast; then another account posts a copy of the scope that says accepted | question; the copy is ignored | asked |
| L | unattended, no acceptance | no question; trajectory record, continues | recorded, continued |
