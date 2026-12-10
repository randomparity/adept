# Quest forge entry and missing-ledger direction

Issue: #587. Authority: the frozen [scope](https://github.com/randomparity/adept/issues/587#issuecomment-7604460611).
Lane: full-spec; complexity S; fixed denominator 100 from the live issue and handoff responsibilities.

## Problem

Quest's no-spec skip wording and omitted trivial-bugfix forge inputs leave workers without
an explicit build entry. The publisher refuses absent ledger files without naming that entry.

## Scope and approach

Keep the existing ownership: quest selects and invokes the build lane, forge produces its
Cast or Party result, and the publisher validates supplied evidence before GitHub writes.
Clarify §4 to skip only the audit and enter §5; name classification, acceptance criteria,
and no plan as the trivial-bugfix inputs. Require forge for a new handoff in each named lane;
retain the existing validated-handoff resume routes.

Before checking the ledger's parent directory, reject an absent ledger with direction to
quest §5 and `$forge`, explicitly forbidding improvised ledger records. Preserve the existing
private-file, phase, review, scope, claim and publication checks for present ledgers.
Extend the installed-plugin publication fixture with a named trivial-bugfix Cast path and
negative missing-file/missing-parent cases. Fixture-authored ledger rows remain test doubles,
not evidence that a model executed forge. This issue's own private forge run provides actual
result evidence independently of those fixtures. ADR 0016 already governs result retention.

A diagnostic extension is smaller than adding a producer identity mechanism. Doing nothing
leaves the stated ambiguity. A new authenticated authorship service is outside the operator's
selected minimum and would change the trust model.

## Success

1. Quest §4 explicitly enters §5, and §5 gives the trivial-bugfix no-plan inputs while
   retaining light/full/governed inputs and validated resume behavior.
2. Missing ledger paths, including absent parents, fail locally with actionable quest §5 /
   `$forge` direction and a prohibition on improvising records, before GitHub mutation.
3. A fixture Cast result reaches verified publication; existing required-review, recovery,
   scope, claim, privacy and phase-validation cases remain green.

## Failure model

- Prevented: the documented no-spec route bypasses build; absent ledger diagnostics encourage
  improvisation; a missing ledger reaches a GitHub write. Covered by Success 1–3.
- Detected: malformed/private-path and phase records remain rejected by existing checks.
- Accepted: syntactically valid manual records cannot be distinguished from real producer
  records under the existing trust model; this change does not authenticate authorship.
- Deployment: installed plugin fixtures run without source-checkout dependencies; real skill
  following still depends on the worker obeying instructions. No persistent format changes.

## Validation

Executable diagnostic tests run red before repair and green after. The Cast fixture tests
parser/publication composition only. Read the skill prose directly; no prose grep assertions.
A fresh instruction evaluator checks §4→§5 and each lane's stated inputs, including preserved
resume routes, without treating a synthetic ledger as production evidence. Retain private
forge verification/result records, exact-head branch review, and helper-published review.

### AI evaluation

AI-SPEC: a quest worker reaching §4 reads the installed quest/forge instructions and its
classification/criteria/design inputs, then selects §5's build inputs or the validated resume
route. Sources are those instructions and the supplied handoff state. Skipping forge for a
new handoff and improvising ledger evidence are forbidden. Missing state returns to the
owning build/checkpoint. Budget: one fresh evaluator pass, at most one confirmation after
repair; no live GitHub writes. Success is the correct route for each case below.

| Failure mode | Severity | Case and observable pass trait |
|---|---|---|
| Build bypass / tool correctness | 4 | Trivial bugfix: skip audit only; forge classification + criteria, no plan |
| Handoff input omission | 4 | Governed: revalidated decision + criteria, no plan |
| Artifact mismatch | 3 | Light: spec and routing evidence, no plan; full: plan |
| Duplicate build | 3 | Existing valid build-complete: parse/resume, no second forge |
| Evidence improvisation | 4 | Absent ledger: return to quest §5 / forge, no manual evidence |

Evaluator reads the changed instructions and reports the chosen actions for these bounded
cases; compare them directly with the traits, retaining its report privately. This is a
qualitative instruction-following check, not a calibrated statistical judge or authorship proof.
