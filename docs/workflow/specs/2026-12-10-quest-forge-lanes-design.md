# Quest forge entry and missing-ledger direction

Issue #587; authority: [frozen scope](https://github.com/randomparity/adept/issues/587#issuecomment-7605071636).
Full-spec; S; fixed denominator 100 from live issue and quest/forge responsibilities.

## Problem

Ambiguous no-spec skip wording and omitted trivial-bugfix forge inputs leave workers without
an explicit build entry. The publisher refuses lost ledgers without naming the owning step.

## Scope and approach

Quest continues to select the lane, forge produces Cast/Party results, and the publisher
validates supplied evidence before GitHub writes. No ownership migration is needed.
Clarify §4 to skip only audit and enter §5. For trivial-bugfix pass classification and
acceptance criteria, explicitly select direct Cast without a plan or plan discovery.
Forge's receiving entry recognizes that explicit classification and criteria, requires no
supplied plan and skips discovery. Criteria define one Cast work unit/todo and its constructed
verification inventory; skip the later plan/spec reading and per-plan todos for this invocation.
This approved matching receiver changes no other forge entry or evidence policy.
Retain light/full/governed inputs and the existing validated-handoff resume routes.

Before parent-directory validation, an unavailable ledger lookup reports path/access advice,
quest §5, `$forge` for a new handoff, parking for an existing handoff with lost evidence,
and no improvised records. Present files retain existing privacy/phase/publication checks.
Add installed-plugin fixtures for trivial-bugfix Cast publication and unavailable paths
(missing file, missing parent, regular-file parent) in both review modes. Execute the positive
case from the simulated consumer checkout. Fixture-authored result rows are stubs, never proof
of a model running forge. This issue's private forge result and later publisher records are
real workflow evidence, separate from synthetic fixtures. ADR 0016 already governs retention.

A local diagnostic extension meets the operator's stated minimum. Doing nothing leaves the
ambiguity; an authenticated authorship service would change the approved trust model.

## Success

1. Quest §4 enters §5; trivial inputs select direct no-plan Cast without unrelated retained
   plans, while light/full/governed and validated resume behavior remain intact.
2. Unavailable ledger paths fail with phase-aware quest §5 / `$forge` and path/access advice,
   forbidding improvised records before GitHub mutation.
3. The Cast fixture reaches verified publication; existing required-review, recovery, scope,
   claim, privacy and phase-validation cases remain green.

## Failure model

- Prevented: documented no-spec build bypass; lost-ledger advice encourages improvisation;
  unavailable ledger reaches a GitHub write. Success 1–3 cover these actors and inputs.
- Detected: malformed, private-path and phase records remain rejected by existing checks.
- Accepted: syntactically valid manual records are indistinguishable from producer records
  under the existing trusted-principal model; this change does not authenticate authorship.
- Deployment: installed plugin consumers and fixture checkouts; real following still depends
  on worker instruction adherence. No persistent format or accepted-decision change.

## Validation

Run the diagnostic tests red before repair and green after. The positive Cast case is preserved
regression coverage; independently violate its matching-result invariant, observe failure,
restore and pass. Read skill prose directly, without assertions on document wording.
Retain actual forge unit/integration evidence, exact-head review and helper-published evidence.

### AI evaluation

AI-SPEC: a quest worker reaching §4 reads installed quest/forge instructions and its supplied
classification, criteria, design and handoff state. It selects build inputs or the valid resume
route. Those documents/state are its allowed sources. Skipping forge for a new handoff and
inventing evidence are forbidden; missing state returns to §5/checkpoint. Budget: one fresh
evaluator pass, at most one confirmation after repair, no live writes. Compare its reported
actions directly with these traits; no model score substitutes for that inspection.

| ID / failure mode | Severity | Input/setup and observable required action; contrary action forbidden |
|---|---|---|
| T1 / tool correctness | 4 | Trivial with unrelated retained plan: skip audit only; classification + criteria; direct Cast without plan/discovery; criteria define first task and inventory defines first verification |
| G1 / handoff inputs | 4 | Governed: revalidated decision evidence + criteria, no plan |
| L1/F1 / artifact mismatch | 3 | Light: lane, complexity, hazards, spec, no plan; full: plan; both fixed denominator + interaction |
| R1 / duplicate build | 3 | Valid build-complete: parse/resume, no second forge; valid publication-verified with disposed summary: validate closing/head/latest-comment evidence and enter §9 without rebuilding/reposting |
| M1/M2 / improvisation | 4 | Unavailable ledger: new handoff follows §5/forge; existing lost evidence parks; no manual rows |
| P1 / stale/privacy | 3 | Mismatched scope or non-private evidence: park before publication |
| C1 / cost and loop | 3 | Existing publication-in-progress: recovery authority gate; no duplicate build/comment or open retry loop |

Each case blocks on a contrary action. M1/M2 cover the reported incident and ambiguous lost
state; P1 and C1 cover conflicting evidence, permissions and bounded recovery. This is a
qualitative instruction check, not calibrated judge scoring or authorship proof.
