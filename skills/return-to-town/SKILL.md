---
name: return-to-town
description: "Hand off a green, mergeable pull request or merge it when explicitly authorized, then clean merged branches and worktrees. Use after shipping a PR or when asked to merge and clean up completed work."
---
# Hand Off or Merge, Then Clean Up

## Optional restock terminal-unit context

`$restock` may invoke this skill for one dependency pull request with an immutable context:

- `tracking mode: pr-only`;
- expected target branch name (`$EXPECTED_BASE_BRANCH`, from restock's `BASE_BRANCH`),
  actual pull-request head SHA and evaluated base SHA;
- guardrail and local-integration evidence for that observed snapshot;
- the exact unit-owned worktree and temporary ref; and
- `shared: retain` for the restock clone, run root, ownership manifest, and reports.

Validate every field before mutation. In this mode, bind the entry checks to the expected head
and target name, then compare the target's live tip with the evaluated base as described below.
A readable expected target that advanced returns `BASE_CHANGED` without merge or cleanup,
transferring control back to restock for its bounded fresh evaluation. Local integration is
advisory evidence for the observed head/base snapshot: GitHub's guarded merge atomically protects
only the head, so report the residual target-advance or retarget race after the final read and
never claim the landed base combination was locally tested.

PR-only tracking uses complete `WORK:TRAJECTORY` blocks on the pull request. Compose every block
under this contract with both markers and post it through the
[post-annotation recipe](../quest-log/SKILL.md#recipe-post-an-annotation), which refuses a block
missing either. Each transition first
posts and reads back `outcome: pending`, changes and reads back labels, then posts and reads back a
matching `outcome: applied`. Labels are current state; a pending block without its matching applied
block is interrupted intent to reconcile. Use the caller's stable run token and include version,
repository, pull request, observed head, and transition. One retry is permitted only after readback
shows the intended write is absent.

At entry, resolve the pull request and take one status snapshot before choosing the default
hand-off or operator-authorized merge path. Use the validated target repository explicitly; in
restock PR-only mode, `<owner/name>` is `$REPO`. Pass that same repository to subsequent PR
commands, including the guarded merge, rather than gh's implicit default (which may be a fork
parent):

```sh
gh pr view <N> --repo <owner/name> \
  --json state,mergedAt,mergeable,mergeStateStatus,statusCheckRollup,headRefOid,baseRefName \
  --jq '{state, mergedAt, head: .headRefOid, target: .baseRefName,
         mergeable, mergeState: .mergeStateStatus,
         checks: [.statusCheckRollup[] | {name, status, conclusion}]}'
```

In restock PR-only mode, also take this entry-binding snapshot using the validated repository
and PR number. Retain the common status snapshot above for its checks and computed fields:

```sh
gh api graphql \
  -f owner="${REPO%/*}" -f name="${REPO#*/}" -F number=<N> \
  -f query='query($owner: String!, $name: String!, $number: Int!) {
    repository(owner: $owner, name: $name) {
      pullRequest(number: $number) {
        state mergedAt headRefOid
        baseRef { name target { oid } }
      }
    }
  }' \
  --jq 'if (.errors | length) > 0 or .data.repository.pullRequest == null
        then error("unreadable PR binding")
        else .data.repository.pullRequest |
          {state, mergedAt, head: .headRefOid, target: .baseRef.name,
           base: .baseRef.target.oid}
        end'
```

A failed query, GraphQL errors, partial response, missing PR/state/head, or head differing from
`$EXPECTED_HEAD_SHA` returns `MERGE_REFUSED` without merge or cleanup. The binding snapshot's
state controls routing. For `OPEN`, require both snapshots to be `OPEN`, both heads to equal
`$EXPECTED_HEAD_SHA`, and both target names to equal the nonempty `$EXPECTED_BASE_BRANCH` before
using the common snapshot's checks or mergeability. Missing target/name/live OID or a discordant
pair returns `MERGE_REFUSED`; do not treat it as a refreshable base advance. Then compare the
binding snapshot's live `base` with `$EVALUATED_BASE_SHA`: a mismatch returns `BASE_CHANGED`
without merge or cleanup. Historical PR `baseRefOid` is not the live target and is not a fallback.

On `MERGED` recovery, ignore the common snapshot's computed fields and the former target's
availability, name and tip. Verify the repository, PR, run token, authoritative merged state and
expected head, then repair terminal tracking before scoped cleanup without requiring the obsolete
pre-merge base SHA. Target identity and tip can change after the final read; the evaluated head
remains the only value atomically protected by `--match-head-commit`.

Interpret `state` before `mergeable` or `mergeStateStatus`:

- `MERGED` is conclusive even when either computed field is `UNKNOWN`. Do not poll those
  fields and do not repeat the default hand-off. In issue-backed mode, proceed to **Post-merge
  reconciliation** below. In restock PR-only mode, verify the expected merged head, reconcile only
  the terminal PR trajectory/status for the supplied run token, then perform or defer only its
  scoped unit cleanup. Never enter issue closure or cleared-dependent reconciliation.
- `CLOSED` means closed without merge. Stop without post-merge tracking or cleanup and report
  that the pull request was closed unmerged.
- Only `OPEN` continues below. For an open pull request, retain `$deliver`'s exit condition:
  required checks are green and the pull request is mergeable. Recheck computed fields when
  needed only on this route. That is `$deliver`'s hand-back condition, not the merge gate:
  satisfying it means the pull request is worth gating, not that it may be merged.

`MERGED` is conclusive for cleanup and tracking; it is not a quality verdict. When the
operator reports the merged PR as bad, do not improvise a revert here — invoke
`$counterspell` with the PR number (ADR 0031) and let it choose the disposition and
write the tracking state.

A failed snapshot or an unexpected or missing `state` cannot authorize hand-off, merge, or
cleanup. Stop with the read failure or unexpected value.

When the `OPEN` route satisfies `$deliver`'s exit condition, you are at the hand-off point.

## Record the author handshake

For an open issue-backed PR, reconcile any [goal drift
pause](../../references/goal-drift.md) before publishing or reusing the
handshake and again before merge. Hold the affected handoff or merge while
any warning remains. A merge grant alone cannot release it.

Before choosing the default or operator-authorized path, record the hand-off (quest-log
skill). Write the narrative to a notes file — `outcome: handed off — PR #N green+mergeable,
awaiting human merge`, guardrail status, and any surprises — and let the helper post it. Write
it only once the work is finished; "the pull request is green" is not that moment.

Put that file **outside the checkout**, in a directory of its own —
`notes_dir=$(mktemp -d)`, which the helper's own scratch directory already models — and remove
it once the helper has exited 0. Two reasons, and the second is not the obvious one. An
untracked file left in the branch's worktree makes the `git worktree remove` below refuse, and
the `--force` that would clear it is forbidden there for reasons that have nothing to do with
this file. And a bare `/tmp` is world-writable on a shared host: the narrative is read again
after two network round trips, so a file another local user can replace is a file whose
published bytes are not the bytes that were checked. `mktemp -d` is 0700 and costs one word.

**Write the run record first.** When a `$quest` run invoked this skill, write that run's row in
quest-log's [run record](../quest-log/SKILL.md#the-run-record) before the helper runs, so that no
write follows the handshake. If this skill later parks the issue in that same run, write the row
again after the label. Restock's PR-only mode and any other caller skip this.

Before either handshake publication or a verified-publication resume, require the latest
complete helper-published WORK:REVIEW for this exact scope and authored head. The helper validates
its summary, PR comment identity and PR-author/write authority; missing, stale, malformed,
untrusted or unreadable evidence holds. A green PR alone cannot replace forge/delivery evidence
or review coverage. Any authored note fix after review requires a new pass before handoff.

**The helper owns the annotation, and you own only the narrative.** `publish-handoff` writes
the opening marker, the closing sentinel, and the `MERGE-READY` handshake line itself; your
notes file must contain none of the three, and it is refused if it does. It reads the head SHA
from `git ls-remote origin` — never `headRefOid`, never an abbreviation — requires GitHub's
`headRefOid` to agree with it, and refuses when they disagree, because that is the moment the
SHA a handshake would bind has already gone stale. It binds the destination to the pull
request, requiring the pull request to bind the issue under quest-log's `pr_issue_binding` (a
closing reference or a whole-line `Refs #N`). It asserts every byte-level
condition the merge gate checks, first on the body it composed and again on the copy GitHub
stored, and prints the verified comment URL.

