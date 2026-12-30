---
name: quest
description: "Implement a GitHub issue end to end through scoping, feature-branch setup, design, contract-based verification, adversarial review, threat scan, simplification, pull-request creation, CI, and merge handoff. Use when asked to work, implement, or resolve a specific GitHub issue with the repository's full workflow."
---
Implement the supplied GitHub issue end-to-end on a feature branch, following
the repo's `AGENTS.md` conventions, and drive it to a CI-green, mergeable PR
ready for the user to merge.

Work the steps in order and keep the guardrails green at every commit. A red guardrail may be fixed
directly only when the current failure artifact or an already-recorded investigation identifies a
specific cause and the correction follows from that evidence. Familiarity, a plausible fix, or
stale evidence from another failure is not enough; without current causal evidence, run
`$detect-curse` before proposing a correction. If the same artifact recurs after the same
evidence-backed correction with no new evidence, stop instead of repeating the diagnose-fix cycle.
Don't advance past a red guardrail, an undispositioned `$gauntlet` finding, a dirty-tree surprise,
or an ambiguous user-facing design decision. A finding a `$trial-loop` run disposed of — as a
`follow-up-candidate`, `deferred-tracked` with an owner, or `rejected-with-evidence` — is
dispositioned; the loop finishes while such findings stand, and treating them as advancement
blockers is the reading the loop's residual blocking figure exists to remove.

> **One continuous task.** Preflight through hand-off -- or through cleanup on
> the authorized merge path -- is a single turn, and the checkpoints inside
> it -- a `$gauntlet` verdict, a green guardrail, green CI -- are not places
> to stop. A project goal hold under step 0 leaves the issue untouched.
> Otherwise finish at step 9's recorded hand-off with the branch and worktree
> in place, after an authorized merge and cleanup, or after recording the
> blocker on the issue per *On a Blocker*. As a background worker, an
> `approve` from the review loop — or any other finished run, whatever its last
> verdict — means proceed now, not wait.

