# Campaign question lifecycle — issue #514

## Problem

Ordinary progress can duplicate an outstanding routing question; merge can expire
one choice before several replies arrive. The existing answer reconciliation
checks state but the send path lacks an equivalent-question check.

## Scope

Extend the existing campaign question preparation and answer reconciliation in
one Cast unit. Keep the same owner and entry points; no caller migration or
compatibility path is needed. No harness UI, durable registry, receipt/schema,
other skill, ADR, migration, or index change. Bump plugin version to 7.13.9.

Before sending, compare the affected issue/candidate, decision, and available
actions with outstanding questions in this run. Preserve an equivalent question.
If live state expires an action, explicitly supersede the old question and ask
once with valid choices. Bind replies to their original question before checking
current state; expired or superseded replies cause no write. Consume a current
question when routing its answer so repeated replies cannot route twice.

### Failure model

- Actors and deployments: one campaign orchestrator and operator in a live run.
- Invariants and assets: one answerable question per decision; no expired writes;
  one follow-up route; independent campaign rows continue.
- Accepted failure classes: transcript loss on resume, because no durable question
  registry is authorized; reconstruct from current state and clarify uncertain binding.
- Covered elsewhere: harness question delivery (harness owner); decision receipts
  and durable schemas (campaign maintainer); other skills (respective maintainers).

## Success

For the replay's single candidate, ordinary progress adds zero prompts, merge
adds one superseding prompt, late expired/superseded answers add zero writes,
and a current answer plus its duplicate produces exactly one routing action.
An unrelated ready row progresses while the question remains unanswered.

## Validation

Mode: task-test-not-applicable — question identity, supersession, reply binding,
and single routing are model-followed instructions with no executable consumer;
assertions on their prose would violate repository anatomy rule 4. Use bounded
manual evaluation in `docs/workflow/evals/2026-11-29-campaign-question-lifecycle.md`.
AI-SPEC: user campaign operator; trigger proposed question or reply event; inputs
live question history and tracker/PR state; output prompt/hold/route; sources
operator replies and verified state; forbid stale writes and invented authority;
fallback clarify ambiguous binding; cost at most two prompts in the regression
sequence; success measured by prompt/write counts and independent row progress.
Evaluate happy, ambiguous, forbidden-authority, stale-state, privacy, duplicate-loop,
and observed-regression cases; block on failed routing/binding/progress cases.
Plugin version uses the existing version gate; run `just commit-check`, baseline
`just verify`, then final managed pre-push `just ci` and Ubuntu/macOS CI.
