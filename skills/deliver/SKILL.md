---
name: deliver
description: "Push a feature branch, create or update a pull request, and drive it to green CI and a mergeable GitHub state. Use when asked to ship, publish, or prepare completed work for merge, including as the shipping phase of an issue flow."
---
# Ship It: PR Creation and Hand-Back

Push the branch and drive the PR to **green CI and mergeable state**. Both are
required — CI can be green while the PR is behind, dirty, blocked, or
conflicting against its base.

If you are running as part of `$quest`, `BASE_BRANCH` and guardrail
commands are already recorded from `$attunement`. If running standalone,
discover them first.

**Caller contract.** If invoked inside `$quest`, completing this step
(green CI + mergeable) means proceed to the next step — do not end your turn.
Stop only on a genuine blocker you have named.

Check for [goal drift](../../references/goal-drift.md) on entry or resume,
as evidence arrives and after each delivery repair. On a pause, hold further
repairs, pushes and PR writes. Report what already reached the remote and
return the warning to the caller or operator.

## Issue-backed write contract

An issue-backed invocation requires its caller's exact scope token: `$deliver <issue>
--claim-token <scope-token>`. Missing or ambiguous tokens stop before any remote write;
never acquire, recover or infer another holder's token. Issue-free invocation retains
its existing direct commands.

`<plugin root>` is the installed plugin root, the directory two levels above this
skill's own directory named by the harness when it loads the skill. Substitute that
absolute directory before invoking a helper; it is never the target repository.

Use `"<plugin root>/skills/deliver/scripts/deliver-write"` for issue-backed
push and every PR creation/body update, with `--claim-token TOKEN REPO ISSUE` followed
by one fixed operation: `push`, `pr-create BASE TITLE BODY-FILE`, or `pr-edit PR BODY-FILE`.
The helper binds the current feature branch/origin and destination, then invokes the
canonical tracker on github.com immediately before its selected write. Only held0
permits it; absent2/foreign or malformed6 preserve diagnostics and local checkout path,
stop the remaining delivery writes, and never reacquire. Transport4 remains an ordinary
retryable pre-write failure under existing workflow authority, not an automatic retry.

A successful push followed by a lost gate before PR creation leaves the remote branch;
report that phase truthfully instead of claiming no write occurred. Verification and
write are not atomic, including the required managed pre-push hook interval. The managed
push may exceed120seconds for that suite under the explicit operator exception; hooks
remain mandatory and claim/GitHub-call bounds remain unchanged. Timeout PR writes are
indeterminate and require inspection before another attempt. See [ADR0077](../../docs/adr/0077-claim-verified-delivery-and-publication.md).

## 1. Final local verification

Identify the final candidate after implementation, review fixes, and
simplification. Use the command and hook coverage recorded by `$attunement`.
The final candidate needs one full local suite result, including checks outside
the edited paths. If a mandatory pre-push hook runs that suite on the exact
branch object being pushed and blocks failure, let the hook own this gate: do
not run an equivalent full suite manually before pushing. Otherwise reuse a
prior successful full result only when [true-seeing](../../references/true-seeing.md)
establishes that its tested inputs, scope, environment, and integration base
still apply; run the full suite before pushing when no applicable result exists.
Focused assembled-branch checks cannot stand in for full coverage. A repository
rule requiring an additional full run still applies; name the rule and both runs.

Fold any fixup commits into the logical commits they belong to before pushing.
Once a branch is pushed to a shared remote, the harness blocks force-push and
interactive rebase, so a messy history can no longer be cleaned up. Keep
commits small and logically scoped (do not collapse them) so a later `git bisect`
can pin a regression to a minimal change.

## 2. Create the PR

**If HEAD is detached there is no branch to push.** An externally managed
workspace can hand you one — `$forge` detects the case and leaves it here,
because this is the first step that needs a branch name. Create one at the
current commit (`git switch -c <name>`) before pushing; derive the name from the
work and say what you chose.

Push the branch (issue-backed: `deliver-write --claim-token TOKEN REPO ISSUE push`;
issue-free: ordinary `git push`). The hook's successful exit counts only for the object it
actually checked. Confirm the pushed branch object's full SHA matches the
checked candidate before recording a full pass. A skipped, failed, cancelled,
or inconclusive hook has no passing result. Diagnose a failed hook before
another push. A push the harness backgrounds is waited on under the
[worker rule in dispatch liveness](../../references/dispatch-liveness.md#waiting-mechanics).
If HEAD, relevant inputs, the integration base, or the execution environment
change, reassess the assembled-branch and final evidence before claiming coverage.
A new phase alone never invalidates an applicable result or requires another full run.

Open a PR against `BASE_BRANCH` (issue-backed: `deliver-write --claim-token TOKEN
REPO ISSUE pr-create BASE_BRANCH TITLE BODY-FILE`; issue-free: `gh pr create`).
Use `pr-edit PR BODY-FILE` through the same helper for issue-backed body changes,
after the PR already corroborates its linked issue. If that binding is absent, stop and
inspect it before a separately claim-verified metadata repair; the body helper cannot
establish the missing binding. Verify before other issue metadata writes. Its body describes only
what is in the diff, in plain factual language. Avoid inflated words such as
"critical", "crucial", "essential", "significant",
"comprehensive", "robust", or "elegant".

Every PR body carries a `## Behavior changes` section, placed above any `Narrowed from issue`
heading and the trailer. List one bullet per observable behavior change — a change to output,
exit code, accepted input, network behavior, a default, or an invocation's contract — or write
the single line `none`. Draw it from the diff, and from the spec's Scope and the branch review's
findings when the delivery has them. On every delivery, a bullet never places a closing keyword
(`close`, `fix`, `resolve` and their forms) before an issue reference: GitHub closes that issue
on merge, and the trailer is the only part of the body that may name an issue to close. Keep the
section current with the diff: when a later push adds an observable behavior change, update the
section in place without altering the rest of the body, including any appended `## Review exit
payloads`; any `pr-edit` body rewrite keeps the section present and current.

