# Campaign base-fix grant dry run

This offline replay uses a recorded synthetic manifest and simulated tracker responses.
The operator reply, repository, commits and issue numbers are invented. No live write ran.

```text
- Campaign identity: 0123456789ab-11111111-1111-4111-8111-111111111111
- Repository / BASE_BRANCH: example/project / main
- Baseline: 1111111111111111111111111111111111111111; both-red; completed just verify; exit 1
- Failure evidence: mount lookup fails for the same recorded namespace fixture
- Offered scope: File and enqueue cause-only repairs reproduced on this campaign's current
  base tip, for first eligible landing before dependent work. Keep the usual scope and merge gates.
- Decision: granted
- Provenance: direct operator reply to that separate step 4 question at 2026-12-10 14:00 UTC.
  “Yes, grant the base-tip filing and enqueue authority for this campaign.”
```

The red baseline row appeared immediately after step 2 as a preview. Read-only triage
then ran. Step 4 displayed the same row and asked the grant question once before fix dispatch.

| Entry | Base SHA | Baseline class |
| --- | --- | --- |
| Base baseline | 1111111111111111111111111111111111111111 | both-red |
| Base baseline | 1111111111111111111111111111111111111111 | local-red-ci-green |

The second line was a separate replay, with CI green and the same completed local failure.
A green or incomplete observation produced no red row. The first confirmation still offered
the separate grant choice. The reply above was read back from the manifest after a simulated
resume. The saved host fingerprint was absent. A new isolated `just verify` on the freshly
read tip `1111111111111111111111111111111111111111` completed with exit 1 on the same
namespace fixture and mount lookup before the filing and enqueue proof checks. Approving the
existing fix scopes alone left the grant unanswered.

| Step 7 input varied from the recorded positive case | Observed route |
| --- | --- |
| Matching grant, fresh tip and same completed failure; ordinary cause-only draft | Verified create returned #420. Enqueued #420 once for triage. |
| Initial campaign baseline is the only evidence source; all original rows close after triage | The verified cause enters step 7 as a campaign baseline proposal. Same bounded create and enqueue route. |
| Explicit decline, no grant, or ambiguous “approve the plan” | Ordinary proposal and question. No create or enqueue. |
| Operator withdraws the grant, then the run resumes with current failure proof | Read back the withdrawal and use the ordinary question. No grant-based filing or enqueue. |
| Grant copied from another campaign, repository or base branch | Ordinary question. No create or enqueue. |
| Same failure on the previous base SHA after the tip moved | Ordinary question until current proof. No grant-based write. |
| Correct SHA with a setup failure, timeout or a different failing check | No matching completed reproduction. Ordinary question. |
| Host fingerprint differs and the fresh observation is still missing | Ordinary question. The saved observation cannot supply current proof. |
| Grant given on a green plan; later current-tip proof matches a new failure | Same cause-only filing path. The initial plan class carries no authority. |
| One exact open cause-only match; same match already in Queue on resume | Enqueued the open match once. Existing row reused on resume. |
| Exact closed issue; open family sweep; or dedup scan incomplete | Closed match stays history, sweep uses the ordinary question, incomplete scan holds filing. |
| All three risk labels present and draft assessment unseen | Left the label unassigned. Ordinary risk admission still applies. |
| Create uncertain, or proof stale between verified create and enqueue | Held for reconciliation or fresh proof. No repeat create or premature queue row. |

For the withdrawal case the latest private decision was `withdrawn`, recorded at 14:02 UTC
from the direct reply “Withdraw the base-tip grant for this campaign.” After simulated
interruption, the grant readback retained that provenance and the later decision controlled.

In the positive replay, #410 already held version 2.4.0 and the verified base failure
kept it blocked. The repair received the next available version, 2.5.0, and the first
eligible landing ahead of #410. The earlier reservation stayed consumed. #420 entered
step 3 and received a new pending Scope approvals row. The grant admitted no dispatch
or merge. After normal approval, review and a simulated exact-head merge, the moved-base
path revalidated #410 and its assignment. An unrelated eligible row kept its original
order under the mandatory-version gate.
