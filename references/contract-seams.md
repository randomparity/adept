# Contract seams and reference implementations

A **contract seam** is a boundary where one shared contract has several implementations: a
provider port, a storage interface, a client protocol, a job-handler registry. A **reference
implementation** is the implementation the repository keeps to prove the contract on its own,
usually a fake, mock, or simulator that runs in ordinary CI. A repository declares both in its
`AGENTS.md` or `CLAUDE.md`; `$attunement` records them as `CONTRACT_SEAMS` and
`REFERENCE_IMPLEMENTATIONS`. When a repository declares none, this reference does not bind.
Never infer a seam from directory names.

## The rule

Behavior every implementation of a seam needs belongs in the contract, the shared code that
calls it, and the reference implementation, in that order, in one change. It does not belong
in one implementation.

The reference implementation moves with the contract. A change that adds, removes, or alters a
port, capability, error category, state transition, retry rule, or recovery obligation at a
declared seam also changes the reference implementation and the contract suite that holds every
implementation to the same assertions. A difference that is correct and deliberate is recorded
as a waiver with its reason where the repository's parity guard reads it. Silence is not a
waiver.

## Contract gap

A **contract gap** is found when the work needs behavior the contract does not express:

- a retry, recovery, cleanup, idempotency, or ownership rule that the shared caller (worker,
  reconciler, handler) does not provide, so one implementation would have to provide it alone;
- a capability one implementation advertises and the reference implementation lacks;
- an error that only one implementation can raise or classify;
- a state the shared state machine cannot represent, so an implementation would track it
  privately;
- a reference implementation that cannot reproduce the failure under investigation.

The test is one question: **would a second implementation of this seam need the same code?**
If yes, the work found a contract gap, whatever the surface of the current task.

A **local patch** is a change that closes a contract gap inside one implementation: a provider
retry loop, a tolerance, a fallback, a private state file, a swallowed error. A local patch
passes its own tests and leaves every other implementation, including the reference one, wrong
in the same way.

## What to do when you find one

1. Stop before writing the local patch.
2. State the gap in one sentence: the seam, the missing behavior, and the implementations that
   need it.
3. If the frozen scope `surface` already contains the contract, the shared caller, and the
   reference implementation, fix it there, reference implementation first, and prove the fix with
   a test that runs against the reference implementation before any real one.
4. Otherwise return to the caller's scope checkpoint (`$quest` SCOPE CHECKPOINT). The two choices
   offered are: widen the surface to the seam, or file the gap as a tracked issue and record it as
   an exclusion with that owner. A local patch is not a third choice unless the operator approves
   it explicitly, and the approval is recorded in `provenance` with a reference to the gap issue.
5. A dispatched worker reports `CANNOT_COMPLETE` with the class `contract-gap` and the sentence
   from step 2. It does not write the patch.

## Signs of drift a reviewer looks for

- A diff touches one implementation's retry, recovery, cleanup, or state logic and none of the
  contract, the shared caller, the reference implementation, or the contract suite.
- A capability, port, or fault the reference implementation declares but does not exercise.
- A test that covers new seam behavior against a real implementation only.
- A second fix in the same seam within one campaign or within recent history: the first fix
  treated a symptom of a gap.
