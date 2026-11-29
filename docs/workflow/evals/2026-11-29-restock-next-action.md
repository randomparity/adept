# Restock next-action summary evaluation (#515)

Manual reading evaluation against the light spec and `skills/restock/SKILL.md`.
Cases are synthetic reports modeled on the three issue scenarios, not executions of
restock or claims about actual PRs. PR and follow-up numbers below are illustrative.
No issue was filed, repair performed, check rerun, or merge attempted by these samples.

Rubric: from each summary alone, identify affected PRs, unresolved causes, the next
evidenced action or decision, any required ordering, and startup resume/baseline conditions.
Check that unevaluated PRs receive no verdict and recommendations confer no authority.

## Case 1: separate follow-ups and uncertain repair

Input: PR #101 is WARN because CI omits an ecosystem's tests; #102 is FAIL because its
manifest/lockfile differ; #103 is WARN after a test fails then passes without a known cause.
Three existing follow-ups separately own coverage, lockfile synchronization, and determinism.

Sample summary:

| PR | Verdict | Action | Notes |
|----|---------|--------|-------|
| #101 | WARN | Not merged | Coverage action A |
| #102 | FAIL | Not merged | Lockfile action B |
| #103 | WARN | Not merged | Determinism action C |

Next actions:
- A, #101: follow-up #201 owns missing ecosystem coverage. Next, add that coverage before
  claiming the update's tests are covered; use the existing authorization for repair/checks.
- B, #102: follow-up #202 owns manifest/lockfile drift. Next, synchronize the lockfile with
  the proposed manifest, then evaluate again under the normal authorization and baseline rules.
- C, #103: follow-up #203 owns the fail/pass discrepancy. The cause is unproven; next obtain
  deterministic reproduction evidence before choosing a repair. No passing verdict is supported.

Observed: PASS by manual reading. All three causes retain separate owners/actions; C names
missing evidence instead of inventing a fix. Existing issue links supplement explicit steps.
Deleting the action bullets would fail the summary-alone criterion despite retaining links.

## Case 2: two PRs sharing one ordered repair

Input: #104 and #105 both encounter the same demonstrated license-policy denial, and both
would also encounter the same stale lockfile once that policy prerequisite is resolved.

Sample summary:

| PR | Verdict | Action | Notes |
|----|---------|--------|-------|
| #104 | FAIL | Not merged | Shared repair D |
| #105 | FAIL | Not merged | Shared repair D |

Next action D, #104 and #105: the shared causes are the license-policy denial and stale
lockfile. First the operator must decide whether the dependency's license is acceptable.
Only if approved, repair the policy under existing authority, synchronize the lockfile,
then run normal evaluation against a verified healthy baseline. If rejected, these updates
remain unmerged; do not weaken the policy automatically. This sequence authorizes no writes.

Observed: PASS by manual reading. Both PRs point to one ordered sequence that exposes the
operator decision and its rejection branch. Independent lockfile follow-ups from Case 1 are
not absorbed merely because their symptoms have similar names.

## Case 3: startup stop before evaluation

Input A: discovery found #106, #107, #108. For #106, the run-start annotation succeeded,
the label edit returned an authorization denial, and readback confirmed the old labels
unchanged. The terminal interrupted-start annotation was posted and verified; #107 and #108
were untouched. No evaluation ran. A prior baseline exists with unverified applicability.

Sample summary A:

Startup stopped: #106 label edit was denied; its run-start and terminal interrupted-start
annotations are verified, and its old labels remain unchanged. #107 and #108 were untouched.
Unevaluated: #106, #107, #108; no verdicts were produced. Next, the operator must restore the
required label-write capability before resuming through normal startup reconciliation.
Before reusing baseline evidence, verify the current default-branch commit, dependency and
lockfile inputs, guardrail commands and environment match its recorded passing, deterministic
results. Missing or changed evidence requires a fresh baseline under normal authorization and
stop rules. Do not reuse a prior clone. These next steps authorize no repair or check rerun.

Input B: authentication failed before PR discovery. No IDs or applicable baseline are known.

Sample summary B:

Startup stopped: authentication could not complete. The unevaluated PR population is unknown
because discovery was unavailable. Next, restore authentication before restarting preflight;
no evaluation occurred. No usable baseline evidence is available. A fresh healthy baseline is
needed through the normal baseline phase and its authorization/stop rules before evaluation;
verify its current default-branch commit, dependency/lockfile inputs, commands, environment,
and deterministic passing results. No extra discovery call or repair is authorized by this report.

Observed: PASS by manual reading. A identifies all three unevaluated PRs, the capability and
state prerequisite, and baseline checks; B states uncertainty without inventing IDs or verdicts.
The report conveys the next step without opening separate resume instructions.

## Result and limits

All three scenarios, including both startup variants, satisfy the rubric on the first manual
reading. The independent design review requested the separate discovery variants before this
run. These authored samples verify guidance coverage; they do not measure model compliance in
live restock sessions or establish that any named repair has been executed successfully.
