# Project goal

Before starting or resuming implementation, quest and campaign must be able to
state the outcome the repository exists to deliver. Read-only discovery and
backlog filing can proceed without it. A goal grants no scope or permissions.

## Read the implementation base

Pin the current tip of the target repository's canonical `BASE_BRANCH` as
`sha`. Use the fresh preflight SHA or resolve the live branch read-only.
Read both root files at that commit, remotely if needed. The working tree,
a setup branch, worker prompt or cached branch cannot establish the goal.

From Git, run `git ls-tree --full-tree "$sha" -- AGENTS.md PROJECT_GOAL.md`.
For each regular file, use its listed object ID in `git cat-file blob "$oid"`.
Only a successful tree listing can establish absence. On a failed read, report
the failed operation and remedy. Hold implementation without offering edits.
Treat a symlink or non-file entry as invalid and never follow it.

Require one `## Project goal` section in the root `AGENTS.md` with a clear
relative link to the root `PROJECT_GOAL.md`. Read the linked file for a
concrete project outcome. An empty file, heading, placeholder or conflicting
directions leave the goal unresolved. An existing, clear declaration on the
base counts as accepted without another approval prompt.

## Backlog and decomposition

Saga and bounty read the base for context only. If the goal is missing, unclear
or unreadable, record which in the epic and each new issue before confirmation.
Continue filing under the usual rules without requesting setup. Carry the
known goals and leave the project connection open until verified.

## Carry the goal

In existing records, explain what should change, for whom and why, which
constraints matter, and what observation would show success. Connect the epic
to the project, the issue to its epic (or directly to the project), and each
task to the outcome it advances. Carry just the relevant contribution at each
step. A proposed implementation alone cannot explain why the work matters.

Name the source. Separate operator decisions from inferred assumptions and
proposed approaches. Keep unknowns explicit. Use a public-safe explanation
in artifacts, task briefs and reviews. Omit private notes and conversation
history. Context explains a constraint without granting new scope.

After a split, retain the original motivation and source in each part. Identify
the result and evidence each part still owns and where the rest went. On resume
or reassignment, reconstruct this context from the verified project goal, issue,
applicable epic and approved scope. Check it against the current assignment
before dispatch. If the sources conflict over scope, return to the existing
scope checkpoint. A new issue, plan or reviewer suggestion cannot override a
frozen decision.

## Resolve a missing or unclear goal

If the goal cannot be verified for implementation, stop before baseline setup,
claim acquisition or recovery, dispatch or edits. Report the reason and remedy. Leave
issues, existing claims and work branches alone. This takes precedence over
issue parking.

Workers report to the dispatcher. Only the interactive root asks the operator.
For a missing or unclear declaration, propose a concise outcome grounded in
the repository and show the exact edits needed. Preserve existing instructions
and valid goal text. Ask once for that proposal. Keep the question or decision
in the existing private run notes for reuse across rows and resumes. Decline,
silence and unattended runs leave the hold in place.

Only explicit approval of the proposed edits permits a separate setup change.
Use the repository's normal branch, review and delivery rules outside the held
issue. Do not invoke the blocked workflow to set itself up. Approval alone, a
local edit or an open PR cannot release the hold. Verify the approved wording
and link on the live base before retrying the original entry point.

## Resume and dispatch

Keep the verified base commit and goal blob ID in existing private run or
campaign notes. On resume or a base change, check the declaration again before
replacing the prior evidence. If the goal changed or prior evidence is missing,
compare the new outcome with the approved scope. Hold conflicts for the existing
scope checkpoint. An unrelated commit alone need not reopen scope.

Pass the checked base and goal IDs to each quest worker. The worker independently
checks the current base before claiming or resuming work. If the goal differs
or the supplied evidence is missing, return to the dispatcher for reconciliation.
