# 0128 The evaluation harness lives in a separate private repository

## Status

Accepted (2026-12-24)

## Context

Issue #612 needs a harness that runs adept, and other arms such as a plain agent, on benchmark tasks and
exports a patch to grade. #603 (R6) requires that no arm can reach task definitions, fixed replies or
scoring. An arm runs model-chosen commands and needs a model key. Its location was left open.

Nothing below is built yet. The work has four pieces: (1) this record; (2) a stand-in `gh` with a local
remote; (3) pinned container images; (4) a runner, proven on a dummy task. Pieces 2 to 4 become issues in
the evaluation repository.

## Decision

1. **Location.** The harness, its task definitions, fixed replies and scoring live in a separate private
   repository, "the evaluation repository". Once isolation is proven (point 4), harness code may be
   published as a copy without history; the evaluation repository itself stays private, and so do task
   definitions, replies and scoring. Its checks run locally; hosted CI stays off until the operator
   approves a budget. It runs Claude only for now.
2. **What an arm gets.** Each trial runs in a new container from an image pinned by digest, which fixes the
   agent CLI, model, effort and, for adept, the plugin commit. It holds the task repository at its base
   commit without later history, a local Git remote, the stand-in `gh` with the task's issue, and the arm's
   own skill pack. adept is installed from an export of the pinned commit without its evaluation protocols
   and reports, this record and other documents about the harness. The evaluation repository, the host's
   home directory, the container engine's socket, other trials and results are never mounted. The only
   credential is a model key in a provider workspace used for evaluations alone, which has a spending limit.
3. **Scoring** starts after the arm's container has stopped. The patch, from the base commit to the run's
   branch, is exported and then graded in two further containers that hold no credential and have no
   network. Only the grading one gets the scoring material. The host never runs Git or anything else on
   files an arm wrote.
4. **Network.** An arm can send plain model requests and nothing else. Allowing only the API's host is not
   enough, because the API can reach the internet on a caller's behalf. Each API feature that makes the
   provider contact another host, run an agent or code environment, or keep data that another trial can read
   is refused, by the runner's control or at the provider. Today these include web search and fetch, MCP
   servers, content given by URL, hosted agents and stored files. The runner creates its control with the
   trial and removes it when the trial ends, failed or not. Isolation counts as proven for an image when,
   from inside it:
   - a public host by name and by address, the host machine and the evaluation repository are unreachable;
   - each such API feature that the provider offers at that time is refused;
   - a marker planted in the scoring material is not found;
   - a model request succeeds, and with the runner's control removed the public host is reachable, which
     shows that the probes work.

   A change to the image, mounts, network or provider settings needs a new proof. The operator reads the
   result before a benchmark trial runs on that image and before any harness code is published.
5. **Packages** go into the image when it is built, where no key and no scoring material is present. A task
   that still needs a download gets a read-only copy of the named packages, the same for every arm.
   Otherwise the task is left out. No trial gets a public registry.
6. **Fixed reply.** Trials run in interactive mode with scripted replies, which stand in for an operator who
   is present. The runner does not send `interaction: unattended`, so the harness is deliberately not a
   caller under `references/non-interactive-runs.md`, although that file and
   [0117](0117-non-interactive-run-contract.md) name it as one. Every arm gets the same launch prompt, apart
   from the instruction that invokes its skill pack. It asks the arm to commit its work and to end with a
   stated closing line when the work is finished or given up. When a turn completes normally without that
   line, the runner resumes the session with the one fixed reply. The reply names no task, arm or skill. It
   approves what the run proposed, tells it to follow its own recommendation on open choices, and repeats
   the closing-line rule. The operator approves its text before the first paid run. Each reply sent is
   counted, for every arm. All arms have the same limits on replies, time and spending; a trial that reaches
   one stops, is graded as it stands, and records which limit. A crash or an API failure gets no reply and
   is a harness failure.
7. **What comes back into adept** is this record, and evaluation protocols and reports under
   `docs/benchmarks/`. They may name tasks, but carry no task text, reply text, transcript or scoring
   material.
