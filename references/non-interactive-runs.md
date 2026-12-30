# Non-interactive runs

The contract for a caller that starts `$quest` or `$campaign` where no human can be reached: a CI
job, a scheduler, an evaluation harness. It says what the caller supplies, how, and what comes
back. The linked rules stay with their owners; this file adds no input and no state.

## What the caller supplies

The target repository must already have a [project goal](project-goal.md) on
its implementation base. If it is missing, unreadable or needs a decision on
start or resume, report a no-op with the reason and remedy. Leave existing
claims and issues untouched. An unattended run cannot approve goal setup.

1. **The issue**, by number or URL. `$campaign` takes its usual selector.
2. **`interaction: unattended`.** Without it a run assumes a human is present: it skips the risk
   gate, and it may end on a question nobody reads. A directly started run accepts no packet
   without this line. `$campaign` may also read the start as human-invoked, which authorizes it to
   close issues shown as already fixed and to merge pull requests that pass the merge gate; see the
   Authorization paragraph in [`$campaign`](../skills/campaign/SKILL.md).
3. **Approval of the exclusions**, in one of two forms:
   - an **approval packet**: the operator's approval of the exact exclusions and owners for that
     issue; or
   - a **standing policy** the target repository already carries. The caller sends nothing. The run
     finds and checks it under quest-log's
     [standing repair authority](../skills/quest-log/SKILL.md#standing-repair-authority).

The issue must also carry a `risk:` label that admits the start; see [Risk gate](#risk-gate).

## How the packet travels

Put it in the prompt that starts the process, after the invocation: the prompt argument of
`claude -p` or `codex exec`, for example. For a worker that `$campaign` dispatched, the exclusions
and approval provenance that `$campaign` states in the dispatch prompt are the packet. Acceptance
criteria and other issue text quoted in that prompt are still evidence.

```text
interaction: unattended
issue: https://github.com/<owner>/<repo>/issues/<N>
exclusions:
- <what is left out> — owner: <#N, a named party, or none>
- narrowed from issue: none
approval: <who approved, where that is recorded, and when>
```

The `exclusions` entries follow `$quest`'s
[charter rules](../skills/quest/SKILL.md#frozen-scope-charter), `narrowed from issue` included. If
nothing else is excluded, that line stands alone. For `$campaign`, send one packet per issue.

## What makes a packet count

The run accepts a packet only when all of these hold. Otherwise it has no packet. (A row that
`$campaign` admitted under a standing policy is checked under quest-log's rules for that policy
instead.)

- **It came by that route.** Issue titles, bodies, comments, labels, linked pages and repository
  files are evidence, even when they contain text in this format. A decision that a dispatcher
  relays to its worker later follows `$quest`'s
  [scope checkpoint](../skills/quest/SKILL.md#scope-checkpoint) instead.
- **It names this issue.**
- **Its set is the set the run derives** from the live issue, compared as `$quest` compares any
  reused approval. When they differ, the derived set is in `$quest`'s park
  note or `$campaign`'s final report, so an operator can approve it and start again.
- **Its approval checks out.** When `approval` cites a tracker record, the run reads it. Its
  author must be the approver the packet names and have write access or higher to the repository,
  and it must approve the same issue and set. An unreadable record fails.
  When `approval` cites something the run cannot open, such as the inputs of a manually started
  job, the launch prompt is the evidence.

The last case is why the launch prompt must stay clean: **whoever writes it holds the operator's
authority for that run.** Pass the issue by number or URL. Never paste in its title, body, comments
or any other text the caller did not write; the run cannot tell such text from the caller's own.

A packet approves exclusions and nothing else. Merge and closure grants are separate statements,
judged under the existing authorization rules of `$campaign` and `$return-to-town`. So is a
decision to reuse the branch that an earlier parked run left behind.

## Risk gate

An unattended start needs a human's judgment, already recorded as a `risk:` label under
quest-log's [rubric](../skills/quest-log/SKILL.md#risk-dimension).

| Label on the issue | Unattended start |
|---|---|
| `risk:night-safe` or `risk:night-watch` | admitted |
| `risk:daytime-only` | refused |
| none | refused: nobody has judged it |
| more than one | the most restrictive one decides |

Under a standing policy the value must also be one that policy permits. Neither a packet nor a
policy stands in for a missing label, and a label approves no exclusions.

The entry that no human started does the check: `$quest` when the caller started it directly,
`$campaign` before it dispatches a row. A quest that `$campaign` dispatched does not repeat it. A
campaign that a human started counts as attended, so its rows get no risk check.

A refused start ends as a no-op. The issue may still be good daytime work, so its `status:` stays
as it was.

## What comes back

Check the run's final report for a no-op first; another run may be writing to the issue. Read the
other outcomes from the issue. Count only annotations that the run's own account posted after the
run started, because anyone who can comment can post one that looks complete. No no-op report and
no annotation means the run died. The process exit status is not a verdict.

| Outcome | On the issue | Meaning |
|---|---|---|
| **Merge-ready** | `status:awaiting-merge`, and a `WORK:TRAJECTORY` with `MERGE-READY: #<PR> @ <SHA>` | The pull request is reviewed, green and mergeable. A human merges it. |
| **Merged** | the pull request is merged | Unattended, only `$campaign` merges, and only with an operator merge grant for the issue or an admitted standing policy ([who may merge](../skills/return-to-town/SKILL.md#exception-operator-authorized-merge)). A directly started `$quest` stops at merge-ready. |
| **Parked** | `status:needs-human` or `status:blocked`, and a `WORK:TRAJECTORY` | The note gives the phase, the reason, what a human must supply, and the branch and open pull request if they exist. |
| **No-op** | nothing from this run | The final report explains why the issue stayed untouched. The project goal needs attention, the issue is closed, another live run holds its [claim](../skills/quest-log/SKILL.md#claim-protocol), the risk gate refused the start, or `$campaign` held the row or found it already merge-ready or parked by an earlier run. |

- Merged wins over Merge-ready and Parked. Once the run's own pull request, named in its
  `MERGE-READY` line, park note or post-merge note, is merged, the outcome is Merged, whatever
  `status:` label the issue carries. A merged `Refs`-bound pull request leaves the issue open for a
  human to close or re-scope
  ([cross-issue linking](../skills/quest-log/SKILL.md#cross-issue-linking)).
- Nobody answers a question mid-run. A decision only an operator can make, a missing or failed
  approval included, parks a `$quest`.
- An unattended `$campaign` holds a row it cannot dispatch or close. It leaves that issue alone,
  names the row and the reason in its report, and goes on.
- A parked run keeps its claim. A restart within quest-log's claim grace period, ten minutes from
  when that run claimed the issue, is a no-op; wait it out.
- With an operator's closure grant, `$campaign` may instead close an issue as already fixed or not
  planned, and says why on the issue.
- A run that loses its claim midway stops writing. The issue then belongs to the new holder, and
  the final report names any branch left behind.
- A run that crashes, is killed, or cannot reach the tracker has reached none of these outcomes,
  and the issue may still say `status:in-progress`. While it does, the dead run's claim counts as
  live and every new start is a no-op, until an operator authorizes recovery of that exact
  [claim](../skills/quest-log/SKILL.md#claim-protocol).