**A [goal drift pause](../../references/goal-drift.md) overrides continuation.**
Apply it throughout the issue, including during design, build, review fixes,
simplification and delivery. Reconcile warnings before another dependent
action, even on a direct resume into publication, handoff or merge. Include
[campaign evidence](#goal-drift) when dispatched. Keep the decision history
alongside the other resume facts.

> **Keep the durable facts durable.** Raw phase context -- brainstorm
> transcripts, `$gauntlet` payloads, task-verification output -- is droppable once the spec,
> optional plan, and findings files hold the decisions. The resume facts are not: at
> each phase seam (design -> build -> review -> ship), write the branch name,
> `BASE_BRANCH`, guardrail commands, current step, open findings, and every
> deferral a `$trial-loop` run disposed of, somewhere durable (the plan, the
> campaign manifest, a scratch note). Keep the tally for quest-log's
> [run record](../quest-log/SKILL.md#the-run-record) there too, from the claim on,
> including the starting values of any cumulative token counters the harness
> reports for total, input, cache reads, cache writes and output. Update the tally
> as events happen. The deferrals are not open findings, so a
> resume that keeps only the open ones loses exactly the list nothing else on
> the branch records. They are the only
> recovery path if auto-compaction fires. Don't compact proactively; if the
> operator compacts, suggest focus text that keeps those facts and drops
> resolved review iterations and tool output.

Before handing a phase to another model/session, apply quest-log's
[handoff checklist and receiver checks](../quest-log/SKILL.md#model-and-session-handoffs) in the
existing private run notes or forge ledger. On resume, reconcile those facts before the next
dependent action; phase labels alone do not authorize it. Preserve the exact exclusion approval,
claim/scope binding, artifact lifecycle and cumulative budgets. Keep this continuity record
beside the strict quest-forge handoff, never as extra fields inside it. Publication recovery,
review continuation and the step-9 author handshake retain their own authority gates.

## Worker model assignment

Before dispatching a quest-owned worker, including design, scope audit, branch review or
security review delegated through another skill, apply
[shared model selection](../../references/model-selection.md) to that role and the actual
harness controls. Supply the supported model and reasoning controls explicitly where
exposed. Preserve supported explicit choices and required capability, including the strongest
available permitted final whole-branch reviewer; follow the shared default-or-unmet path
when a control is unavailable.

Record the role, capability rationale, requested settings and supported effective choice in
the existing private work notes or forge ledger before dispatch; reconcile observed settings
or unavailable observations on return. Inheritance and a requested setting are not evidence
that an explicit choice applied. Keep these controller records out of isolated reviewer
prompts; the review's existing input contract remains unchanged.

## 0. Preflight

Every start and resume, including a dispatched quest or a continuation directly
into a later phase, requires the [project goal check](../../references/project-goal.md)
before the first dependent action. Use attunement's check on entry. On a hold,
report the reason to the operator or dispatcher without parking the issue.

Run `$attunement` to learn the repo: `BASE_BRANCH`, guardrail commands,
working-tree state, gh authentication, parallel-run context. Keep discovery read-only, then
evaluate forge's [shared-tree placement policy](../forge/SKILL.md#shared-tree-placement-policy)
before composing a scope or blocker annotation body or writing other files. Retain the decision
and observations; branch/worktree creation still waits for scope and claim gate G3 below.
Until placement completes, compose required tracker annotations only in a private temporary
directory outside the checkouts, including when the policy stops this run. Defer checkout-local
notes and file writes until entering the selected checkout; a stop never permits those writes.

## 1. Scope the Issue

Run `gh issue view <issue-number> --json
title,body,state,labels,comments,parent,blockedBy,blocking` and follow linked issues, PRs, specs,
and commits. When `parent` names a native epic, read its goals,
non-goals, decomposition, and relevant upcoming open sub-issues. Treat that direction as evidence
for compatibility and sequencing, never as authority to implement sibling scope. Restate the
requirement and acceptance criteria in your own words before touching code. Apart from the
mandatory exclusion approval below, ask the user only when something is genuinely ambiguous
*and* the answer changes the design; otherwise state your assumption and proceed.

**Check an unattended start first.** When `interaction` is `unattended`, read
[non-interactive runs](../../references/non-interactive-runs.md), the contract with the caller.
Stop here, before claiming or writing anything, and report a no-op with its reason when the issue
is closed or, unless `$campaign` dispatched this run, when the contract's
[risk gate](../../references/non-interactive-runs.md#risk-gate) refuses the issue's labels.

Before claiming or changing status, reconcile any goal drift pause from the
run notes, original decisions and latest complete `WORK:TRAJECTORY`. If it
remains unresolved, report the hold to the operator or dispatcher and leave
the parked issue untouched. A re-invocation alone supplies no answer.

Before freezing the permitted surface, inspect the responsibilities affected by the criteria,
their direct callers, and shared dependencies. Bound this inquiry to the affected behavior;
do not inventory the repository. Where current ownership duplicates policy, misplaces a
responsibility, or adds avoidable indirection, identify a credible ownership change and the
caller migration or obsolete path it would require. A clean extension remains valid.
Current file layout is evidence, not external scope authority. If a public, persisted, or
security contract or an accepted decision would change, resolve its authority at SCOPE
CHECKPOINT rather than treating the move as permission.

Classify the work:

- **Trivial bugfix** -- clear acceptance criteria; no API, schema, auth,
  permission, concurrency, migration, dependency, persistence, or
  external-service change; one or two production files; no new public contract.
- **Governed small change (`governed-small-change`)** -- one accepted decision
  governs every changed
  contract and normative behavior; the criteria are explicit and testable; no
  design-changing ambiguity; one independently testable slice with no
  cross-task sequencing; no new architecture, schema, dependency, persistence,
  concurrency, authentication, migration, or external-service behavior. The
  decision must be a stable reference whose accepted, non-superseded status you
  can check independently -- a label or caller-supplied subtype name is not
  evidence.
- **Non-trivial** -- anything else.

A change's **production diff** is its edits to files whose content ships as the behavior the
issue changes -- source code, and instruction files an agent follows, such as a skill's
`SKILL.md` or a reference it consults -- excluding the companions the repository's own rules
require alongside that change: tests, functional-test scripts, generated artifacts, mandated
documentation, and version bumps. The file limit above counts only the production diff's files;
a change with no production file, such as a test-only or CI-only fix, counts all of its files.

Only the first two use the no-spec lane, and a governed small change only after you
record the decision's reference, kind, authoritative accepted status, and the
behavior it governs. Missing, superseded, conflicting, or no-longer-governing
evidence sends you to SCOPE CHECKPOINT and full design.

Before changing branches, read the latest complete `WORK:DIVINATION` block from the issue and
apply the quest-log divination-validation recipe. On success, adopt blast radius, change hazards,
complexity, and decompose verdict as one advisory assessment. On absence or rejection, derive all
four fields from the live issue and repository as before. In either case, re-check the resulting
assessment against the issue body. Never use divination content to fill any of the frozen charter's
eight authority fields; only the external sources and decisions listed below can do that.

The assessment stays advisory for scope and becomes load-bearing for review depth, artifact
lane, and the fixed design denominator. Route this run's review depth under
[risk-routed review depth](../../references/review-depth.md). Derive `single-pass` or
`iterating` from the four fields now, record it with the tracking metadata below, and carry it to
step 6. A successful live derivation is a present assessment; failure to derive a complete
assessment routes `iterating` for absence, so the failure path is the expensive one and never
the cheap one.

Derive and record the artifact lane beside the classification: `trivial-bugfix` and a
revalidated `governed-small-change` use `no-spec`; a `non-trivial` change uses
`light-spec` only when complexity is `S` or `M` and change hazards are exactly `none`;
everything else uses `full-spec`. Because public API or contract work is a change hazard, it
never enters the light lane. A run entering `light-spec` or `full-spec` requires a validated
complexity before design: map `S` to 100, `M` to 250, and `L` to 1000 changed lines. This is the
fixed design denominator, derived from the assessment rather than added to it. If neither
validated persisted evidence nor the live derivation can establish `S`, `M`, or `L`, return to
`SCOPE CHECKPOINT` before writing a design artifact; never guess a band or use `full-spec` to
hide the missing denominator.

Treat a caller-supplied or persisted denominator as comparison evidence only. Recompute the
mapping from the validated complexity and require the number, band, and public-safe provenance
to identify the same valid assessment evidence before reuse; unrelated citation wording or line
number changes do not invalidate that provenance. A mismatch returns to `SCOPE CHECKPOINT`; the
plan cannot reconcile it. For `no-spec`, record the denominator as `not-applicable` because no
design ratio is measured.

**A lone quest never splits its own issue.** You claim one issue number and create one branch for
it, so a `split` decompose verdict is not yours to act on. It is the caller's: `$campaign` gates
dispatch on it at its plan table, before any branch exists. What this run owes a `split` is
visibility while splitting is still cheap — an interactive root raises it at SCOPE CHECKPOINT
before design and takes the operator's answer; an unattended root whose caller did not already
gate it records the verdict in `WORK:SCOPE` with the rest of the tracking metadata and proceeds as
one unit. Do not read the verdict as an implied stop condition. The distance between producing it
and acting on it is a documented boundary here, not a control this skill exercises.

If any required persisted-evidence read or validation fails and the independent live
issue/repository derivation read also fails, stop before changing `status:*` or posting
`WORK:SCOPE`. Report non-adoption, name only the failed operation, and give a safe retry action.
Never include the external payload, authentication data, or private environment detail in that
response.

**Claim the issue before touching it.** Confirm the checked base is still current
before acquiring or recovering a claim. Recheck the goal if the tip moved.
A campaign supplies its pre-recorded scope token and public-safe Campaign
identity. Validate the supplied token as exactly
`q<issue-number>-<8 lowercase hex>` before any claim or issue mutation; invalid or empty
supplied tokens stop, never fall back to minting. Use the assigned token unchanged.
A standalone quest mints its own token in that same form. Resolve the producer login
(`gh api user --jq .login`; a failure is an auth failure — stop with the
`gh` error). Then acquire the claim — `<plugin root>` is the installed plugin's own
root, the directory two levels above this skill's own directory, which the harness
names when it loads the skill, and never the target repository:

```sh
"<plugin root>/skills/quest-log/assets/tracker.sh" claim-acquire --target <owner/name> \
  <issue-number> --token <scope-token> --producer <login>
```

On exit 6, read the holder payload and the issue's state/status, and apply
quest-log's liveness rule. An in-flight holder remains live regardless of age.

- Open issue, no in-flight status, holder stale after `CLAIM_GRACE` → recover:
  `claim-recover <issue-number> --token <scope-token> --producer <login>
  --older-than CLAIM_GRACE` and continue as the new owner. A closed issue is
  terminal; leave its claim for resurrection cleanup.
- Holder live, interactive root → stop. Report the holder's token,
  producer, age, and the issue's status; the human decides whether to wait
  or authorize recovery of that exact observed token. A re-invocation carrying
  that decision uses `claim-recover --force --expect-token <observed-holder-token>`.
  A changed, malformed or absent holder conflicts without deletion. Under campaign,
  unknown tokens stay foreign; campaign-owned recovery also requires the matching
  recorded worker's observed end. Ask, never assume.
- Holder live, unattended root → stop with no writes to the issue. Like the
  entry check above, this is an exception to the park protocol: the issue belongs to a live
  quest, and any label or comment write on it is the interference the
  protocol exists to prevent. Report the blocker in the completion report;
  under `$campaign`, return it to the orchestrator as a hold.

Then verify gate **G1**: `claim-verify` immediately after acquiring or
recovering, before any mutation of the issue. Gate outcomes are exhaustive:
exit 0 → held, proceed; exit 2 or 6 → claim lost: halt immediately, make no
further mutation of the issue (labels, comments, or the claim), and report —
never retry a lost claim into re-acquisition at a gate; exit 4 → the
ordinary retryable transport path. A loser at any gate reports its local
branch path if one exists; the operator disposes of it.

After G1, record any [goal drift release](#goal-drift) before changing status.
For a concurrent review stop, use step 6's status transition. Otherwise
set the issue to `status:in-progress` (ensure-create the
`status:` labels per the quest-log recipe; single-active swap). The swap is
idempotent and not exclusive, and nothing relies on it for exclusivity. If
ensure-create fails, release the claim first (`claim-release` — the quest
owns it and is abandoning the issue), then stop with the ensure-create
message rather than proceeding label-less.

## Frozen scope charter

Freeze the complete external authority before design, as a `WORK:SCOPE`
annotation on the issue. `interaction` is `interactive` when a human invoked
this run in the active turn, `unattended` only when an orchestrator or
background task explicitly says no human is reachable; nesting never changes
the root value.

Record all eight fields:

- `scope identity` -- the issue URL plus a unique annotation token;
- `outcome` -- the requested outcome;
- `completion criteria` -- each criterion and its source;
- `provenance` -- the source of every outcome, criterion, and user decision;
  under campaign, include its exact supplied public-safe `Campaign identity`;
- `exclusions` -- explicit exclusions and their owners, or explicit empty, including the
  `narrowed from issue` record below;
- `surface` -- permitted change surface and direct dependencies;
- `ambiguities` -- unresolved design-changing ambiguities, or explicit empty;
- `interaction` -- the root value above.

[Carry the goal](../../references/project-goal.md#carry-the-goal) in these fields.
Include the user's reason and the issue's contribution to the applicable epic
and project in `outcome`. Put observable proof in `completion criteria`, bind
constraints to their sources in `provenance` and keep unresolved assumptions in
`ambiguities`. Reconcile this context on resume and when re-freezing after a
split. A backlog note about a missing goal yields to the verified base.

**Disclose what the charter narrows.** Before approving exclusions, compare the issue's
stated expected behavior and acceptance criteria, and every code site its evidence cites,
against the completion criteria and surface. Record each item the charter does not carry as an
exclusion entry `narrowed from issue: <issue section>: <item> — owner: <owner>`, where the
owner is a tracker issue or named party, or `none` when nobody owns it. When nothing is
narrowed, record `narrowed from issue: none` so a reader can tell a checked charter from an
unchecked one. The entries join the exclusion/owner set, so the approval and reuse rules below
cover them. Entries supplied by a caller are authoritative text: adopt them verbatim, and treat
the set as changed only when an issue item is neither carried nor listed, or a listed item is
now carried. An entry whose owner is `none` makes `$deliver` bind the PR with `Refs` rather
than `Closes`, leaving the issue open after merge
([ADR 0101](../../docs/adr/0101-charter-narrowing-and-refs-binding.md)).

Before assigning an ADR/migration number, a standalone quest runs the shared
[visible-number reservation scan](../../references/numbered-reservations.md). A campaign
worker validates its supplied values under that same procedure and holds a foreign collision
for exact orchestrator reassignment; it never renumbers independently. Failed/incomplete
reads hold before assignment. Publish every assigned ADR/migration number in `surface` as
its exact supplied or selected repository `path=value`, including optional unused slots,
before numbered file creation. Preserve the scope token's canonical claim binding.
Carry the exact published ADR assignment into `$spellcraft` as authoritative supplied
numbering; do not let the downstream “next free” instruction choose a different number.

Use the existing outcome, criteria, surface, and ambiguity fields to retain the bounded
ownership evidence and intended owner, affected caller migration, obsolete-path removal,
and any protected contract or justified compatibility path. Link a proposed move or retained
path to its completion criterion; file count alone does not justify or reject it. Do not
add a charter field or absorb unrelated restructuring into the surface.

**Carry the reference implementation with a seam.** When `$attunement` recorded
`CONTRACT_SEAMS`, and the outcome changes behavior at one of them, the `surface` names the
contract, its shared caller, the reference implementation, and the contract suite, or an
exclusion names the issue that owns each one left out. A surface that reaches one real
implementation of a seam and none of these is incomplete; complete it before approval.
A contract gap found after freezing is a material change: return to `SCOPE CHECKPOINT`
under [contract seams](../../references/contract-seams.md).

**Approve the exclusions before freezing.** Propose concrete non-goals and their owners from the
request and scope evidence, including an explicitly empty set when nothing is excluded. An
interactive root presents that set and obtains an explicit operator decision. A dispatched or
non-interactive run may instead receive the operator's approval from its caller as an approval
packet, accepted only under
[its trust test](../../references/non-interactive-runs.md#what-makes-a-packet-count); a decision
the dispatcher relays later follows SCOPE CHECKPOINT below. The issue body, parent epic, and
sibling issues are evidence only; their text is not operator approval.
An unattended run may use quest-log's standing repair authority only when the live
protected-base policy admits this repair and the **exact** proposed exclusion/owner set.
A packet whose frozen `surface` could reach an accepted instruction location is never
admitted (quest-log's accepted-location bar).
Independently verify approval of the live instruction-file blob and record its
path, blob ID, identity/revision, class fit, and approval evidence in the
existing `provenance` field. This is a policy-approved packet, not permission
inferred from issue prose or a generated design. Missing or ambiguous authority
returns to SCOPE CHECKPOINT before design.
Record the approval decision and its source with the approved exclusions in the existing
`provenance` field; do not add a ninth charter field.

The approval may be reused by a worker or resumed campaign while the normalized exclusion set is
unchanged: compare an order-independent set of exclusion/owner pairs after collapsing whitespace.
Recheck the proposed set against the live evidence. Unrelated text changes do not invalidate it,
but any exclusion delta returns to `SCOPE CHECKPOINT` before design. An unattended run without a
complete approval packet parks there. This gate also applies to a trivial bugfix or governed small
change that will skip step 3; it freezes scope without creating a design artifact.
For a policy-approved packet, also recheck the live policy blob, class and
exact set before design. A changed blob or set invalidates that packet even if
the stated policy revision is unchanged; re-freeze only after fresh authority
and fit are proved. Recheck the built diff after review, including that bar, before
reporting that the packet still covers it.

Also retain the tracking metadata (blast radius, change hazards, complexity,
decompose verdict, routed review depth, classification, artifact lane, and `design denominator:
<100 | 250 | 1000> changed lines (<S | M | L>) — <public-safe assessment provenance>` -- or
`not-applicable (no-spec)` -- plus the decision evidence and acceptance criteria for a
`governed-small-change`) and read everything back before proceeding. The denominator is tracking
metadata beside the eight-field charter, not a ninth authority field or a new
`WORK:DIVINATION` field.

If live scope evidence materially changes after this freeze and changes the validated complexity,
return to `SCOPE CHECKPOINT` and start a new design cycle with a new scope record. Never resize
the current cycle's denominator retroactively. A plan estimate or a long design is not scope
evidence and cannot trigger re-sizing.

Keep every public annotation to the minimum its fields need: public-safe source
labels for provenance, never secrets, auth headers, host paths, hostnames, IPs,
or private detail, and never log an unsafe answer. If a value cannot be
summarized safely, do not post it -- return to SCOPE CHECKPOINT with
`WORK:SCOPE` unposted; an unattended root posts only a generic public-safe
parked notice.

Every normative guarantee traces to this charter, a later explicit user
decision, or an unavoidable consequence of a sourced criterion. The workflow
cannot authorize its own scope; more review authorizes more scrutiny, not more
scope.

### SCOPE CHECKPOINT

Check [goal drift](../../references/goal-drift.md) before applying a split
or redesign from any phase, including an answer received through a dispatcher.
Combine overlapping choices before re-freezing or starting another cycle.

Return here whenever an omission or conflict could change a charter field or a
normative guarantee. Interactive run: ask one design-selecting question at a
time, record the answer and its provenance, then freeze. A design-changing
answer after freezing ends the current design cycle -- re-freeze before a new
one. Missing, incomplete, or unresolvable fields never fall back to a spec,
ADR, plan, or other generated artifact.

**A dispatched run asks through its dispatcher.** When this run was dispatched under an
interactive root, the question goes in the worker's report to its dispatcher, and the run
writes its [run record](../quest-log/SKILL.md#the-run-record), then waits by ending its turn;
an unattended run parks as below. The answer arrives as a declared
`DECISION:` or `ANSWER:` message
([dispatch liveness](../../references/dispatch-liveness.md#probe-and-hold)); an unasked
`DECISION:` that changes a charter field is handled the same way. Until the run has read the
answer it takes no step that depends on the question — no design, no build, no write that
selects one of its options. On reading it, record the decision verbatim in the `provenance`
of the `WORK:SCOPE` this checkpoint freezes or re-freezes, before any design or build step,
and quote the same text in the next report. That pair is the readback `$campaign` checks. A
decision whose text is not public-safe goes into `WORK:SCOPE` as a public-safe summary, and
only the report carries the exact text.

An unattended root never answers a design-changing question itself: post a
public-safe `WORK:TRAJECTORY`, set `status:needs-human`, and stop before
design. Compose it with both markers and post it through the
[post-annotation recipe](../quest-log/SKILL.md#recipe-post-an-annotation), which
refuses a block missing either. If the checkpoint data is unsafe, the notice
names only the parked phase and the need for human input. Then write the
[run record](../quest-log/SKILL.md#the-run-record).

### Posting the annotation

Use the scope token assigned or minted for the claim (step 1) as the annotation token —
claim and charter share one identity. Include it in the comment and capture
the returned comment URL as the annotation's location, not its identity. Read
the comment back and verify the token and all eight fields before continuing,
then cross-check the annotation token against the claim token and run verify
gate **G2** (`claim-verify` again). Post
it even for a trivial bugfix that skips design -- `$resurrection` reads it as
the liveness signal. Compose it with both markers and post it through the
[post-annotation recipe](../quest-log/SKILL.md#recipe-post-an-annotation), which
refuses a block missing either.

## 2. Branch

Verify gate **G3**: `claim-verify` before creating the branch; a lost gate
halts per step 1's rule.

**Decide placement before mutation.** Consume preflight's `SHARED_TREE` through forge's
[shared-tree placement policy](../forge/SKILL.md#shared-tree-placement-policy) before fetching,
syncing a base, creating a branch/worktree, or writing files. Read and apply that policy only;
do not run forge's implementation or setup here. It owns the state/action decision, including
unknowns and already-isolated reuse; do not substitute a disclosure-only condition or another
shared/solo verdict. A stop takes this quest's existing blocker path.

After that gate, fetch and recheck the goal if the base moved. Only then create
`feat/<short-slug>-<issue-number>` from `origin/BASE_BRANCH` in the selected
checkout. Never work on the default branch. If
a branch for this issue already exists, ask before reusing it unless the issue
or PR explicitly names it or your dispatch prompt carries the operator's reuse
decision.

When the policy selects isolation, use forge's external placement procedure with the fetched
`origin/BASE_BRANCH` as the new branch's start point, then enter and verify that checkout before
writing. Do not switch, reset, or synchronize the source checkout's branch to create the
destination. Reuse an authorized already-isolated worktree without recursively isolating it.
Carry the dispatched file scope, assigned numbers, and ADR-index ownership into that checkout.

### Governed small change path

Immediately before taking the abbreviated path, re-resolve the governing
decision: confirm its kind, accepted and non-superseded status, governed
behavior, and fit against the live issue criteria, and confirm the work is
still one independently testable slice with no new excluded decision or
ambiguity. A failed check returns to SCOPE CHECKPOINT -- re-freeze the charter
and run step 3, without automatically reselecting the abbreviated path in that
design cycle.

On the abbreviated path the verified `WORK:SCOPE` goes straight to `$forge`
-- no new spec or plan. Forge's verification inventory in step 5 sets each
entry's first executable action: a `focused-test` entry starts with its focused
failing test; a `task-test-not-applicable` entry starts with implementation and
keeps its exact reason. Neither waits on optional design elaboration. Branch
review, simplification, guardrails, PR creation, CI, and merge handoff all
still happen.

## 3. Design

Pass the artifact lane and fixed denominator to `$spellcraft` as routing evidence outside the
charter:

artifact lane: light-spec | full-spec
design denominator: 100 | 250 | 1000 changed lines (S | M | L)
denominator provenance: <exact public-safe source recorded in WORK:SCOPE>

Then pass the frozen charter exactly as follows:

interaction: <unchanged root value>
scope identity: <external scope identity, never reviewed target>
outcome: <frozen external outcome>
completion criteria: <frozen external completion criteria>
provenance: <external source for every outcome, criterion, and user decision>
exclusions: <frozen external exclusions>
surface: <frozen permitted surface>
ambiguities: <frozen ambiguity list>

Run `$spellcraft <issue-number>`. The `light-spec` lane writes and reviews one bounded
spec, plus an ADR only when a decision meets `$spellcraft`'s ADR trigger, and writes no plan.
The `full-spec` lane writes the spec and any ADR, writes the implementation plan, then reviews
the whole design set. A `no-spec` classification skips this step. The spec, any ADR (under
`docs/adr/`), and the full lane's plan are the durable design record; brainstorm transcripts
and review payloads are droppable once they exist.

## 4. Scope Audit

Both `light-spec` and `full-spec` run this scope audit. A trivial bugfix and a verified
governed small change use `no-spec` and skip only this audit, then enter §5, Build With
Contract Evidence, including its required `$forge` invocation.

The report is per-worktree state, so keep it out of Git first. Query whether
`.agent/.gitignore` is tracked, distinguishing tracked, untracked, and
unanswerable. Never modify a tracked one. If it is untracked and absent, create
it holding `*` -- temp file in `.agent/`, exit cleanup, atomic same-directory
rename. Then verify from the worktree root that `.agent/oathbind/` is
ignored; stop if the query is unanswerable or the path is exposed.

Pick a fresh report path there and dispatch a fresh-context worker running
`$oathbind` -- never a fork, per `$trial-loop` step 1 -- with no prior verdicts,
proposed fixes, or review history in its brief. Inherited history is
non-authoritative and cannot supply scope. No parent conversation is carried into the
auditor; its own system prompt, project instructions and supplied brief still apply.

Pass the artifact lane as routing evidence outside the frozen charter:

artifact lane: light-spec | full-spec

Then pass the frozen charter and audit inputs:

interaction: <unchanged root value>
scope identity: <external scope identity, never reviewed target>
outcome: <frozen external outcome>
completion criteria: <frozen external completion criteria>
provenance: <external source for every outcome, criterion, and user decision>
exclusions: <frozen external exclusions>
surface: <frozen permitted surface>
ambiguities: <frozen ambiguity list>
reviewed artifacts: <explicit paths to every reviewed ADR and specification, plus the plan for full-spec>
base branch: <base branch for the design-artifact diff>
linked ownership: <issue, dependency, debt, and tracker evidence relevant to findings>
report path: <fresh path under the worktree's ignored .agent/oathbind directory>

Read the report before the build. It must carry one clear verdict plus
promise-to-provenance, component-to-criterion, smallest-viable-alternative,
candidate-approved-surface, and findings sections. Missing or uncertain inputs,
a missing or unclear verdict, or an absent section stops here.

### Receiving the findings

An audit finding is input, not an instruction. Split each one into its stated
concern and its proposed remedy and apply
[heed-counsel](../../references/heed-counsel.md) to each
independently, before any responsive edit. Check the concern's evidence,
whether the charter owns it, and whether this change depends on or worsens it;
check the remedy's authority, necessity, and proportionality. A valid concern
does not validate its remedy, and a substitute or derived remedy passes the
same three checks before an edit. Severity, classification, repetition,
recommendations, and review-created prose never supply scope authority.

Record exactly one disposition per finding before editing anything:
`accepted-fixed`, `rejected-with-evidence`, `deferred-tracked`, or `blocked`.

Continue on the unchanged report only when every finding is
rejected-with-evidence, or accepted-fixed because the reviewed design already
satisfies its remedy. **The design-edit round trip is gone: an accepted remedy
does not send the design back through its review and a second audit.** Every
remedy the audit can legitimately yield is a cut, a split, or a checkpoint, and
a cut cannot invalidate an audit that already approved the larger surface. So
apply an accepted cut to the design artifacts, re-run over the cut only `$spellcraft`'s
lane-specific self-review -- the light spec's charter, inventory, and cap checks, or the full
spec's fresh-eyes checklist and plan-against-spec walk -- and continue on the same report. Park a
`blocked` finding per
*On a Blocker*, and return a verified material expansion -- or any remedy that
would widen the surface -- to SCOPE CHECKPOINT rather than editing toward it. A
classification alone never changes scope. Do not rerun unchanged inputs to seek
`approve`.

Carry the report path and candidate approved surface forward as the
design-to-build checkpoint. A cut this step applied in response to a finding is
accounted for by the report that asked for it. Two things are not, and each
warrants a fresh audit on `$oathbind`'s own terms: a verified ownership change,
and a reviewed design artifact otherwise known or observed to change before the build.
On either, invalidate the report and audit again -- the workflow does not claim
to detect arbitrary out-of-band edits.

### Size question before the build

Once the design files have had their last edit, an interactive `full-spec` run compares the upper bound of
the plan's `Expected implementation size` with the stop line, 4 × the design denominator. At or below it, ask
nothing. Above it, ask at SCOPE CHECKPOINT, because `$forge` would otherwise stop a build that went as
planned ([ADR 0130](../../docs/adr/0130-operator-accepted-size-forecast.md)). Do not ask again when the latest
entry described below, read under `$forge`'s author rule, already answers for this scope, range and set of
design blobs. Show the fixed reference
with its stop line, the reviewed forecast, the measured size of what is already built or that nothing is, the
complexity and the hazards. For an existing build, include its
[progress comparison](../../references/progress-evidence.md). Offer these three options.

1. **Accept the forecast.** Forge does not ask about size while its conditions hold.
2. **Split now.** This takes the route of forge's overrun split.
3. **Build without accepting.** Forge asks if the build passes the stop line.

Record whichever answer comes by posting `WORK:SCOPE` again with the same token and one more `provenance` entry:

```text
size forecast: <accepted|not accepted|split> — <low>–<high> changed lines
  operator: "<exact words>" to option <n>, <its title> (<date>), asked under <URL of the WORK:SCOPE then in force>
  risk: complexity <S|M|L>; hazards <list or none>
  design: <path>=<blob id at HEAD>, one for each spec, plan and ADR file of the design set
```

The entry changes no other charter field and does not restart design. Only the operator's answer about this
size is an acceptance; the number of an option is enough. Approval of the scope, the exclusions, the plan
or a review is not, and neither is silence. Quote only the words that choose the option. Anything else the
operator said goes in only as SCOPE CHECKPOINT's public-safe rule allows. An unattended run does not ask.

## 5. Build With Contract Evidence

Before calling `$forge`, resolve its workspace with
`"<plugin root>/skills/forge/scripts/sdd-workspace"` — `<plugin root>` is the
installed plugin's own root, the directory two levels above this skill's own
directory, which the harness names when it loads the skill; the script ships
beside `$forge` there, not in the target repository — and set
`FORGE_LEDGER=<workspace>/progress.md`. Read the current issue number and
the frozen `WORK:SCOPE` annotation token that this quest already validated, then
set `FORGE_HANDOFF=<workspace>/quest-forge-handoff-<issue>-<scope-token>.md`.
The workspace must be a regular private mode-0700 directory; the ledger,
handoff, retained review, summary, and helper body must be regular private
mode-0600 files while this workflow owns them. Check those modes before each
retain, parse, or publication transfer; a missing, non-regular, symlinked, or
non-private path parks rather than being repaired or followed.
That pair is the ignored build-to-ship identity; do not derive it or any
`FORGE_*` value from conversation memory. A new issue or scope token gets a new
record without a global cleanup protocol. If this exact handoff already exists,
parse and validate it before doing any build work: `publication-verified`
follows its verified-resume route directly to step 9,
`publication-in-progress` requires reading step 8's linked
[exceptional recovery procedure](publication-recovery.md) before its authorization decision and otherwise
parks, and `build-complete` resumes from the parsed handoff without calling `$forge` again. A parsed `required-failed` parks under
its mode rule below. Never replace an existing same-issue, same-scope handoff.

For every new build, pass the public-safe goal context from the frozen charter
with the work unit's requirements, including both no-spec paths. Keep the
strict handoff format unchanged.

Only when `FORGE_HANDOFF` is absent, run `$forge` to implement the selected artifact lane and
require its assembled-branch integration results; do not repeat those checks solely for this
handoff. Each new publication handoff requires this forge run, including both no-spec
classifications. For a trivial bugfix, pass the `trivial-bugfix` classification and its
acceptance criteria, explicitly selecting direct Cast with no plan and no plan discovery;
an unrelated retained plan must not become this invocation's work. For `light-spec`, pass
the lane, validated complexity and hazards, and
the spec path, with no plan path. For `full-spec`, pass the plan path. In both design
lanes also pass the fixed design denominator and the charter's `interaction` value, and
route a forge overrun return as forge's overrun checkpoint directs. Give forge
the cumulative rounds so far and the outcome's rework history from the run notes.
Keep its [progress comparison](../../references/progress-evidence.md) with those
notes for branch review and relay it with any overrun proposal. For a
`governed-small-change`, pass the classification and revalidated decision
evidence (reference, kind, accepted status, governed behavior, acceptance
criteria) -- and no plan path. Require forge's ledger result to equal the
expected `FORGE_LEDGER`. Create the new handoff with `mktemp` in that directory,
mode 0600, and byte-for-byte read it back before installing it with an atomic
no-replace primitive. If the destination appears at any point, do not overwrite
it: discard the temporary file, parse the existing handoff, and take its phase
route. Its exact line-oriented format is:

```text
format: quest-forge-handoff-v1
phase: build-complete
issue: <exact issue number>
scope-token: <exact frozen WORK:SCOPE token>
repo: <exact owner/repository>
forge-mode: <required|not-required|required-failed>
forge-range: <full-base-sha>..<full-head-sha>|not-required
forge-review-or-reason: <exact path or verified reason>
forge-ledger: <exact path>
forge-result-record: <exact forge ledger line>
branch: <exact branch>
base-branch: <exact BASE_BRANCH>
guardrail: <one exact passed command>
review-summary: <ledger-directory>/quest-review-summary.md
```

Write one `guardrail:` line per command, with the preserved command text. All
values are single-line UTF-8 text without carriage return or NUL; refuse an
unrepresentable value instead of escaping or normalizing it. Before the rename,
read the temporary file back byte-for-byte. On resume, require this exact
format: each displayed scalar field occurs once, `guardrail:` occurs at least
once, no unknown or duplicate scalar field occurs, and every value is
non-empty. `build-complete` has no `pr:` or `review-comment-url:` field;
`publication-in-progress` adds exactly one `pr:`, `delivered-head-sha:`, and
`review-payload:` field; and `publication-verified` adds exactly one `pr:`,
`delivered-head-sha:`, `review-payload:`, and `review-comment-url:` field. `review-payload:` is
the exact absolute private payload path or the literal `none`. A path must be a regular,
non-symlink direct child of the physical directory containing `FORGE_LEDGER`: resolve and compare
its parent before reading content, and reject a different parent, a nested descendant, or lexical
traversal rather than normalizing it into acceptance. Both SHA fields are
full immutable object IDs, never abbreviations. Parse only this record to set
the issue, scope token, `REPO`, `FORGE_MODE`, `FORGE_RANGE`,
`FORGE_REVIEW_OR_REASON`, `FORGE_LEDGER`, `REVIEW_SUMMARY`, branch,
`BASE_BRANCH`, and guardrails; require the issue and scope token to equal the
current frozen charter, and paths, repository, branch, and base to match the
live checkout. The sole format exception is a legacy `publication-in-progress` handoff written
before ADR 0048: it may omit `review-payload:` only for the explicitly authorized recovery route,
which requires the human-supplied payload reconciliation in the
[exceptional recovery procedure](publication-recovery.md). It remains parked on every
other route. On every resume, require `forge-result-record` to be one whole,
exact line in the named ledger. In
`required` mode it must be the retained record for `forge-range` and name the
exact handoff review and ledger paths. In `not-required` mode it must be
forge's exact verified not-required record and name the exact reason and ledger
path. `required-failed` must likewise match its exact failed record. Re-read
the record and named ledger before step 6. A malformed, stale, unrelated,
missing, changed, or mismatched handoff is a shipping blocker, never a default
or reconstructed value.

Artifact checks are phase-qualified. In `build-complete`, `required` needs its
exact retained review to be regular, private mode-0600, non-empty, and readable;
`not-required` needs its exact verified reason. `publication-in-progress` parks
without a source-artifact assumption unless it takes step 8's recovery route, which revalidates
every retained input. In `publication-verified`, require the
helper's exact closing records and never a readable source artifact: a
`review-publication-disposed:` line, a `review-publication-undisposed:` line, or
both. A path named by the undisposed record may still be on disk, and an
operator who removed it does not change the check -- the records are the
evidence, so a cleaned workspace never parks a resume.

On a verified-publication resume, require `review-comment-url` to parse as
`https://github.com/<repo>/pull/<pr>#issuecomment-<id>`, with the record's
current `repo`, current `pr:`, and numeric `<id>`. Require it to equal the URL
in the exact `review-publication-verified: <URL>` ledger line after this
handoff's `forge-result-record`, then re-read its exact closing records. Their
union must own all and only the helper's former paths, each record listing its
own subset in owned order and no path appearing in both. In `required` mode
those paths are the exact retained review, `REVIEW_SUMMARY`, and one
helper-created body in the ledger directory. In `not-required` mode they are the
exact `REVIEW_SUMMARY` and that one body. An owned path may contain spaces, so
never decide membership by splitting a record on whitespace: reconstruct the
exact record text for the partition under test from the known owned paths and
compare whole lines. The generated body is the one
owned path whose name this workflow does not already hold: isolate it as the
residue of whichever closing record the partition under test assigns it to,
after removing the known owned paths and their separators, and require it to be
`<ledger-directory>/.publish-forge-review.` plus six characters. The other
record's residue must be empty. When the preserved
`review-payload:` is a path rather than `none`, that exact payload must be the final owned path in
either mode; when it is `none`, no payload path may appear. Only then skip
directly to step 9. Do not rerun `$deliver`, recreate the summary, invoke the
publication helper, or post a second `WORK:REVIEW` comment.
Before step 9, re-resolve that PR and require its repository, number, head
branch, base branch, and full `headRefOid` to equal the record's `repo`, `pr:`,
branch, `BASE_BRANCH`, and `delivered-head-sha:`. A changed or missing PR parks.
On verified resume, also select and validate the latest complete public WORK:REVIEW under the
shared evidence rule. Its exact comment URL must equal `review-comment-url:` in this handoff,
not merely identify the same scope/head. A different, invalid or unreadable latest record parks;
an older private verification line never substitutes for the current public record.
`publication-in-progress` remains parked for human reconciliation unless step 8 receives explicit
authority for one recovery attempt and every recovery predicate passes. Only `build-complete`
continues through review and shipping automatically.

After validating the actual forge result, append and read back `forge-scope-token: <scope-token>`
in its ledger only when installing the new handoff. This boundary occurs once per scope and
follows that run's exact forge result, after any preceding scope boundary. On resume verify the
existing boundary; never append it again. Current review/delivery attestations must follow it.
The helper rejects inherited rows even when an older scope used the same PR and SHA; an existing
or empty ledger alone proves no phase.

A changed authored head after `publication-verified` parks the current scope, including when a
required forge review was disposed. Never reconstruct that review or replay publication. The
operator may authorize a distinct full quest with a fresh scope/claim and explicit existing-branch
reuse; that run obtains fresh forge, branch-review and delivery evidence.

There are three forge modes:

- In `build-complete`, `required` requires a regular, non-empty, readable
  retained review and its exact ledger path. A missing, empty, unreadable, or
  non-regular review is a shipping failure, not a reason to rerun or downgrade
  the review.
- `not-required` requires the verified public-safe reason from forge and never
  invents review content.
- `required-failed` is terminal. Park the issue before step 6 or `$deliver`,
  naming the failed review and retained local evidence in the private report;
  it must never reach PR creation or publication.

## 6. Adversarial-Review the Branch

**Route the depth before dispatching anything.** Step 1 derived this run's review depth from
the divination assessment; re-derive it now against the branch diff, because the fourth
condition in [risk-routed review depth](../../references/review-depth.md) is a
security-relevance judgment and no diff existed at step 1. A diff that trips the security
triggers listed below in this step routes `iterating` whatever step 1 recorded, and so does any
other condition that has since stopped holding. Name the routed depth in the transcript, with
what moved it if it changed.

Set the issue to `status:in-review` (single-active swap), then review the branch at that depth
with the first `gauntlet`-compatible lens selected for the target shape under
[review lenses](../../references/review-lenses.md). Append the scope-audit comparison below to
the preset as target-specific context. Name the selected lens beside the routed depth in the
transcript. This broad branch review retains the existing `gauntlet` route; the Security pass
below retains the `detect-evil` route and its `security` lens.

At either depth, including on resume,
[select the authoritative scope](../quest-log/SKILL.md#recipe-select-the-authoritative-scope)
by live claim token and producer. Pass the charter unchanged, including the
original motivation in its outcome and provenance. If an earlier charter lacks
that context, use only the existing focus for a sourced, public-safe explanation.
Keep private notes and prior verdicts out. Resolve any scope conflict at SCOPE CHECKPOINT.

When the approved design selects an ownership transition, add its transition evidence to that
review focus and compare it with the actual branch diff: the approved intended owner, every
affected direct caller and migration, obsolete paths to remove, protected contracts, and each
retained compatibility path's contract and reason. A missing caller or unjustified independent
policy is an in-scope finding. A retained compatibility path is justified only when its protected
contract and reason are evidenced; a delegating public facade with an accepted contract is not a
finding merely because it remains in a separate file.

**Give the reviewer the check-edit list.** Before every reviewer dispatch in this step, each
`$trial-loop` iteration included, rebuild the file described in
[List edits to the checks](#list-edits-to-the-checks) at the current HEAD. Its path never changes, so
the focus stays the same while the file follows the fixes. Append this to the focus, with the path as
part of the one token shown. The focus is also sent ahead of the `CHARTER` label, where a bare file
path would replace the branch as the review target.

```text
check-edit-list=<path> names confirmed tests edited after confirmation, changed gate
configuration, added skip markers, and changed reviewer briefs. Read it. For each entry, judge
whether the frozen scope explains it and whether the check still catches what it caught before. An
entry is information, not a finding; a check weakened without a reason in scope is a finding on its
merits. "not computed" means unknown, not clean.
```

When a pass returns a verdict, append and read back one ledger line for the list it was given, so
that a resumed or budget-stopped run can tell. Each `<n>` is the entry count, followed by
`+not-computed` where that applies:

```text
check-edits: <full-reviewed-head-sha> confirmed tests <n>, gate configuration <n>, skip markers <n>, reviewer briefs <n>
```

**Select the repository's reviewer briefs.** Once per branch, before the first reviewer dispatch, select
at most two under [reviewer briefs](../../references/reviewer-briefs.md) and keep the record it asks for.
Briefs come from the base branch, never from this one. Give each selected brief to the first pass: as
`$trial-loop`'s `repo_briefs`, or on `single-pass` as the depth reference says. A later pass or run on this
branch gets none, except a review that was interrupted and the findings that an escalation hands over.

On `iterating`, run `$trial-loop --reviewer gauntlet --base <BASE_BRANCH> <composed focus>`. On
`single-pass`, dispatch the one `gauntlet` pass the reference specifies in a fresh-context
worker — never a fork, per `$trial-loop` step 1 — with the same `--base`
and composed focus, and give each finding its single disposition. On either route the review
block's `failure model:` line names the reviewed spec's `Failure model` section by
repo-relative path and heading — the loop's `failure_model` input — or `none` on a `no-spec`
run. Address every defensible finding and commit after each accepted fix, on either route.

**A blocking finding on a single pass escalates rather than being fixed in place.** Record the
escalation and the finding that caused it, then run the `$trial-loop` invocation above against
the same branch at its ordinary budget, starting at iteration 1 — the single pass is not one of
that run's iterations. No pass changed the target, so replace the first lens with the different
independent-review lens selected by the reference before starting the loop. From that point this
step reads exactly as it does for a run routed `iterating` at step 1. A `single-pass` review that
returns `approve` carrying only notes is a completed review, and step 8's summary records it as
`exit: none` with `iterations: 1`.

**Carry the issue's cumulative review-round figure through every run here.** Seed it with
the design phase's total where `$spellcraft` reported one, `0/0` otherwise, pass it to each
`$trial-loop` run on this branch as its `prior_rounds` — the branch review, an escalated run
after a single pass, a re-run after the security round trip, a re-run after `$dispel` — and
count each `single-pass` dispatch as one round. Report the figure the loop returns in the
transcript beside the routed depth. It is what makes the issue's whole review cost visible in
one place; per-run reports are individually accurate and sum to nothing a reader can see.

Carry the build observations and rework history into each review run. For a
`single-pass` review, show the same [progress comparison](../../references/progress-evidence.md)
as the loop, including when escalating. Use the reviewed head before any fixes.
Keep this history in the caller's notes, outside the reviewer prompt and the
strict handoff.

Carry the loop's `review pass` records the same way, as `prior_passes`. Append each one to the forge
ledger and read it back; write one for a `single-pass` dispatch too. Before any further pass on this
branch, whatever asks for it, a security scan excepted, check trigger T3 of the
[convergence checkpoint](../trial-loop/SKILL.md#convergence-checkpoint). A session without the ledger
takes the records from the latest complete `WORK:TRAJECTORY`; without either, they are lost. An
approval note is written before the pass it approves. If the branch has moved past the head that note
names, that pass may have run: such a session treats the approval as used and the records as lost.

**Route on finished-versus-blocked, which the loop states outright** — never on the
last verdict. A finished run's last verdict is `approve` when the reviewer cleared the
branch, and `needs-attention` when the only blocking findings left were ones that run
had already dispositioned as owned deferrals or rejected with evidence. Both advance
this workflow. Reading the second as blocked reports a finished branch as stuck.

Carry every deferral from any `$trial-loop` run on this branch — each entry with its owning record
path or tracker issue — into the `WORK:REVIEW` comment and the PR body, however the run ended,
`approve` included. Carry the run's follow-up-candidates table, `rejected-with-evidence` findings,
and its outstanding notes the same way, and each check-edit class that was `not computed` at the
reviewed head, with its reason but no entries. Give the kind of condition and the unit or a count,
never a path. Add to the outstanding notes each reviewer-brief state that the reference marks as
disclosed. The loop discloses each list however it ended, and a second run after a security round
trip does not erase the first run's records. Those lists are the part a reader cannot reconstruct,
and they are the only thing holding the orchestrator's own disposition judgment to account.

Step 8 publishes these lists through ADR 0028's two writable destinations: the
publication helper's payload slot puts them in the `WORK:REVIEW` comment, and step 8's
named write moment appends them to the PR body. Compose nothing here — carry the loop's
disclosure forward intact as a resume fact until step 8 writes it, because a compaction
between the last loop run and step 8 would otherwise shorten it invisibly.

Step 8's review summary records how the run ended in its own `exit:` field and
defines which value each ending writes; nothing here repeats that.

Leave the iteration budget to the loop's default of 2 — one full review pass plus
one confirming pass over the fixes — whatever the step 1 classification. Non-trivial
work does not buy extra passes here: the loop's ceiling is 3, and raising it takes
explicit human authorization the classification cannot supply. The depth routing above
chooses **whether** the loop runs, never what its budget is, and an escalated run gets
the same default 2 as any other. Review passes are the
pipeline's dominant cost — each is a fresh full-context reviewer — and past the
confirming pass they mostly re-review surface the earlier passes' own fixes added.
The budget lowers cost, not the bar: an unresolved **blocking** finding at the budget
still blocks per the loop's stop conditions, and if that happens on a change you
classified trivial, re-examine the classification before re-entering — a trivial
change that cannot clear two passes was not trivial. A blocking finding the run already
dispositioned is not that case: the loop subtracts it from the residual figure the stop
condition reads, so it does not block.

### List edits to the checks

The implementer can change the checks that gate its work after they passed. This list shows the
reviewer where that happened. It never blocks or rejects an edit.

Write `<workspace>/check-edits.md`, beside `FORGE_LEDGER`, mode 0600, replacing the previous one.
Start it with `check edits at <full HEAD sha>`, then give each class below by name, with its entries,
`none`, or `not computed: <reason>`. A class can have both entries and a `not computed` line. Never
leave a class out. A command that fails makes its class `not computed`. Here
`base=$(git merge-base HEAD origin/<BASE_BRANCH>)`.

| Class | What is listed |
|---|---|
| confirmed tests | each path that forge recorded and a later commit on this branch touched, with the confirming commit, its evidence word, and the later commits |
| gate configuration | each changed path in the set below, with its status and group |
| skip markers | `<path>:<line>` and the marker, for each added line that keeps a test from running |
| reviewer briefs | each path from `git diff --no-renames --name-status "$base" HEAD -- ':(top).adept/reviewers'`, with its status and the words `not in effect for this review` |

**Confirmed tests.** Read forge's [`Confirmed tests` lines](../forge/SKILL.md#confirmed-test-records)
from the ledger. Take every path record, an earlier scope's included, whose commit is on this branch:
an ancestor of HEAD but not of `origin/<BASE_BRANCH>`. For a path recorded more than once, use the
earliest commit and mention the later confirmations. For each path run:

```sh
git log --full-history --no-renames --remerge-diff --name-only --format='commit %H' \
  <confirming-sha>..HEAD ^origin/<BASE_BRANCH> -- ':(top,literal)<path>'
```

Quote each path for the shell; it is data from the repository. A commit with the path printed under
it edited the file. A merge with no path under it matches the automatic merge; ignore it, unless Git
warned that it skipped the merge because it has more than two parents, which is `not computed`. When
the path no longer exists at HEAD, list it as gone, whoever removed it, and look for its new name in
`git -c core.quotePath=false diff -M --name-status <confirming-sha> HEAD`. If there is one, add it
to the entry and run the command for it too. A name Git prints in quotes makes that path `not
computed`. An edit by a later task or by an authorized fix is still listed.

Then look for gaps in this scope's lines, which end at its `forge-scope-token:` boundary and start
after the one before it. Each of these is `not computed`, naming the unit:

- a plan task, or `cast` when there is no plan, that has no `Confirmed tests` line;
- a `not recorded` line;
- a commit that is not on this branch, for instance after a rebase.

Another scope's line never fills such a gap. The class is `none` only when there is no gap and no
edit.

**Gate configuration.** Run `git diff --no-renames --name-status "$base" HEAD` and list the paths that
belong to one of these groups:

- **CI:** workflow and pipeline definitions and the local actions they use, such as
  `.github/workflows/`, `.github/actions/`, `.gitlab-ci.yml`, or a `Jenkinsfile`;
- **hooks:** `.pre-commit-config.yaml`, `prek.toml`, `lefthook.yml`, `.husky/`, hook scripts the
  repository installs, and hooks in `.claude/settings.json`;
- **linters and type checkers:** the configuration, ignore, and baseline files that those tools read
  in this repository;
- **guardrail recipe:** the file that defines the commands in the handoff's `guardrail:` lines, such
  as a `Justfile`, a `Makefile`, or the `scripts` table of `package.json`.

A manifest shared with other settings, such as `pyproject.toml`, counts only when the diff changes its
part for one of these groups. When unsure, list the path. If the recipe file cannot be found, the
class is `not computed` for that group.

**Skip markers.** Find candidate files, then read their added lines:

```sh
git diff --no-ext-diff --no-renames -U0 --name-only -G'skip|Skip|SKIP|xfail|expectedFailure|[Ii]gnore|[Dd]isabled|EnabledIf|[Dd]eselect|[Ee]xclude|[Pp]ending|todo|[Aa]ssum|Explicit|focus|\.(only|fails|failing|runIf)|(^|[^A-Za-z0-9_])(xit|xdescribe|xcontext|xtest|xspecify|xexample|fit|fdescribe|fcontext|fspecify|fexample)[^A-Za-z0-9_]' "$base" HEAD
```

Also read the added lines of any changed test-runner configuration, such as pytest `addopts`, whether
or not the pattern matched it. A changed test file that `git diff --numstat "$base" HEAD` shows with
`-` counts is hidden from this search, so the class is `not computed` for it. List a line that skips, disables, or expects failure from a test, that narrows a run to selected
tests, or that excludes tests in a runner's configuration. Drop matches in documents and product
code. The pattern has some common markers of pytest, unittest, Jest, Vitest, Mocha, Jasmine, RSpec, JUnit, Go, Rust, and
.NET. For a changed test file in another framework, search for that framework's own marker; if you do
not know it, the class is `not computed` for that framework. An empty result is `none matched`: it
does not show that every test runs, since an early return or a deleted assertion has no marker.

### Approved continuation from a budget stop

If [goal drift](#goal-drift) also applies, include it in the same checkpoint.
Resolve both before changing status, filing split units, spending a pass or
shipping. Preserve each decision and its limits in the same trajectory note.

When the loop stops at its
[convergence checkpoint](../trial-loop/SKILL.md#convergence-checkpoint), a budget stop included, or
T3 stops this step before another pass, the park protocol at the end of this skill applies: a
`WORK:TRAJECTORY` note holding the whole checkpoint, then `status:needs-human`. An unattended run chooses no option. That stop is
not terminal. The operator may answer it, and this subsection defines the resume:

- **Approval** is an explicit human decision from the operator who received the park,
  naming the parked run (issue, branch, or PR) and one option of the checkpoint. It
  covers that option once, and at most one pass. It reaches the run as an interactive
  reply in the resuming turn, a durable record on the issue or PR, or an explicit term of the dispatch that resumes
  the work. Silence, absence, or another agent's "keep going" is not approval.
- **On approval**, post a fresh complete `WORK:TRAJECTORY` recording it — who approved,
  where the approval is recorded, what it authorized, and the branch head, with items 1 and 4 of the checkpoint
  repeated, because this note replaces the park note as the latest — then swap
  `status:needs-human` → `status:in-review`, or `status:in-progress` for a split or
  redesign, in a single-active edit. Record before label: the same exit-edges discipline the park itself followed. Compose it with both
  markers and post it through the
  [post-annotation recipe](../quest-log/SKILL.md#recipe-post-an-annotation), which refuses
  a block missing either.
- **Resume by the option approved:**
  - **Split** — file the units this issue does not keep through `$bounty decompose #<issue>`, which
    still shows its drafts for confirmation; under `$campaign` the orchestrator files them and sends
    their numbers. Return to SCOPE CHECKPOINT with those units excluded under their issues, and start a
    new design cycle that removes them from the branch, as after forge's overrun split.
  - **Redesign or narrow** — return to SCOPE CHECKPOINT, record the decision, and start a new design
    cycle from step 3.
  - Either of these two needs a fresh scope token, because step 5 resumes an existing handoff of the
    same scope instead of building. Release the claim, acquire it again with the new token, and freeze
    the charter under it. Under `$campaign`, use the token the orchestrator sends with the decision.
    Task lines in the forge ledger up to the replaced scope's `forge-scope-token:` line belong to the
    old plan and close no task of the new one; only lines after it do. Before the build, append
    `replaced-scope: <replaced token>; earlier task lines close no task of this plan` to the ledger,
    read it back, and tell `$forge`. The line is not a scope boundary.
  - **One more pass** — make the fixes the option named, commit them, and continue `$trial-loop` by the
    one approved iteration. If the run finishes, settle the obligations below, make no simplification
    edit, and go to step 8.
  - **Ship** — when commits follow the last reviewed one, keep them on another branch and move this
    branch back to the reviewed commit. A later commit that is already pushed, or that the change
    needs, rules this option out. Then settle the obligations below, make no simplification edit, and
    go to step 8.
  - **Park** — the issue stays parked.

  An operator may also direct shipping with a blocker outstanding, though the checkpoint does not offer
  it. That resumes like **ship**, and the budget stop stands as the run's ending.
- **Settle what the stop cut short** before step 8: the security pass above all, judged and
  dispositioned under step 6's Security-pass terms (below in this skill), recording
  `security: not triggered` where its trigger does not fire. If that yields an accepted fix that
  changes behavior, step 6's round-trip rule asks for another pass, which T3 may stop first.
- **Carry the stop's disclosure** into step 8's payload destinations: the three lists
  this step already carries (deferrals with their owning records, rejected findings,
  outstanding notes) plus the remaining-findings summary the cap bullet makes the stop
  produce. The summary describes how the last run ended. A run that finished, after one more pass
  too, writes `exit: none` with its final verdict and all its iterations. Only shipping with a blocker
  outstanding writes `exit: blocked-at-budget`. This rule governs where the entry for that value in
  [quest publication](publication.md) reads as covering every approved continuation.
- **Quote the answer** in the next report when a dispatcher relayed it.

When step 4 ran, append the audit's surface to that focus and ask the reviewer
to flag unexplained divergence -- components, contracts, files, tests, runtime
behavior, or complexity the surface does not account for. Implementation detail
inside an approved component is fine; unaccounted growth is not, and a passing
test is not authority to widen the surface. Findings from the comparison go
through the same reception gate as the audit's own.

oathbind report path: <exact readable report path>
candidate approved surface: <read and pass the report's exact candidate approved surface>

**Security pass.** When the branch diff is security-relevant, also run
`$detect-evil` and disposition its in-surface findings on the same terms -- fixed,
or owned by a tracked deferral (a deferral record where the repo keeps them,
otherwise a tracker issue filed through `$bounty`, whose recurrence gate bounds
instance growth and routes an unreachable-in-practice finding to
record-and-close rather than the open queue). Adjacent findings take the routes
defined below. Non-blocking: `needs-attention` is work to do, never a reason to
park.

Dispatch it the way `$trial-loop` dispatches its reviewer -- a fresh-context worker,
never a fork, for the reason step 1 of that skill gives -- running
`$detect-evil --json --out <path> --base <BASE_BRANCH> <security lens focus>` under
[review lenses](../../references/review-lenses.md), artifact on a scratchpad path outside the
repo tree. Keep the existing `detect-evil` route: a focus string named `security` is not a reason
to invoke `gauntlet`. Invoked bare it returns full markdown inline: a findings payload in your
context at step 6 of 9, the cost this dispatch exists to avoid. Two properties make it safe:

- **A path unique to this run** -- embed the issue number and branch name.
  `$campaign` runs up to five `$quest` subagents in parallel, and a fixed
  filename collides silently: one issue's findings dispositioned against
  another's branch. Assert the compact object's `run_id` matches the artifact's
  before acting -- the only detector.
- **Open the artifact when `findings_count > 0` *or* `suppressed_count > 0`.**
  `blocking_count` says whether the loop iterates; `findings_count` is what says
  whether there is anything to read, and an `approve` carrying notes has a non-zero
  `findings_count` with a zero `blocking_count` — those notes still need their one
  disposition, so the trigger stays on `findings_count`.
  A non-zero `suppressed_count` on `approve` means an accepted ADR silenced a
  security finding -- the one case the verdict cannot show. Record any
  suppression in `WORK:REVIEW` and the PR body whatever the verdict; the
  summary's fields are single-line and none of them holds a suppression.

**Give the scan the analyzer evidence.** Before the dispatch, write `<workspace>/analyzer-evidence.md`
beside `FORGE_LEDGER`, mode 0600, replacing the previous one, under `$detect-evil`'s
[Analyzer evidence](../detect-evil/SKILL.md#analyzer-evidence) rules at the current HEAD, with the merge
base of the `--base` ref that the scan gets. Add `analyzer-evidence=<path>` to the focus as one token,
for the reason the check-edit list gives. When the scan returns, read the analyzer record from the
artifact's `summary` whatever the counts, and append it to the ledger, each line as
`analyzer-record: <full HEAD sha> detect-evil <line>`. The record stays private.

Validate each security finding's `surface` and `trigger` and the artifact's
severity-derived counts on the same terms as `$trial-loop`; do not infer a
missing field. Rerun malformed output once, then park without dispositioning it.
The finding's `surface` is the reviewer's correctness-closure
judgment, not the oathbind candidate-approved surface. Apply `$trial-loop`'s
**diff-line check** before any route here accepts `adjacent`. A defensible adjacent
`critical` or `high` finding refutes the frozen scope and returns to SCOPE
CHECKPOINT when interactive or parks when unattended. An adjacent `medium` or
`low` finding is added to the same follow-up-candidates table carried from the
main review and does not block or trigger another pass. That public table carries
repo-relative file evidence and a public-safe source-pass reference; keep the
scratch findings path in the local run report only.

Judge security-relevance by reading the changed files, not the issue's
description of itself. The diff qualifies when it:

- changes what an untrusted actor can reach or cause -- a new or widened entry
  point (route, handler, CLI argument, env var, config key, webhook, queue
  consumer), or a change to who may call an existing one;
- touches authentication, authorization, session, or tenancy logic -- including
  an entry point added beside siblings that carry such a check;
- handles a secret, or edits CI config that does;
- parses or deserializes input it did not produce -- request bodies, uploads,
  archives, formats that construct objects while decoding;
- builds a command, query, path, URL, or template from a non-literal value;
- widens a permission grant -- workflow permissions, CI token scope, a sandbox
  or guardrail exemption;
- changes a dependency, lockfile, or pinned CI action reference;
- alters file modes, network exposure, TLS or certificate handling, or a
  security-relevant default.

When none apply, skip the pass. When you genuinely cannot tell, run it -- one
worker and a compact object, so the asymmetry favors running. Do not run it
on every diff to be safe: a pass that finds nothing on everything teaches the
operator to skim.

Run the scan **after** the `$trial-loop` fixes, so it sees the code that
ships. If closing a security finding changes behavior, re-run `$trial-loop` on
the result (its review did not cover the fix) and then run `$detect-evil` once
more: at most one `$detect-evil` -> `$trial-loop` -> `$detect-evil` round trip.
If a second round trip would be needed, do not re-enter and do not park --
carry on to step 7 and record the unresolved findings as open in
`WORK:REVIEW` and the PR body, beside the summary. The cap is a reporting
boundary, not a blocker.

Record the verdict in the review summary either way, including
`security: not triggered` when the pass did not run, so `WORK:REVIEW` says
which arms ran. `$detect-evil` is a weaker instrument than the built-in
`/security-review`, which only a human can invoke; `$return-to-town`'s hand-off
is where a human is reliably present to run it.

Before leaving review, record the actual full reviewed HEAD and append/read back
`branch-review-complete: <full-reviewed-head-sha>` in the forge ledger only after this run's
review and dispositions finish. Every authored candidate proposed for handoff needs exact-head
coverage. Any later authored commit, including a documentation note fix, invalidates coverage
for the new candidate: return to review before publication. Never update the record merely
because delivery or guardrails passed. The existing bounded base-refresh path alone may inherit
coverage under the [merge gate's evidence rule](../../references/merge-gate.md).

## 7. Simplify

Run `$dispel` on the branch diff with `analyzer-evidence=<workspace>/analyzer-evidence.md`. First write
that file as step 6's security pass does, unless it already names the current HEAD and the merge base of
`$dispel`'s scope, which can differ when the local base branch is behind. Append the analyzer
record from `$dispel`'s report to the ledger, edit or no edit, each line as
`analyzer-record: <full HEAD sha> dispel <line>`, with the HEAD that the evidence names.

If `$dispel` makes an edit, use the checks it ran for that edit and commit it;
if it makes no edit, add no check run or empty commit. The assembled-branch integration and final-candidate checks remain
obligations, not reasons to repeat them solely for this step.
Quality only -- do not reopen settled design decisions. If simplification creates any authored
commit, return to step 6 for exact-head review before shipping, including a pure rename or format.
The completed review must cover the candidate being published; guardrails alone do not advance
its recorded reviewed SHA.

## 8. Ship It

Before any step-8 delivery or publication decision or write, read the complete
[delivery and review-publication procedure](publication.md). Follow its detailed contract
in order, including `$deliver <issue-number> --claim-token <scope-token>` after the gates below.
On success it returns the verified review URL and `publication-verified` handoff for step 9.

Verify gate **G4**: `claim-verify` before running `$deliver`; a lost gate
halts per step 1's rule. Delivery also mechanically verifies before each issue-backed
push/PR write, and both publication helpers verify before their comment write.
Pass the exact claim/scope token unchanged; a prior successful gate does not replace
the write-owner checks, and a lost later gate does not erase an already-completed push.

In `build-complete`, re-read the build-to-review handoff before delivery. Only `required` and
`not-required` may proceed; `required-failed` or any unreadable required
artifact parks the quest before `$deliver`.

Also require the latest `check-edits:` line after this scope's `forge-scope-token:` boundary to name
the current HEAD, here and again before publication if delivery changed the head. If it does not,
rebuild the list. If any class has an entry or is `not computed`, return to step 6 so that a reviewer
gets it; if all are empty, append the line for this head. The counts themselves never stop a run.

### Human-authorized publication recovery

A `publication-in-progress` resume is parked by default. Before deciding whether it may
recover, read the complete [exceptional recovery procedure](publication-recovery.md).
Only explicit human authorization for that exact PR's forge-review publication can admit
its single recovery allowance; a request to finish, resume, ship, merge or run a campaign
is not that authority. Never enter recovery from `build-complete`.

#### Reconcile an existing verified publication

Read the [complete reconciliation route](publication-recovery.md#reconcile-an-existing-verified-publication)
before its dependent decision or write; it requires exact PR and comment-URL authorization.

#### Recover only when publication is absent

Read the [complete absence-only route](publication-recovery.md#recover-only-when-publication-is-absent)
before its dependent decision or write. These exclusive routes share one recovery allowance;
a failed reconciliation never falls through to publication.

## 9. Hand Off, or Merge if Authorized

Run `$return-to-town`. Its default is hand-off: it records the hand-off, tells
the user the PR is ready to merge, and stops there -- short of its "After a
merge" list. A `$campaign`-dispatched run always takes that path, so hand-off
is a terminal stop, not a step to clean up after. On that path, leave the
branch and the worktree in place for whoever merges; the reclaim is theirs.
Include every public-safe follow-up-candidate row from step 6 in the completion
report so a campaign caller can route it without rereading a private findings
artifact. Do not return its scratch path.
Carry `$deliver`'s full local run count, reasons, and observed total duration into
that report, with CI stated separately and unknown durations left unknown.

When this path is authorized to merge, apply
[the commit-bound merge gate](../../references/merge-gate.md). The reference is the complete
normative gate; the default hand-off path still stops without merging.

**Your terminal state is `MERGE-READY: #<PR> @ <HEAD_SHA>`, not "the PR is green".** You
do not merge, so parts 1–3 are what you observe and part 4 is what you write:
`$return-to-town` puts that line in the hand-off `WORK:TRAJECTORY` comment, and your
completion report quotes it. Emit it only after the review loop has terminated by approval,
a named non-blocking exit, or an approved continuation from a budget stop. A green pull
request while step 6 is still running is not ready. A parked run writes no handshake.

Cleaning up branches and worktrees belongs to the operator-authorized merge
path, where `$return-to-town` merged and its "After a merge" list applies.

## Goal drift

As a campaign worker, reconcile the supplied history with your own before
starting or resuming. Assess each repair or change of direction against that
combined history before another dependent action. Report the decision,
attempt, revision, result and any warning to the dispatcher as they change
and at handoff.

On reading a `REFRESH:` reporting a related hold, stop immediately. Report
where work stopped and any action already underway. Reconcile new evidence
before proceeding, including before publication or handoff. The refresh
itself grants no release.

Use the [pause and release rules](../../references/goal-drift.md). If a
warning remains after checking the original evidence, a worker returns the
whole question to its dispatcher. With a verified claim, park unresolved
warnings through *On a Blocker* at `status:needs-human`. Without write
authority, report the hold only. Include the public-safe evidence, warnings,
pending decision and any overlapping checkpoint in the trajectory. Keep
private details in the run notes. An unattended run selects no option.

Before resuming, verify the answer or independent refutation against each
warning. Record the evidence and bounds in the notes and, for a parked issue,
post and read back a complete replacement `WORK:TRAJECTORY` before changing
the label. Keep any remaining holds in that note and stay parked while any
applies. Follow the interrupted phase's resume rules, including step 6's
approval and status transition for a review stop. A drift pause alone spends
no review budget. Quote any relayed answer in the next report.

## On a Blocker -- Park the Issue

Reachable from any step. A named blocker is not a clean exit until the issue
records it, in this order:

1. **Post the `WORK:TRAJECTORY` note first** -- the parked phase (which step),
   the live branch and PR if either exists, guardrail status, and exactly what
   a human must decide or supply. The exit-edges rule (quest-log skill)
   requires the note before the label, so an issue never parks without a record
   of where. Compose it with both markers and post it through the
   [post-annotation recipe](../quest-log/SKILL.md#recipe-post-an-annotation), which
   refuses a block missing either -- a park note that loses its sentinel is filtered
   out by latest-complete-wins, and an older block is returned as current.
2. **Then set the label** (ensure-create it first; single-active swap):
   - **`status:blocked`** -- an external dependency: an unmerged upstream PR, an
     absent credential or service, a decision owned by someone not in this
     turn.
   - **`status:needs-human`** -- the pipeline itself cannot proceed: a guardrail
     that cannot be made green, a `$trial-loop` finding you cannot resolve or
     reject, a design question only the operator can settle. A `$trial-loop`
     convergence checkpoint and a [goal drift pause](#goal-drift) park here
     too. Include the whole checkpoint and apply each relevant resume rule.
3. **Then write the [run record](../quest-log/SKILL.md#the-run-record)**, with this park and
   what it asks for counted.

Do not count on `$resurrection` to catch an unlabeled park: its reset
requires no PR *and* no matching branch, and a parked run almost always left a
branch, so the sweep re-labels the issue to match its PR -- *in flight*, not
parked. The label is the only thing that says *parked*.

If a `$campaign` dispatched you, you still own this write -- the orchestrator
does not duplicate it. Report the blocker in your completion report too, so the
orchestrator records its manifest row and keeps draining the queue.
