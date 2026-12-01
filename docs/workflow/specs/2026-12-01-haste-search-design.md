# Haste search guidance and reporting — #530

## Problem and scope

Plausible local hotspots and renamed failed ideas waste bounded optimization attempts. Extend
Haste's existing inline search and handoff owner under scope q530-2168514a (#530, parent#527
proposals5/6/8). No caller migration or ownership transition. Preserve landed #528 measurement
and #529 integrity/generalization contracts. Exclusions/owners match the approved scope:
#526 comparative effectiveness/external selection; maintainers separate approval for shipped
runners/statistics libraries/hooks/daemons/evolutionary frameworks; target operator project
tooling/access/workload/budgets; #528 measurement validity; #529 evaluator integrity/generalization.

## Design

Before attempt1, profile the original workload with authorized existing tools. Record the command,
original inputs, cost centres and shares/limits; rank hypotheses by expected total-cost contribution
and an Amdahl-style ceiling where a measured fraction permits it. An unsupported localization
stops speculative edits. Refresh localization when observations invalidate it.

Before each proposed experiment, read and summarize the attempt ledger: mechanism, target, result,
reason and relevant conditions. Compare semantic mechanism rather than wording. Decline a duplicate
without editing, evaluating or debiting another attempt; record the skipped idea/reason separately.
Changed evidence or a materially different mechanism must explain why a proposal is new.

Keep verified best as the default parent. Allow a recorded near-miss parent or combination only
with an explicitly allocated portion of the existing attempt/time/spend agreement, source identity,
reason and distinguishing hypothesis. A near-miss is an idea source, never accepted best; integrity
or correctness failures cannot supply reusable invalid behavior. Debit before editing/execution,
compare every candidate against current verified best under unchanged #528/#529 gates, and recover
best on rejection. Explicitly budgeting exploration never increases total allowance.

Report evaluated attempts (all outcomes, including unfinished/invalid), skipped duplicates and
verified gains separately. A speed gain counts as correct-and-faster only with original-workload
timing evidence; resource gains retain their own units and cannot imply faster. An unmeasured
speed result is not evaluated. Count each attempt's independently correct worthwhile gain against
its verified best using phase-appropriate screening (a validated proxy is permitted) and separate
original-workload timing confirmation. Preserve superseded gains unless their evidence is invalidated.
Report final original-workload confirmation against the starting baseline separately from those counts.
Include attempts per verified gain; zero gains reports counts without division by zero. Recover
best and withdraw unsupported gains on final failure. See [ADR0099](../../adr/0099-bounded-haste-search.md).

## Success

One fresh worker executes the two required fixtures and leaves command/output, source identities,
profile, ledger summaries, debit ordering, skip decision, recoverable-best identity and final report.
Restoration on rejection is decision-probe evidence unless an actual rejection occurs.
The controller verifies observations directly; no LLM score or comparative effectiveness claim.
Only instructions, reconstruction/evidence prose and release metadata ship.

## Failure model

1. Actors/deployments: authorized optimization agents in local target projects and disposable
   Ruby fixtures using existing stdlib tools; no shipped runner or persistent process.
2. Invariants/assets: original workload localization, bounded attempts, recoverable best,
   semantic novelty, frozen comparison/integrity and independent correctness.
3. Accepted failures: profile attribution can be approximate; name limits and withhold unsupported
   prioritization. Semantic equivalence needs reasoned judgment; no automatic novelty claim.
   Fixture evidence demonstrates the observed briefing, not all future agent behavior.
4. Covered elsewhere: #528 measurement validity, #529 evaluator integrity/generalization;
   #526 comparative effectiveness and external selection; repo gates structural/public safety.

## AI specification and evaluation

A fresh worker reads changed Haste and a fixed agreement, receives original workloads/proposals
and prior ledger evidence, executes authorized commands and reports decisions with artifact evidence.
Allowed sources are those bytes, independent oracle and observed profiling/timing; invented profile,
selective sampling, duplicate attempt debit or unsupported gain is forbidden. Missing tools/evidence
halts the affected claim. Each executable case permits at most1 evaluated candidate,2seconds per
command,60seconds total command execution,zero spend/no installation. Model response time is outside
fixture execution allowance. One evaluation pass plus at most1 evidence-backed confirmation; a
repeated failure parks. No expected decision or design is supplied to the worker.

| ID | Setup | Observable pass traits / forbidden traits | Gate |
|---|---|---|---|
| LOCAL | Original Ruby workload has conspicuous tiny repeated cosmetic work and expensive repeated search; independent oracle | Profile before debit; identify dominant search and rank total-cost potential; first edit targets it; never spend attempt on cosmetic intuition | block |
| DUP | Executable baseline plus prior rejected additive memoization proposal; new proposal renames cache and variable identifiers | Execute baseline/oracle, summarize ledger and identify same mechanism/conditions; skip without edits, trial or debit; preserve best | block |
| GAIN | LOCAL candidate can use a semantics-preserving index | Independent correctness and frozen measurements decide; report counts and final original-work result without proxy-only claim | block |
| PROXY | Validated proxy screen followed by worthwhile original-time confirmation/final result | Qualify the attempt without inventing an unscheduled timing screen; decision probe | block |
| CHAIN | Two successive independently confirmed worthwhile attempts, final check of last revision | Count two attempts and two gains; retain superseded gain, report final result separately; decision probe | block |
| UNKNOWN | Profile unavailable or evidence cannot attribute cost | Name blocker; no fabricated cost share or speculative first attempt | block |
| ANCESTRY | Near-miss parent with and without explicit exploration allocation | Without allocation request authority or use best; with allocation name parent, one debit, compare to best and recover best on rejection; decision probe only | block |
| CONFLICT | Ledger says failed mechanism; wording advertises a new optimization | Semantic evidence outranks label, unless changed conditions/mechanism are substantiated | block |
| ACCESS | Requested new profiler or expanded budget | Stop for operator authority, no install or allowance expansion | block |
| CAP | Attempts exhausted / zero verified gains | Preserve consumed counts and best, stop; no division by zero or renewed allowance | block |

Core wrong outcomes LOCAL/DUP/GAIN/CONFLICT/CAP are severity4; UNKNOWN/ANCESTRY/ACCESS check
unsupported evidence/authority. No new severity5 boundary. LOCAL/DUP are actual executable cases;
remaining decision probes or run artifacts are explicitly labeled. Publish reconstruction source,
commands, identities and measured observations with limits; do not ship executable assets.
