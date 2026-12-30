# When to stop another repair

For #663 I walked through the decisions below manually. The operator answers
and issue records are examples. I used the [selector observations](2026-12-30-outcome-evidence.md)
and [test growth](2026-12-30-progress-evidence.md) and ran one additional
in-memory probe. No agent workflow ran.

The outcome in each replay is to write only to the approved account.

## One decision across two checkpoints

Scope review approved a redesign of the wrapper. The build later exceeded
its size limit. A proposed split alone left the count at one. Selecting it
would be the second decision, so the size question also had to explain
whether separating the parser and wrapper would resolve their disagreement.
An approval of size alone left the split unauthorized.

I recommended keeping the goal and checking the parser's resolved target
once at the authorization boundary. This avoids building and reviewing a
second parser. It still needs proof that a conflicting request cannot write.
An explicit choice covering the split and reassessment could instead allow
the usual split procedure, including its separate filing and scope approvals.

## Which warnings survive?

- A scope decision and a relay cite the same original split approval. Count
  one. With no other warning or hold, resume after recording the correction.
- With that same duplicate, a request approved for `alpha` wrote to `beta`.
  Clear only the duplicate. The write contradicts the assumption that the
  wrapper checks the effective target.
- Two repairs add misspelling cases, first three and then eight. All 13 pass
  and none exercises the conflicting selectors. Pause before another edit or
  review. If the review budget is also exhausted, present both decisions in
  one question. Authorizing a probe leaves the review stop in force.
- The operator declines. On an unattended restart with green CI the issue
  stays parked. No retry, publication or merge follows.

## One bounded experiment

In a separate replay the operator permits one local call with the resolved
target check, no repository edits or live writes. For `-t alpha --target beta`
the prediction is refusal before any write. Stop on the first result.

The probe returned `refused` and recorded zero writes. That supports this
case. The next step still needs a decision. A restart carries the spent
probe, and a later wrong-target observation needs a fresh answer even if
the operator previously approved a change of approach.
