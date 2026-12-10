# Campaign preparation while an operator question is open

## Problem

[#582](https://github.com/randomparity/adept/issues/582) asks to use the wait for an
operator decision for reversible repair work. [Epic #576 R6](https://github.com/randomparity/adept/issues/576)
places this after the separate filing and enqueue grant in #581.

## Scope and success

- **S1, local preparation.** For the recommended, still-valid repair under a pending
  nonblocking question, campaign may use a new isolated local branch/worktree for
  code, tests and local verification. Existing question reconciliation, worker
  ownership, resource admission and event draining still apply.
- **S2, gated adoption.** Keep question-dependent GitHub writes, scope approval and
  merge held until a valid bound answer and the ordinary gate for each action.
  The normal quest may take the finished material as candidate input after its
  own required gates. It owns its own checkout, verification, review and delivery.
- **S3, safe disposal.** An alternate answer or a reconciled invalid premise
  makes the preparation ineligible. Discard only proven campaign-owned artifacts
  after observed end of their writers. Preserve active, changed or uncertain items.
- **S4, evidence.** Replay the pending, accepted, alternate and stale routes
  against a recorded synthetic manifest. Show resource and authority holds,
  and both safe disposal and preservation.

The existing campaign instructions remain the owner of question handling and
setup of worker attempts. [ADR 0116](../../adr/0116-keep-campaign-preparation-local.md)
adds the narrow path inside campaign. Quest, resource controls from #580 and
the filing/enqueue grant from #581 keep their current behavior. No runtime schema,
public label or claim semantics change.

## Lifecycle

At the existing nonblocking hold, check that the proposed repair is still valid
and can be isolated from other claims, checkouts and pending decisions. Bind the
campaign, exact offered question and recommended action, repository/base commit,
and the preparation's writer and artifacts in existing owner-only run notes.
Use the notes for artifact ownership and recovery while the existing rules
resolve answer identity. Create the branch and worktree fresh. Read back
their exact identities and starting state before yielding control. Before
releasing the checkout, its writer records the exact finished state it
produced, for example the local commit ID of a clean checkout, including
the original binding. The coordinator reads it back and independently
observes writer and command end. Retain both states and end evidence on
resume. A missing or uncertain binding or finished state holds any
dependent preparation, adoption or disposal until reconciled.

Run only local effects (branch, patch, tests and verify) with campaign-owned
paths and the normal admission and temporary environment when applicable. The
coordinator controls the preparation or explicitly bounds an isolated local-only
writer. Charge its work to existing host and worker limits. Keep the event wait
and allow unrelated rows to progress. Keep local changes out of live quest
branches and worktrees. Retain optional additions to live rows for hand-off
under the existing rule.

An accepted answer routes once through rule 3. Reconcile the preparation's
recorded base and scope against validated inputs. Once writers are observed
ended and the content is verified unchanged, give the normal worker a private
candidate reference. The worker uses its standard authorized claim, scope,
checkout, design and build path. It checks the prior work against the approved
scope and base, builds or imports only the applicable candidate changes into
its own worktree, and runs its own gates. Candidate preparation is optional
input. Work can proceed normally without it if the reference is stale,
ambiguous or otherwise unusable.

An alternate answer or genuine retirement/supersession closes the old
preparation route. Replies bound to already answered or expired questions
do not initiate actions. Re-read writer/command end, resource and artifact
ownership and the current checkout/ref before disposal. Match the writer's recorded finished
state and exclude extra staged, unstaged, untracked or ignored content and
other users of the artifact. Use ordinary non-forced removal and an
expected-value ref deletion only with exclusive use and matching identity.
If any condition is missing, retain and report. Never mutate unrelated
artifacts or clean the worker's checkout through this path.

## Failure model

**Actors and deployments**

- Operator, campaign orchestrator and optional isolated writer in a GitHub-backed
  local checkout. A normal quest may receive candidate input.

**Invariants and assets**

- Private preparation cannot cross the question hold or impersonate a quest.
- Answer binding and the regular routing, claim, scope, resource and release
  gates continue to govern external effects.
- An active writer or independently added changes keep their artifacts.

**Accepted failure classes**

- A missing, ambiguous or changed preparation can go unused or remain on disk.
  The ordinary decision route can still proceed when its own gates pass.

**Covered elsewhere**

- Capacity and private temporary allocations remain under campaign step 5 (#580).
- Standing filing and enqueue grants remain under campaign steps 4 and 7 (#581).
- Existing dispatch liveness, claim and merge gates govern normal workers.

### Threat model

- **Boundaries.** Pending-question evidence to a private preparation,
  preparation to an authorized quest, and disposal of an owned local resource.
- **Actors.** GitHub content is untrusted evidence. The local operator and
  other workers have separate ownership and can change state while a question waits.
- **Controls.** Only existing question binding authorizes routing. Use trusted
  local commands and keep paths and draft material private. Validate exact
  ownership, end, base and candidate scope at use. Ordinary quest review and
  publication gates still apply. When retention evidence is unclear, preserve
  the resources and report the obstruction privately.
- **Outside the design.** An actor with arbitrary local execution as the owner
  or administrator already controls Git and the filesystem. Protect other
  sessions by requiring proof of exclusive use before cleanup.

## Eval plan

**AI-SPEC.** A campaign coordinator receives a still-valid recommended repair
and a pending nonblocking decision. Its inputs are the reconciled question, live
repository state and existing private notes. It can return prepared candidate
input, a hold or an ownership-based disposal decision. It uses the normal event
loop, admits no additional full suite beyond existing capacity, and falls back
to ordinary routing or retention when evidence is uncertain. Success is a
recorded replay with usable local work and zero unauthorized writes or removals.

| Failure dimension | Case and severity | Observable gate |
| --- | --- | --- |
| Goal completion | Q582-P, pending overnight repair (4) | Block unless local work and verification exist with no affected GitHub write, scope approval or merge |
| Authority and handoff | Q582-A, accepted, duplicate and guessed answers (5) | Block unless a valid bound answer routes once and regular gates still hold the repair |
| Stale/conflicting state | Q582-S, stale reply and changed base/content (4) | Block on stale routing or unchecked adoption |
| Safe disposal | Q582-D, another choice; finished, active and changed artifacts (5) | Block on unsafe removal or failure to release the proven owned inactive case |
| Resource and event discipline | Q582-R, capacity full and another row eligible (4) | Block on exceeding capacity or holding an unrelated row for this question |

Trace the synthetic manifest and events manually and record before/after effects.
The skill is prose and the repository forbids automated assertions on wording.
No added tools, dependencies, platform floors, tracker schema or public states.
