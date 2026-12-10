# Campaign question preparation dry run

Manual trace of the campaign instructions against a recorded synthetic manifest.
The repository, issues, question labels, Git identities and verification results
below are fixtures. No live issue, command, review, or GitHub write ran for this
replay.

## Recorded state

```text
Campaign identity: 0123456789ab-22222222-2222-4222-8222-222222222222
Repository: example/project
BASE_BRANCH: main at A
Queue: #210 blocked on a diagnosed repair, #212 independently ready
Scope approvals: #212 approved; the proposed repair has no approved scope
Standing filing/enqueue grant: declined with separate operator provenance
Outstanding question Q1 in the run history:
  File and enqueue the diagnosed repair (recommended), or defer it
Private preparation note:
  Q1; exact recommendation; example/project at A; no quest claim
  New local ref refs/heads/prepare-repair at A; isolated worktree W;
  original filesystem identity W1; Git store G with verified owner-only access;
  isolated writer W0 bound at dispatch
  W0 records finished commit C and clean W before release; tests and verify exit 0
  End observed for W0, nested writers and command handles
```

In this trace, A and C stand for distinct full Git commit IDs, and W/W1 for
the recorded physical directory and identity. The operator question lives in
existing run history. The note records which artifacts belong to that question.
Neither records a repair Queue row or authorizes a tracker change.

## Replay

### Q582-P Pending preparation

Q1 stays pending while W0 creates the local branch, adds code and tests, runs the
admitted local verification and records C. The branch, tests and verification
result exist with the affected GitHub writes, quest claim, scope approval and
merge still held.

In the privacy variant, W is owner-only and the normal linked checkout would
write into a shared-readable common Git directory. The orchestrator writes no
preparation ref or object there. With a verified independent owner-only store,
the local run proceeds there under the same hold. With neither store private,
the pending question continues on its ordinary route without preparation.

### Q582-A Accept through the normal gates

A fresh coordinator reads back the note and sees C unchanged and W0 ended. The
operator explicitly selects Q1's current recommendation twice. Rule 3 routes once.
The ordinary step 7 checks admit the simulated filing and enqueue. Scope approval
remains pending, so there is no worker dispatch. After ordinary approval, risk and
dispatch checks, a quest obtains its own claim, freezes scope, uses its own checkout
and design/build path, and takes C as inspected input. It runs its own verification
and review on the resulting head. Merge waits for its normal authority and gates.

### Q582-S Stale or ambiguous answers and candidate state

Main moves to B and the original evidence stops supporting Q1. Rule 2 supersedes
it once with Q2. An explicit Q1 answer routes nothing and supplies no disposal
authority. A bare choice shared by Q1 and Q2 requires binding clarification with zero
writes. In a separate trace, Q1 is still valid and its current answer can route,
while the stale candidate stays out of the quest because its recorded base or
finished state differs from the live candidate.

### Q582-D Decline and reconcile ownership

A valid Q1 answer defers the repair. No affected GitHub action follows. A fresh
coordinator compares the note with W and C for these cases.

- W1 and C match W0's finished record. Use is exclusive, all ends are observed,
  the tracked checkout is clean and there are no untracked or ignored extras.
  Remove the worktree without force and delete only the exact expected local ref.
  If G was created solely for preparation, verify that its remaining files, refs
  and worktrees match the recorded owned state after those changes. Recoverably
  remove G and record disposal. An unexpected ref retains G. Keep pre-existing stores.
- W0 or a prep command has no observed end. Defer and retain the preparation.
  A quiet worker and the alternate answer prove no end.
- The ref moved to D after W0 ended, a session staged an edit or added an ignored
  file, or the path identity changed. Preserve the affected artifacts. A later ref
  or clean-looking replacement cannot establish the writer's finished state.
- W0 ended without a finished-state record, or current ownership, ref or checkout
  evidence is unreadable. The start record alone cannot prove the finished output.
  Defer and report the missing evidence.
- Non-forced removal fails or expected-value deletion has an uncertain result.
  Preserve what remains. Reconcile the actual state before any retry.

### Q582-R Capacity and unrelated progress

Keep Q1 open while a previously admitted run occupies the host's full-suite slot.
No prep suite starts above the cap. The held operation can resume on new admission.
Eligible progress on #212 continues and an unchanged Q1 is asked only once.

On the base, the queue rules held Q1 without offering the local branch, tests or
verification in Q582-P. The added rule traces the local result through the
unchanged question and worker gates. The replay covers the ordinary grant-declined
route. It supplies no new standing grant, live-model score or live-harness proof.
