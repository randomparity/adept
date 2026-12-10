# Base guardrail comparison

Issue #578 and epic #576 R2. See [ADR 0112](../../adr/0112-baseline-compares-completed-observations.md).

## Scope

After discovering guardrails, pin the fetched base tip. Use step 5's local full-suite command
and its applicable CI workflows. Read the latest relevant base-branch CI run per workflow
with an explicit repository, workflow, branch, event and commit. Verify the returned SHA.
A completed success is green and failure is red. If any observation is missing, pending,
unreadable or inconclusive, CI is unknown. Otherwise a failure makes CI red.

A Bash helper executes approved setup, prerequisite probes and the guardrail in a new detached
worktree for that SHA. Step 5 supplies the trusted commands and decides which actions have
authorization. A known missing setup prerequisite, unavailable permission, or unavailable
command must yield not-run with its reason. Verify guardrail prerequisites after setup.
The helper distinguishes its deadline from a command's own status, tears down the process
group it started on expiration and removes only its private worktree. Setup failures, including
setup timeouts, leave the guardrail unstarted. Failure to remove the worktree is reported.

Use a deadline of three times the observed full-command seconds (round up, minimum one
observed second) or 30 minutes when unknown. Keep measurement separate from budget. Record
SHA, exact command, context and private output reference under existing verification results,
local and CI evidence, classification, exit status, failure count and elapsed guardrail time.
Use the runner's explicit failure tally, zero for a completed green run and unknown where no
count is established. Unstarted operations have no guardrail duration or exit status.

## Global constraints

Bash 3.2 on macOS and Linux. No additional runtime dependencies.

## Failure model

- Actors and deployments. A local operator or dispatched agent running attunement on macOS or Linux.
- Assets. Caller checkout, exact base identity, local setup/guardrail ownership and CI evidence.
- Accepted failures. A workflow with no conclusive matching run yields unknown. A runner without
  a machine-readable tally can leave the count unknown. A command that deliberately detaches from
  its process group is outside the supported foreground guardrail lifecycle.
- Other owners. #577 owns host substrate probes. #579 owns fingerprints and reuse.

## Threat model

- Boundaries. Commands come from repository instructions inspected at the pinned, trusted base.
  CI metadata is untrusted input. Git creates a private detached worktree in the configured external
  worktree parent or repository sibling worktree root, on the substrate used by later workers. A linked worktree isolates work files and shares repository metadata.
- Actors. Authorized repository code runs with the operator's permissions. Setup and guardrails
  may touch the host; step 5's existing authorization and prerequisite checks apply.
- Controls. Execute only explicitly selected trusted command text. Keep CI fields separate from
  commands, check repository/SHA/workflow and retain run ID, attempt and verdict. Capture raw logs privately.
- Out of scope. Sandboxing arbitrary hostile repository code or reverting authorized setup
  side effects would require a different execution environment.

## Success and validation

Behavioral fixtures exercise the four conclusive pairs, unknown, failed setup or prerequisite,
a real deadline and a completed nonzero with the same conventional timeout status. Use a real
throwaway Git repository to observe setup order, branch identity, exactly one guardrail, cleanup,
placement outside the temp/log root, and preservation of the caller’s files. A representative runner summary demonstrates count
handling. A dry run exercises the skill's CI selection against a known exact-SHA Verify run.