8. **Drift.** The stand-in fails on any call it does not implement and logs it. If the copied `gh` version
   would have accepted the call, the trial is also a harness failure, not a result for the arm. A call that
   the real `gh` would reject too is the arm's own mistake and simply fails. Moving the adept pin requires
   reading how its `gh` and Git remote use changed since the old pin, then rerunning the stand-in's tests
   and the dummy task.
9. **What #613 needs.** Arms and the number of trials are inputs to the runner, so its four arms and at
   least three trials need no new code. Each trial records task, arm, trial number, pins, cost, wall time,
   replies, how it ended, unimplemented calls, the grade, and whether the arm's skills ran. That last comes
   from the session output, captured outside the container, and not from what the agent says. Failed trials
   are kept. The runner refuses to start a paid run without an approved cap, and starts no trial whose
   spending limit, added to what is spent and running, would exceed it.

Open, with the piece that settles each:

- What the stand-in reports for CI checks, and the `gh` version it copies (2).
- The mechanism that refuses requests, and whether it can hold the model key so that the arm does not (3).
- How the run's branch is identified by one rule for every arm, the wording of the closing line, and how
  long an agent's background work may run before its process counts as ended (4).
- The values of the limits, the other skill pack, the placebo, and how often a trial lost to a harness
  failure is run again, by one rule for every arm (#613, with the operator).

## Consequences

- Results describe adept with an operator who agrees to everything, not unattended runs or the risk gate,
  and a report must say so. Where adept needs an approval that names the run or an option, such as after a
  review budget stop, the reply is not one. That trial may stay parked and is graded as it stands.
- An agent that forgets the closing line gets a reply it did not ask for. The count is an upper bound on
  questions, in every arm.
- The key is exposed to the arm unless piece 3 takes it out. The workspace's limit bounds the loss.
- Features turned off at the provider may be off for its whole organization, so evaluations may need one of
  their own.
- adept's gates do not notice that a change broke the harness. It shows when the pin moves.
- A stand-in can answer wrongly where the real `gh` would not. The dummy task covers only the calls it makes.
- Cost is the agent CLI's own estimate, so a report compares its total with the provider's usage for the key.
- Readers of adept cannot rerun a published evaluation from public material alone.

## Considered & rejected

- **Do nothing.** judgment: fit. #613 and #614 would have no way to run adept beside other arms.
- **Keep it in adept, with an export that omits it.** verified: the installed 7.48.0 plugin cache holds
  `docs/`, `scripts/` and `tests/`, and `gh repo view` reports adept as `PUBLIC`. The export would hide the
  files from the install, but they would stay public, one fault in the network control away from an arm.
  Every harness edit would also need a plugin version bump under
  [0022](0022-versioned-manifest-and-bump-gate.md), and a runner is a program that the anatomy rules keep out.
- **A public repository from the start.** judgment: security. It would expose the harness before its
  isolation is proven, and task definitions could never be put in it.
- **Unattended trials that park and restart.** verified: 0117 says a caller "can rarely predict the
  exact exclusion set for an arbitrary issue", so the first run parks and a second carries the approval.
  That approval differs per task, so it is not one fixed reply, and the restart is a cost and a second
  attempt that no other arm has. A standing policy avoids the park, but only for the class of repairs it
  names, and it would have to be added to each task repository.
- **Let a model decide whether a turn ended in a question.** judgment: complexity. It adds cost and an error
  rate that could differ between arms.
- **Allow package registries.** judgment: security. A registry serves whatever anyone uploads, adept and task
  solutions included.
- **Allow the API's host and turn features off in the CLI only.** verified: the provider documents
  [web search](https://platform.claude.com/docs/en/agents-and-tools/tool-use/web-search-tool) as a request
  field, on unless an administrator disables it, and
  [hosted environments](https://platform.claude.com/docs/en/managed-agents/environments) with unrestricted
  network access by default. Anyone holding the key can use both without the CLI (read 2026-12-24).