When `## Behavior changes` lists a change and the repository uses typed PR
titles, use its convention's type for that change, such as `fix` or `feat`.
Do not use `refactor`, `style`, or another type when the repository's own
definitions exclude behavior change from that type. Those definitions govern;
a repository with no typed-title convention is unaffected. When a `pr-edit`
introduces or changes a listed behavior change, keep the title consistent
with this rule. The body-only helper stays unchanged; use the existing
separately claim-verified metadata path for an issue-backed title correction.

Omit the trailer for standalone use with no
linked issue. A caller whose own skill fixes the trailer, such as `$counterspell`, keeps it.
Any other issue-backed delivery outside `$quest` ends with `Closes #<issue-number>`.

On a `$quest` delivery, choose the trailer from the charter ([ADR
0101](../../docs/adr/0101-charter-narrowing-and-refs-binding.md)): the issue's authoritative
`WORK:SCOPE`, selected with [quest-log's
recipe](../quest-log/SKILL.md#recipe-select-the-authoritative-scope). If the read fails or finds
none, stop, naming the read and its retry, rather than guessing. Repeat its `narrowed from issue`
entries under a `Narrowed from issue` heading, each item's text in a code span whose backtick fence
is longer than any backtick run in the text, and keep every closing keyword (`close`, `fix`,
`resolve` and their forms before `#N`) out of the body apart from the trailer.

- End with `Closes #<issue-number>` when the record says `narrowed from issue: none` or every
  entry names an owner other than `none`. After the create or edit, re-read the PR and require
  `closingIssuesReferences` to name this issue alone.
- Otherwise end with a whole line `Refs #<issue-number>`. List the unowned entries as follow-up
  candidates; when the charter has no narrowing record, say so as the reason the issue stays
  open. After the create or edit, re-read the PR and require quest-log's `pr_issue_binding` to
  return `refs`. Commit messages close issues too: merge and rebase merging carry every branch
  commit onto the base, so before writing the PR read `git log --format=%B
  origin/<BASE_BRANCH>..HEAD` after fetching, and stop on any message where a closing keyword is
  followed directly by an optional colon and whitespace and then `#N`, `<owner>/<repo>#N` or the
  issue's URL — GitHub's own rule; a keyword elsewhere in the subject closes nothing. The
  pushed history cannot be rewritten, so the remedy is the operator's: give the unowned entries
  owners and deliver with `Closes`, or accept that the merge will close the issue and record
  that in the PR body.

A failed re-read check is a defect to fix before anything else is written.

At hand-back, report the actual number of full local runs, including failed
attempts, why each ran, and their observed total duration from the verification
record. Keep unknown durations unknown; do not benchmark solely to fill the
report. Report CI
separately.

## 3. Drive to green + mergeable

This is `$deliver`'s hand-back condition, not authorization to merge. An
issue-backed merge must separately pass ADR 0035's commit-bound four-part gate,
including its author handshake.

Long commands run in the foreground with a raised timeout, and a worker never ends a turn waiting on a completion notification.
[Dispatch liveness](../../references/dispatch-liveness.md#waiting-mechanics) states this worker rule, including a call that outlives its timeout.

Poll in a loop — **do not stream**. `gh pr checks <PR> --watch` pipes every
incremental status frame into context for the entire CI run; the intermediate
frames carry no decision value, only the terminal states do.

1. Poll checks in the **foreground**, one **bounded, compact** snapshot per call:
   `gh pr checks <PR> --json name,bucket`. Each call finishes under the harness's
   foreground maximum and leads with no `sleep` the harness refuses — Claude Code
   refuses a foreground command that leads with a long one. Space the calls with
   pauses the harness accepts or with other work in hand, never with a background
   task the turn ends on; if the harness refuses a pause, poll without one rather
   than background the wait. No streaming output enters context.

   Decide from `bucket`, over every check, not from `state` or the exit code (with
   `--json` it exits 0 whatever the checks' state). Any `pending` means not done.
   Once none is pending, any `fail` or `cancel` counts as a required check failing
   and goes to step 2; `skipping` is not a failure — skipped integration jobs that
   require unavailable hardware or external services may be expected. `no checks
   reported` (exit 1, no JSON) just after a push means the checks have not
   registered yet: treat it as pending for the first minute or two after the push,
   and if it persists, stop polling and report that no checks registered. Any other
   call that yields no JSON is a failed call, neither pending nor a verdict: retry
   it once, then stop and report the `gh` error.
2. If a required check fails, establish its cause before fixing it. Direct correction is allowed
   only when the current failure artifact or an already-recorded investigation identifies a
   specific cause and the correction follows from that evidence. Familiarity, a plausible fix, or
   stale evidence from another failure is not enough. Without current causal evidence, run
   `$detect-curse`, then apply only the evidence-backed correction, run relevant local guardrails,
   push, and restart the loop. If the same artifact recurs after the same correction with no new
   evidence, stop instead of repeating the diagnose-fix cycle. **Never re-run a failed check hoping
   for green** — see [true-seeing](../../references/true-seeing.md), *Flaky tests*.

   That rule bites only where the check is actually nondeterministic: the same
   check passed on an earlier run of this same commit, or passes again with
   nothing pushed between. Then read the log. A runner, network, registry, or
   cache error that fired before the tests ran is infrastructure — re-run once
   and name the external cause in the PR body, because a re-run whose cause you
   can name is diagnosis, and "it was probably infra" is not. A failure the
   repo's own test raised is a determinism defect: fix it, or file it and stop.
   Filing does not turn the check green, so there is no exit condition left to
   reach — report the PR state and the issue reference to the operator, the
   same shape as step 8. Note either outcome in the PR body: a PR that went
   green on a retry looks afterwards exactly like one that went green first
   time, and only you can still tell them apart.
3. Poll merge state with `gh pr view <PR> --json mergeable,mergeStateStatus`
   (always request explicit `--json` fields — never a bare `gh pr view`, which
   dumps the full body and comments). Green checks alone are never the exit
   condition — checks run on the branch head, not the merge result.
4. Hand back only when required checks are green and `mergeStateStatus` is
   `CLEAN` with `mergeable` equal to `MERGEABLE`. This does not authorize a
   merge; ADR 0035's commit-bound gate governs that decision.
5. If merge state is `BEHIND`, merge the latest `BASE_BRANCH` into the PR
   branch (a pushed branch cannot be rebased — force-push is denied; rebase is
   an option only before first push). After resolving, **regenerate any
   generated docs or snapshots** the base may have moved (a recurring
   cross-PR conflict zone), reassess assembled-branch coverage, run affected
   checks, and establish final full evidence as in step 1 before pushing and
   restarting the loop.
6. If merge state is `DIRTY` or `CONFLICTING`, resolve conflicts, regenerate
   generated artifacts, reassess assembled-branch coverage, run affected
   checks, and establish final full evidence as in step 1 before pushing and
   restarting the loop. If one
   conflict-resolution pass does not clear it, stop and report the blocker
   instead of spinning.
7. If merge state is `UNKNOWN`, retry a small number of times with short
   waits. If it stays unknown, stop and report the current PR state.
8. If merge state is `BLOCKED`, `HAS_HOOKS`, or requires human
   review/approval, stop and report exactly what external action is needed.

**Track state (quest-log skill).** Once the exit condition holds (required checks
green and `mergeStateStatus` `CLEAN`/`MERGEABLE`) **and** an issue number was supplied,
ensure-create the labels, then set the issue to `status:awaiting-merge` (single-active
swap). Do **not** post `WORK:REVIEW` — standalone `$deliver` has no review data; when run
inside `$quest`, `$quest` owns that write.

When invoked by quest, resolve the ledger from its validated forge handoff. Only after the
exit condition and exact PR/head readback succeed, append and read back
`delivery-complete: <owner/repository>#<PR> @ <full-head-sha>` in that ledger. Report the exact
head to quest. This attests delivery, never review: a repair-created head needs fresh branch
review before quest publication. Standalone delivery creates no forge or review evidence.

Do not sit in a watch loop on an unmergeable PR — when in doubt after one
resolution attempt, surface it to the operator rather than spinning.