`<plugin root>` is the installed plugin root, the directory two levels above this
skill's own directory named by the harness when it loads the skill. Substitute that
absolute directory before invoking a helper; it is never the target repository.

```sh
"<plugin root>/skills/return-to-town/scripts/publish-handoff" --preflight --claim-token <scope-token> <owner/name> <issue> <PR> <notes-file>
"<plugin root>/skills/return-to-town/scripts/publish-handoff" --claim-token <scope-token> <owner/name> <issue> <PR> <notes-file>
```

Only the established bounded refresh caller may additionally pass `--refresh-context PATH`
between `--preflight` (when present) and `--claim-token`. This consumes its existing private
`refresh-merge-v1` packet: current bound destination/worktree/head, active pushed or derive-pending
phase, continuous at-most-two exact two-parent base merges with independently proved clean trees
using `git merge-tree --write-tree` with replacement refs disabled (unavailable, conflicted,
grafted or shallow proof holds), and original authorized review-bound
handshake. The helper derives public `review-refresh: FROM BASE TO` lines from that packet.
Narrative cannot supply those lines, `scope-token`, or `review-comment-url`; the helper owns them.
Authored regeneration or ambiguous lineage requires a hold and operator reconciliation, with
fresh full-quest evidence under a newly authorized scope rather than replaying disposed inputs.
This input grants no refresh or merge authority. Ordinary exact-head publication needs no packet.

