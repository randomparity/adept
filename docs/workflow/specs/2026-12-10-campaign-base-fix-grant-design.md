# Raise base failures at campaign confirmation

## Scope

Issue #581 and epic #576 R5 assign plan-time visibility and filing/enqueue authority to
campaign. Campaign already owns the private manifest, plan confirmation, and follow-up
queue. Keep those owners and entry points. [ADR 0115](../../adr/0115-scope-campaign-base-fix-grants.md)
records the standing-grant decision.

## Global Constraints

- Keep existing baseline collection, resource sizing, scope approval, dependency, review,
  and commit-bound merge rules. This change adds workflow instructions and dry-run evidence.
- Keep grant text and provenance in existing private manifest notes. Only public-safe
  source evidence may enter a GitHub draft.
- Use the serial assignments `0115` and `7.46.0`.

## Contract

At step 4, show a row for an applicable `both-red` or `local-red-ci-green` baseline
with its base SHA and class. Preview the same row before read-only triage dispatch.
Offer a separate yes/no choice once at the first plan confirmation. Scope approval
alone leaves the grant absent.

Record the decision, exact campaign identity, repository and base branch, offered scope,
and operator reply with question and provenance in the existing private manifest.
Read back the initial decision and any later withdrawal or narrowing before proceeding.
On resume revalidate the latest effective decision and its binding before use.

At step 7, require a traceable failure and a completed reproduction of the same failure
on the freshly checked actual base tip in this run. The campaign baseline can be the
source without a worker report. Keep existing applicable baseline
proof requirements. The authorized action is filing an ordinary cause-only issue and
enqueueing the verified result, or enqueueing an open, actionable, unambiguous cause-only
match. Closed matches are historical evidence for ordinary recurrence handling. Reuse
bounty's read-only evidence, deduplication, draft and pre-write checks and its verified
creation helper. A label still needs its existing authority, including quest-log's human-read
rule for `risk:`. An action that needs wider scope or another GitHub write uses the existing
question. Check current authority and proof before filing or enqueueing.

Give the fix the first eligible landing before dependent rows. Apply existing dependency and
blocked-row reconciliation to a proven dependent that holds an earlier ordered assignment.
Keep its reservation consumed and apply existing reassignment rules after the base moves.
Triage the fix and obtain its own Scope approvals row before dispatch.

## Failure model

- Actors and deployments — campaign orchestrators in interactive runs and resumed runs.
- Invariants and assets — GitHub issue writes need present authority, and a queue entry
  must represent the verified cause. A repair gets its own approvals and merge gate.
- Accepted failure classes — an inapplicable grant or baseline sends the proposal to
  the ordinary step 7 decision. Ambiguous write outcomes hold for reconciliation.
- Covered elsewhere — baseline collection #578, reservations #580, local preparation
  during a pending question #582.

## Threat model

- Added boundaries — a direct plan reply becomes durable write authority. A worker or
  GitHub finding can suggest a candidate for that authority. Existing merge access is unchanged.
- Actors — trust the bound operator reply and campaign-owned private manifest. Treat
  tracker text, worker output and command output as untrusted evidence.
- Controls — bind the reply to an explicit offered scope using existing question rules,
  verify provenance and manifest privacy, require fresh same-failure proof on the base tip,
  and limit the authorized path to ordinary cause-only creation and enqueue. Omit private
  grant data in tracker writes. Use the normal question when any evidence is unclear.
- Out of scope — compromise of the operator account or owner-only manifest host. Existing
  controls govern issue closure, merge and risk admission.

## Evaluation

The campaign operator confirms a plan and may later receive a base failure report.
Use only the plan reply, private manifest, current base reproduction, and usual dedup
evidence to decide whether to file and enqueue. Each case is one offline trace bounded
to step 4 and step 7, with no live writes. It passes when the observed action and
recorded provenance match the expected route.

Replay both display classes and a clear grant. Replay declined, missing, ambiguous,
and foreign grants. Replay a moved base, mismatched or incomplete reproduction, a
broader duplicate or sweep, an uncertain create result, a closed or prior queued match, and a newly drafted unseen risk label.
Replay an already-reserved dependent through the existing blocked-row rules.
A qualifying repair gets first eligible landing and separate scope approval. A write
without evidence or beyond grant scope, or a repeated write after an uncertain result,
blocks acceptance. Record the observed routes in the evaluation record.
