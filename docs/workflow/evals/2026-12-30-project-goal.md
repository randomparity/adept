# Project goal before implementation

For #659 I used a temporary Git repository with default branch `trunk`.
I read the tree and blobs at each commit using the [shared check](../../../references/project-goal.md).
The Git observations below are real. The decisions are a manual walkthrough
with simulated approvals, claims and dispatch. No agent or tracker ran.

## Setup and first worker

Start without either file. Then add an `AGENTS.md` with just a formatting rule.
Both tree listings succeeded. Neither supplied a goal.

| Situation | Decision |
|---|---|
| Direct quest or two campaign rows | One proposal from the root. Preserve the formatting rule, add the link, and propose “Help operators preview a deployment before making any changes.” No claim, baseline run or worker launch. Backlog filing remains available. |
| Operator declines or the run resumes unattended | Report the missing declaration. Keep the issues and existing claims untouched. |
| Operator accepts the two edits | Prepare the separate change. The setup branch had both files while `trunk` still had only the old instructions. Hold the original work. |
| Fast-forward `trunk` to the approved edit | Verify the link and wording on `trunk`. A standalone quest can proceed to its normal gates. The first campaign worker reads the same goal blob independently before claiming. |

## Rechecks

- A README change advanced the tip and preserved the goal blob. Scope still fit.
  A later commit required immediate application without preview. The detached
  checkout still showed the approved preview goal. A worker dispatched before
  the change reports the mismatch before claiming. A resumed quest or campaign
  holds the conflicting scope for the operator, even with a reusable baseline.
- A missing target, a heading alone, two competing goal sections and a symlink
  each failed to establish the goal. The duplicate section changed only
  `AGENTS.md`, so comparing just the goal blob would have missed it.
- An unknown ref and an attempt to read a commit as a blob each exited 128.
  Report a read failure. Neither result supports proposing a new file.