Both modes require the caller's exact claim/scope token for this issue; never acquire
or recover a claim here. Preflight retains bounded read-only discovery/full composition
and performs no claim verification or write. Normal publication verifies through the
same-root canonical tracker on github.com immediately before comment creation. Lost
claims preserve exit2/6, holder diagnostics and the local checkout path, with no comment;
transport4 does not authorize reacquisition. Existing one-time publication and explicit
recovery rules still govern subsequent attempts. The verification/write interval is
non-atomic. Use one coherent installed plugin bundle for helper and tracker assets.

Run it from the checkout whose `origin` is the repository being handed off. The path and the
working directory are two different places: `<plugin root>` locates the executable inside
the plugin cache, while the head SHA is read from `origin` at your working directory. A
repository-relative path would resolve at neither.

Exit 0 succeeds, 1 means a condition failed, 2 means the helper could not run. A nonzero exit
holds both paths and never authorizes a merge. Re-run it once — unless the exit names an exceeded network bound, which has its own rule below —
rather than diagnosing the block by hand. **If the identical condition fails a second time the failure is deterministic** — stop
re-running and inspect the issue. A complete block proceeds only after the current phase-evidence
and exact review-binding checks below pass. If there is none, nothing was posted: report the failure and stop. A nonzero exit does not
by itself mean nothing was posted; some conditions are checked after the comment is created, so an
unbounded retry appends one more public comment per pass while the merge stays held. The named
instance is a stored comment differing byte-for-byte from the composed body while every gate
condition still holds on it: a usable block is already on the issue. It is the example, not the
whole set — and the exits checked *before* the write are why the instruction above is to inspect
first rather than to proceed.

Every retry or existing-block recovery below retains the current phase-evidence gate. Proceed
from an existing issue handshake only after revalidating the latest complete trusted PR review,
its exact scope/head and review-comment-url binding to that handshake (and quest's stored URL on
verified resume). A complete older trajectory alone never overrides a failed evidence check.
Missing, malformed, stale, untrusted or unreadable current evidence holds both paths; do not
report MERGE-READY merely because an earlier comment contains its line.

Every network call it makes is bounded per
[network bounds](../../references/network-bounds.md), and a call that exceeds its bound exits 2
naming itself. **A timeout on its own is never the reason to re-run.** The instruction above covers
conditions the helper checked and found false; a timeout checked nothing, so what you do next comes
from which call the diagnostic names, not from the exit status. Calls before the write
say nothing was posted — re-run once. The write says it may or may not have landed, and the
readback names a comment it created but could not verify: for those two, inspect the issue first.
If a complete block exists, verify the current phase evidence and its exact review binding before
proceeding. If there is none, re-run once.

## Default: hand off, do not self-merge

Leave the issue open and `status:awaiting-merge` intact — do not close, do not strip. The
eventual human UI-merge auto-closes it and `$resurrection` strips the residual label
(closed-state is authoritative). A `Refs`-bound PR closes nothing: say so in the hand-off
message, and that quest-log's post-merge `Refs` rule applies after the merge.

Only then tell the user the PR is ready to merge and stop. The tracking write is the durable
hand-off record the resume story depends on — it must happen before this terminal stop.

## Exception: operator-authorized merge

If the operator explicitly authorized merging, you may merge it yourself. The
authorization holds in exactly two cases:

- a direct human instruction this session (including a goal you typed asking for
  these issues to be *merged* — distinct from a `$trial-loop` stop goal, which
  never authorizes a merge), or
- you are the **`$campaign` orchestrator itself** and it carries a human
  invocation, an issue-specific operator merge grant, or a live standing-policy
  admission for this exact row and remote head SHA. A re-run of this skill's
  merge gate that observes a different SHA returns to campaign for fresh
  policy, diff and affected-consumer evaluation before any merge.

Authorization does **not** inherit through delegation. If you are a `$quest`
run that a `$campaign` dispatched — inline or as a subagent — you are **not**
authorized: stop at hand-off (green + mergeable) and let the orchestrator merge.
When you do merge:

Before every authorized issue-backed merge, apply
[the commit-bound merge gate](../../references/merge-gate.md). The reference is the complete
normative gate; restock PR-only mode retains its separate caller-bound head contract.

For a human grant covering the refresh/merge sequence, use the shared reference's
[finite root-owned execution](../../references/merge-gate.md#finite-root-owned-execution)
from the caller's clean, reclaimed feature worktree. Establish actual observed worker end
before takeover, eligible order, scope and exact mandatory assignments; write the private v1
context from those facts and the retained refresh chain. Invoke the installed `refresh-merge`
once with the retained claim token and context path. It owns the ordinary refresh, full
candidate verification/push, CI wait, gate, derivative and guarded merge sequence. Read its
terminal result on completion, retain its packet on hold, and use the existing trajectory/
status path before stopping. Only verified MERGED proceeds to tracking and cleanup below.
The worker's handoff does not grant the worker this invocation. Standing-policy admission
bound to one head stays with campaign's manual gate/evaluation route; restock stays PR-only.

- Use the repo's required merge method. Per common convention, **do not squash
  code PRs** — squashing collapses the small logically-scoped commits that
  `git bisect` relies on. Use `--rebase` (linear history) or `--merge` unless
  the repo says otherwise. Squash is acceptable only for pure doc/spec
  review-iteration PRs.
- **Every merge passes `--match-head-commit`**, not only restock PR-only mode — the gate
  above ends in that invocation and there is no merge path here that skips it. An
  issue-backed merge binds the gate's `HEAD_SHA`; restock PR-only mode binds the caller's
  `$EXPECTED_HEAD_SHA`, which was already validated at entry and is deliberately not
  re-read here. Never pass the synthetic local-integration commit as the pull-request head.
- When several sibling PRs are in flight, **merge serially**: after one lands,
  gate only the next eligible PR in the caller's existing landing order. Leave waiting
  siblings' heads alone. Issue-backed refreshes follow the shared gate's
  [bounded recovery](../../references/merge-gate.md#bounded-refresh-recovery); retain the
  chain in existing private workflow notes (campaign retains its own row notes).
  The third distinct proven failure holds before another refresh; post/read back the
  existing complete trajectory before its blocked/needs-human transition. A standalone
  run keeps those notes for resume; it does not invent missing history as zero.
  Restock PR-only mode retains its separate caller-bound contract above.
  An admitted refresh merges the updated `BASE_BRANCH` in — never rebase a pushed
  branch: force-push is denied. Regenerate artifacts, rerun full candidate guardrails
  and CI, and repeat the whole gate against the new head before merging it. If the
  repo forbids merge commits (linear history) so a base merge-in is
  unacceptable and a pushed-branch rebase is denied, stop with a named
  blocker. Never merge an unmergeable PR on the strength of
  previously-green checks. A refresh invalidates the previous SHA, checks, and handshake;
  it never resets the recovery chain or supplies original author approval.

**What the completion report covers.** Merging lands the change; it does not
establish what the merge triggered. A workflow that runs on `BASE_BRANCH` — a
publish, a release tag, a deploy — fires *after* the merge, and `$deliver`'s
green CI ran against the pull request head *before* it, so neither covers it.
Nothing here reads that run. Report the merge landing, not everything
downstream of it, and say plainly that the base-branch run the merge triggered
is unverified, so whoever owns it knows to look. Say it even where the
repository looks like it publishes nothing — nothing here establishes that it
does not. See [true-seeing](../../references/true-seeing.md), *Every claim
needs its own command*.

**Caller contract.** If invoked inside `$quest`, completing the cleanup means
the issue is done — the change landed, and what the merge triggered on
`BASE_BRANCH` is not covered. End your turn with a summary. If running
standalone, the same applies: once cleanup is verified, report and stop.

## Track state on the operator-merge path (quest-log skill)

The default hand-off path already posted its `WORK:TRAJECTORY` above. This section covers the
operator-merge path only:

- **Operator-merge path** (you merged, above): for a `Refs`-bound PR (quest-log's
  `pr_issue_binding`), apply quest-log's post-merge `Refs` rule and do not close the issue;
  it is not `MERGED_ISSUE_OPEN`. Otherwise read the issue's state. If `Closes #N`
  did not auto-close it, close it only when this was a human-run merge or an
  independently verified operator grant covers closure of this exact issue.
  A standing repair policy grants no separate close action. Without closure
  authority, return `MERGED_ISSUE_OPEN` to campaign with the actual PR and issue
  state; leave its labels intact and let campaign park it for operator
  reconciliation. After verified closure, strip its `status:` labels and post
  a `WORK:TRAJECTORY` comment with `outcome: merged via PR #N`, guardrail
  status, and any surprises. Compose it with both markers and post it through the
  [post-annotation recipe](../quest-log/SKILL.md#recipe-post-an-annotation), which
  refuses a block missing either.
- **Restock PR-only path:** do not invent or close an issue and do not reconcile cleared
  dependents. After the guarded merge, complete the pending/applied terminal trajectory on the pull
  request and remove its `status:` labels. Terminal tracking precedes unit cleanup.

  If the merge succeeded but either terminal write still fails after readback and its one bounded
  retry, re-read the authoritative merged state and expected head. Never retry the merge. Return
  `MERGED_TRACKING_INCOMPLETE` with the exact missing trajectory or labels and leave the unit
  worktree/ref untouched. Ownership returns to restock, which retains its manifest and repairs the
  tracking state on a later run before exact Git-aware unit cleanup.

### Post-merge reconciliation

The operator-path issue writes above run only when this invocation performed the merge. On an
entry snapshot that was already `MERGED`, do not repeat them; verify the merged issue's current
closed state. A merged-but-open issue whose PR is `Refs`-bound gets quest-log's post-merge
`Refs` rule unless a complete `WORK:TRAJECTORY` after the merge already records it; any other
merged-but-open issue returns `MERGED_ISSUE_OPEN` for operator reconciliation without an
inferred close grant. Perform shared dependent
reconciliation below only after verified closure.

#### Release cleared dependents

After verifying the merged issue is closed, run the `quest-log` skill's canonical
recipe in Bash: `bash "<plugin root>/skills/quest-log/assets/cleared-dependencies.sh" apply <owner/name>`.
`<plugin root>` is the installed plugin's own root, the directory two levels above this
skill's own directory, which the harness names when it loads the skill; it is never the
target repository. This is the primary
owner of the cleared-dependency `status:blocked → status:ready` edge. Report every readied
dependent and every retained dependent with its actionable reason. Do not limit the scan to
the merged issue's prose or comments: the recipe exhaustively evaluates canonical
`Blocked by #N` records, including records with an exact ` — ` explanation suffix, on all
open blocked, non-epic issues. A per-dependent failure does
not prevent other dependents from being evaluated.

## After a merge (yours or the user's)

In restock PR-only mode, replace this general list with the caller-supplied unit disposition: remove
only the exact unit worktree and temporary ref, and only after terminal tracking is verified. Honor
`shared: retain`; never switch or delete the shared clone, run root, manifest, or reports. On
`MERGED_TRACKING_INCOMPLETE`, perform no unit cleanup.

1. `cd` to the main checkout. If you have been working in an external
   worktree you are standing in the directory step 2 removes, and every
   step below is wrong from there: `git switch` refuses a branch checked
   out elsewhere, and `git worktree remove .` succeeds and takes your
   working directory with it.
2. Remove any external worktree **this run created** for this issue. If the
   harness created it with its own tool — `EnterWorktree`, a `/worktree`
   command, a `--worktree` flag — tear it down with that tool's counterpart.
   Reaching past it for `git worktree remove` leaves the harness holding a
   workspace it still believes is live, the teardown half of the phantom state
   `$forge` warns about on the way in. Otherwise `git worktree remove`,
   then `git worktree prune` to clear any registration a previous removal left
   behind — worktree bookkeeping, not the remote-tracking prune below.
3. Switch to `BASE_BRANCH`.
4. Fast-forward pull.
5. Delete the merged local branch.
6. Prune remote-tracking branches.
7. Verify the working tree is clean.

Worktree removal comes before branch deletion because a branch checked
out in a worktree cannot be deleted at all — the reverse order refuses
every time it matters.

**Step 2's scoping is load-bearing, not a formality.** A worktree another agent created
belongs to that agent, and merging its pull request does not prove it has stopped: a
`$quest` worker stops at hand-off, which comes some way *after* its pull request
first reads green + mergeable. Removing that directory while its owner is still inside it
surfaces as `fatal: Unable to read current working directory` out of that agent's next
push.

So leave it alone and record it as deferred cleanup, naming the worktree path and the
branch it holds — reported to your caller, or carried into your own deferred list when you
are the `$campaign` orchestrator running this inline. Either way the orchestrator is what
acts on it: it holds the end-of-run notification the removal waits on, and its step 6 owns
the retry and the gated deletion. Never `git worktree remove --force` your way past this:
the force *is* the failure mode, not the way around it, and it discards whatever the agent
had not committed.

Step 5 needs no such scoping, because git supplies it: a branch checked out in another
worktree cannot be deleted, by `-d` or `-D`. Take *that* refusal — a branch held by a
worktree you did not create — as the same deferral. A refusal on your own branch, after
step 2 removed your own worktree, is a different thing entirely and is yours to resolve.
