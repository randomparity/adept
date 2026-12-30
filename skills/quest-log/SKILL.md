---
name: quest-log
description: "Use when tracking GitHub issue/PR work across sessions — defines the status: label state machine, the WORK:* annotation-comment convention, and cross-issue linking so pipeline state lives on GitHub and any session can resume it. Referenced by $quest, $campaign, $deliver, $return-to-town, $sort-board, $bards-tale, $bounty, $saga, $resurrection, $warding."
---

# GitHub Tracking

Pipeline state lives on GitHub, not in the conversation: a single-active `status:` label
per issue, and structured `WORK:*` annotation comments. Any future session (or a human)
resumes for the price of one `gh` query. Conventions adapted from the ForgeDock protocol
spec (CC-BY-4.0); rewritten here, nothing copied.

## Label state machine

One `status:` label is active at a time. Every transition removes all other `status:`
values in the same `gh issue edit` call.

```
needs-triage → ready → in-progress → in-review → awaiting-merge → (issue closed)
                  ↘ blocked / needs-human   (reachable from any state)
```

| Label | Hex | Meaning |
|---|---|---|
| `status:needs-triage` | `ededed` | not yet analyzed |
| `status:ready` | `0e8a16` | triaged, eligible for work |
| `status:in-progress` | `fbca04` | a session is implementing |
| `status:in-review` | `1d76db` | adversarial review of the branch running; a PR may not be open yet |
| `status:awaiting-merge` | `5319e7` | green + mergeable with the commit-bound author handshake recorded; human just clicks merge |
| `status:blocked` | `b60205` | external dependency |
| `status:needs-human` | `d93f0b` | pipeline cannot proceed; human must diagnose |

Rules:

- **Closed = terminal, and closed-state is authoritative.** There is no `status:done`
  label. Any reader treats a *closed* issue as done regardless of a lingering `status:`
  label — GitHub closed-state wins. A closed issue may briefly still carry
  `status:awaiting-merge` after a human UI-merge until `$resurrection` strips it; that
  window is expected and harmless.
- **`awaiting-merge` ≠ `needs-human`.** The first needs zero diagnosis (human just clicks
  merge); the second means a human must investigate. Never conflate them.
- **`blocked`/`needs-human` exit edges.** A human clears them by re-running `$quest N`
  (→ `in-progress`) or re-triaging (→ `ready`). The workflow that moves an issue *into*
  `blocked`/`needs-human` first posts/updates a `WORK:TRAJECTORY` note recording the parked
  phase and the live branch/PR, so resume knows where it was. The branch/PR are the durable
  anchor a resume rediscovers. A label change or restart cannot release a
  [goal drift pause](../../references/goal-drift.md). Check its original
  evidence and [quest's resume rules](../quest/SKILL.md#goal-drift) first.
- **One writer per transition edge.** Each edge has a single owning command; different
  commands may write the same value on different edges without racing (`status:ready` is
  produced by `$sort-board`, `$bounty`, and `$resurrection` on three distinct edges).
- **Epics are outside the state machine.** Issues labeled `epic` never carry a `status:`
  label — their state derives from their sub-issues. `$sort-board`, `$campaign`
  selection, and `$resurrection` skip `epic`-labeled issues entirely.
- **Birth-blocked entry edge.** `$bounty` decompose mode may create a sub-issue directly
  in `status:blocked` with a `Blocked by #<n>` body line recording an ordering
  dependency, and `$saga`'s adoption path may move an adopted sub-issue onto the same
  edge (posting a `WORK:TRAJECTORY` note first if the adoptee was in-flight). The
  `Blocked by` line is the parked-state record in lieu of a `WORK:TRAJECTORY` note;
  `$resurrection` treats an open blocked issue carrying it as correctly held while any
  blocker is open or cannot be resolved. Exit is the canonical cleared-dependency edge
  below; explicit `$sort-board` and `$quest` remain manual fallback edges.
- **Cleared-dependency exit edge.** An open, non-epic issue carrying `status:blocked` moves
  to `status:ready` only when its body has at least one canonical `Blocked by #N`
  record and every referenced issue resolves closed. `$return-to-town` is
  the primary owner after a verified merge and closure. `$resurrection` owns the same
  repair edge behind its plan-and-confirm gate. A canonical record is case-sensitive, starts
  at the beginning of a line, and contains decimal digits after `#`. It either ends after the
  issue number or carries a non-empty explanation after the exact delimiter ` — `. Each
  blocker gets its own record. A line beginning exactly `Blocked by #` but failing that
  grammar is malformed and holds the issue blocked; other prose and every comment are
  ignored. Open, missing, malformed, or unreadable references fail closed and produce an
  actionable report. Writers prefer the bare form; readers accept both:

  ```text
  Blocked by #123
  Blocked by #123 — the schema change must land first
  ```

### Recipe: reconcile cleared dependencies

Resolve the asset path from the installed plugin package before invoking it rather than
assuming a cache directory: `<plugin root>` is the installed plugin's own root — the
directory two levels above this skill's own directory, which the harness names when it
loads the skill — so `"<plugin root>/skills/quest-log/assets/cleared-dependencies.sh"`
names the asset from any install location. Substitute it before running the command; it
is never the target repository. Invoke it directly in Bash — never zsh; the array and
regular-expression behavior is intentionally Bash-specific:

```bash
bash "<plugin root>/skills/quest-log/assets/cleared-dependencies.sh" plan <owner/name>
```

`plan` prints the repair set without writes;
`apply <owner/name>` performs the primary post-merge edge; the command's exit status is the
verdict (0 clean, 1 degraded or partial, 2 usage). Recovery passes the confirmed issue numbers
after the repository name so apply mode cannot widen the approved plan. GitHub's REST
pagination is exhaustive; do not replace it
with the bounded default of `gh issue list`. The apply path re-reads each dependent and its
blockers immediately before its single status-label edit, then verifies the result. The
state machine's one-writer-per-edge rule serializes supported workflow writers; the readback
detects a conflicting status write. A degraded read or write returns nonzero after every
dependent has been evaluated, so callers can report partial success accurately.

### Recipe: ensure-create a label (distinguish already-exists from real failure)

A workflow must not assume a `status:` label exists. Before a transition, ensure-create the
labels it writes. A bare `2>/dev/null || true` is WRONG — it masks a no-scope failure as
success. Distinguish:

```bash
ensure_label() { # name hex description
  local err
  if ! err=$(gh label create "$1" --color "$2" --description "$3" 2>&1); then
    case "$err" in
      *"already exists"*) : ;; # benign
      *) echo "cannot create label $1: $err — grant the token label-write scope, or run $sort-board to bootstrap" >&2; return 1 ;;
    esac
  fi
}
```

If ensure-create returns non-zero, the calling command stops with that message rather than
proceeding label-less.

### Gotcha: filtering issues by a `status:` label

`gh issue list --label "status:in-progress"` silently returns nothing — `gh` does not
percent-encode the colon when building the REST `labels=` param, so GitHub matches nothing.
(Single-issue `gh issue edit --add-label`/`--remove-label` with colon labels works fine;
only the *list* filter is affected.) Passing several `--label` flags is worse — GitHub ANDs
them, and an issue only ever carries one `status:` value, so the result is always empty. To
select issues by `status:` value, filter **client-side** after listing by state — the
reliable default:

```bash
gh issue list --repo "$REPO" --state open --json number,labels --limit 500 \
  --jq '.[] | select(any(.labels[].name; startswith("status:"))) | .number'
```

Or use `gh search issues --repo "$REPO" "label:status:in-progress"` (unquoted), which
resolves the colon correctly.

## Risk dimension

How expensive a change is to undo, judged from the issue at triage or birth. It gates
**unattended** work only — it says nothing about daytime eligibility, which `status:` owns.
This section is the single definition; `$sort-board` and `$bounty` assign against it and
reference it rather than restating it.

| Label | Hex | Build unattended | Merge unattended |
|---|---|---|---|
| `risk:night-safe` | `2da44e` | yes | yes |
| `risk:night-watch` | `bf8700` | yes | no by default — a standing-policy shared-code exception is defined below |
| `risk:daytime-only` | `a40e26` | no | no |

### What the boundaries gate on

Two properties, and **neither is the likelihood of being wrong** — adversarial review
carries that, and `priority:` does not carry it either. The taxonomy bounds the *cost* of
being wrong; review bounds the *chance* of it. A change that is revertible, isolated, and
test-decided takes `night-safe` however likely the implementation is to be wrong.

1. **Reversal cost** — if this is wrong, what does undoing it take?
2. **Whether correctness can be established with no human in the room.** An unattended
   action has nobody to look at it, so the actor needs a signal it can act on. Green CI is
   such a signal only where the tests decide the question; where correctness is judged by
   eye, green means the suite passed. Isolation belongs here: a cross-cutting change's
   coverage does not extend to the consumers of the contract it changes, so green CI
   cannot decide it either.

### Criteria

- **`risk:night-safe`** — *all of*: reversible by `git revert` alone; isolated, with no
  cross-cutting contract depending on the behavior being changed; and decided by automated
  tests, so green CI is positive evidence rather than the absence of a red.
- **`risk:night-watch`** — still reversible by `git revert` alone, but *any of*: touches
  shared code; changes an external contract (published API, schema, file format, an
  artifact another repo consumes); is user-visible presentation judged by eye; or has
  coverage that does not establish correctness, **including none at all**. Absent coverage
  is the ordinary new-feature case and the case where green CI means least — it must not
  fall through the rubric.
- **`risk:daytime-only`** — *any of*: a data migration or other persisted-data change;
  money, billing, or quota; deletion or retention; auth, permissions, secrets, or the
  threat model; a reversal needing more than `git revert` (deploy-order dependency, manual
  backfill, third-party state change); or an implementation that **writes external state or
  spends a credential while being built**, even when its diff reverts cleanly. That last
  clause is the only criterion aimed at the build rather than the landed change, and it is
  what keeps a test provisioning a live sandbox account out of `night-safe`.

Rules:

- **Multi-match → most restrictive. No match → the most restrictive bucket the change could
  plausibly occupy, never `night-safe`.** The failure costs are asymmetric — over-restriction
  loses a night's throughput, under-restriction ships an unattended irreversible change — so
  this is a floor, not a best guess. Both halves are needed: the criteria are prose, not a
  partition, so a multi-match rule alone leaves an unplaced change with no value at all.
- **Single-active**, with the same swap semantics as `priority:`/`status:` — every
  transition removes all other `risk:` values in the same `gh issue edit` call. A **consumer**
  that nonetheless finds more than one value takes the most restrictive present. A human can
  add a second label in the UI at any time, and a queue predicate that positively matches
  `night-safe|night-watch` would otherwise be *satisfied* by an issue carrying both
  `daytime-only` and `night-safe`.
- **Absence is a third state and never a default.** No `risk:` label means *not yet judged*,
  which is not `night-safe`. Every consumer fails closed: an unlabeled issue is never
  eligible for an unattended action, and no consumer may skip that presence check. Absence
  does **not** force `status:needs-triage` — that state governs daytime eligibility, and this
  judgment gates only unattended work. Unjudged issues are surfaced by `$sort-board`'
  report line instead.
- **Epics carry no `risk:` label**, for the same reason they carry no `status:` label — they
  are PRD holders, and their sub-issues are the workable units.
- **The three values are never served by an adopted equivalent.** They are a contract read by
  literal name: created under their exact names, or the dimension is absent.

### The human-read invariant

**No `risk:` value reaches GitHub without a human seeing it**, and a `night-safe` or
`night-watch` proposal shows the reasoning that produced it. This is stronger than "sits
behind a confirmation" — a confirmation the value does not appear in is not a read of the
value, so an assigning path whose confirmation does not display it leaves the slot
unassigned instead.

The only exception is an admitted **standing repair authority** under the rule below.
It authorizes a bounded risk assessment and its label write without a per-issue human
read; the writer still records the ordinary risk reasoning and the exact policy
provenance. Neither an issue's request for automation nor a `risk:` label grants this
exception. Without admitted authority, the human-read rule above applies unchanged.

A bare label gives the operator nothing to disagree with, and a confidently wrong
`night-safe` is typographically identical to a correct one. So a proposed `night-safe`
states which of its three conjuncts the assessment judged satisfied and on what evidence
from the issue text; a proposed `night-watch` states its evidence for reversal by
`git revert` alone and names any `daytime-only` criterion that was in contention.
`daytime-only` is exempt — it authorizes nothing, so waving one through costs a night's
throughput and nothing else.

### Standing repair authority

A repository opts in only through one `## Standing repair authority` section across its
accepted instruction locations on its protected base branch: a regular tracked file at
`AGENTS.md`, `CLAUDE.md`, or `.claude/CLAUDE.md` (ADR 0081). A symlink entry declares
nothing. The section twice in one file or in two files is a duplicate. Read the live
base version, not the repair branch or issue/PR prose. The section must state a
policy identity and revision, a bounded class of repair triggers and permitted
surfaces, how exact exclusions and owners are derived, which risk judgments it
permits, the affected-consumer proof required for shared changes, and verifiable
maintainer approval of the **exact Git blob of the file that holds it**. An approved policy
PR whose reviewed head contains that blob is one valid provenance. A mere claim
of approval in the file, an approved earlier revision with a different blob, or
the fact that an unreviewed bot commit landed on base is not proof. Verify the
approval independently; do not let the actor proposing the repair approve its
own policy. That instruction file is already the repository's instruction authority;
do not create a separate policy or approval store.

**Accepted locations are outside every policy (ADR 0082).** A repair whose diff adds,
edits, removes, or renames `AGENTS.md`, `CLAUDE.md`, or `.claude/CLAUDE.md` receives no
standing-policy admission and no policy-bound merge, whatever the policy's permitted
surfaces say; it takes the ordinary per-repair gate. Compare exact repo-relative paths in
`git diff --no-renames --name-only <base>...<head>`, which lists both sides of a rename and
mode-only changes. Before a diff exists, a packet whose frozen `surface` (a campaign row's
file scope) names or could match one of those paths is not admitted.

Record the source path, live blob ID, policy identity/revision, approval evidence,
and case-specific class/risk grounds in the existing risk rationale and, for a
quest, the existing `WORK:SCOPE` provenance.
For a policy-backed risk label write, make the rationale durable in the issue's
body at creation or a public-safe comment before a later label swap. State the
assessed value and rubric grounds, policy identity/revision, repo-relative
source path and blob ID, and approval PR/review reference; read it back before
the label write. Never publish approver usernames, private instruction text,
host paths, or credentials. This is evidence of the assessment, not a second
approval record; verify the live base policy independently on each use.
A changed file blob invalidates an old packet even when the revision text is
unchanged. A new packet against that
blob requires approval of the new blob, not just an updated blob reference.
Removal, duplication, ambiguous approval, unreadable base content, unknown
class fit, or a policy change between checkpoints falls back to the ordinary
per-repair gate; an unattended actor parks before design or merge as appropriate.
Recheck at scope freeze, before design, after review against the actual diff,
and immediately before the final commit-bound merge gate. Each recheck applies the
accepted-location bar, to the packet surface until a diff exists and to the actual diff
after. Each recheck rereads every accepted location, so a section added elsewhere is a
duplication even when the recorded blob is unchanged. A changed exclusion or owner set
requires a freshly validated exact packet, never silent reuse.

The rubric's labels stay truthful. Shared code remains `risk:night-watch` even
when its changed contract has decisive automated proof for the identified
affected consumers. A separate policy-bound merge predicate may admit that
specific repair only when the current policy permits it, the actual diff fits
the frozen packet and touches no accepted location, the affected-consumer set and
proof are complete, and no `daytime-only` or protected external-contract criterion
applies. Uncertain consumer identification or test coverage fails closed. The predicate runs
before, never instead of, the existing review and four-part commit-bound gate;
it does not relabel the repair `night-safe` or grant a blanket refactor pass.
Policy authority never waives claim ownership, review, issue-creation approval,
or the commit-bound gate.

**Executor.** Triage reasons about reversal cost before work starts; `$counterspell` is
where that reasoning runs again if the change lands bad. It reads the label — or
re-derives the assessment from these criteria when none exists, reporting rather than
writing, since the invariant above binds every writer — to choose between `git revert`
and fixing forward (ADR 0031).

## Claim protocol

A `$quest` run holds **implementation authority** over its issue as a
*claim*: a repository label named `quest-claim/<N>`, never applied to the
issue. Acquisition is `gh label create` — the server-side unique-name
constraint is the exclusive operation, so exactly one of two concurrent
claimants wins (ADR 0018 carries the probe evidence).

- **Description grammar**: `<token>;<login>;<epoch>` — the scope token
  (`[A-Za-z0-9-]{1,32}`, minted as `q<N>-<8 hex>`), the claiming account's
  login, and the claim time as UTC epoch seconds (1–11 digits, not more than
  a day in the future — the bound keeps age arithmetic inside int64 and
  defeats hand-crafted future timestamps). A description that fails
  any grammar check is a *malformed* claim: treated as foreign everywhere,
  never force-recoverable because no expected holder can be verified; clearing
  requires explicitly authorized manual `gh label delete` reconciliation.
- **Token and author binding**
  ([ADR 0131](../../docs/adr/0131-scope-authority-by-token-and-producer.md)):
  the claim token **is** the `WORK:SCOPE` annotation token. A complete
  `WORK:SCOPE` is authoritative only while its scope identity names the
  issue's live claim token **and** that claim's producer login posted it,
  because anyone can copy the token into a comment on a public issue. The
  latest block that meets both is the one; a block that misses either neither
  counts nor hides it. Such a block is not a scope charter, a reservation or
  liveness evidence, and never a reason to stop an active quest. Every
  consumer that reads `WORK:SCOPE` for authority or liveness selects it with
  [the recipe](#recipe-select-the-authoritative-scope).
  - The author check adds to the token match and never replaces it: a shared
    login does not show which run owns a claim. After another login recovers a
    claim, the former owner's blocks stop counting, and the new owner posts
    its own.
  - With no claim, or a malformed one, no block is authoritative. A complete
    block may then only be compared as history, or hold back a reset or
    cleanup. A failed claim read is not "no claim": hold.
- **Campaign attribution** (ADR0076): campaign persists each assigned scope token
  before dispatch and binds it to its worker in private manifest notes. Quest uses
  that token and names Campaign identity in WORK:SCOPE provenance. A shared login
  or public provenance does not prove ownership; unknown live tokens remain foreign.
  Campaign-owned force needs that exact holder's durable binding, harness-observed
  worker end, and an operator decision naming the expected token.
- **Liveness** (ADR 0071): a well-formed claim is *live* when the issue is open
  **and** (its age < `CLAIM_GRACE=600` seconds **or** the issue carries an
  in-flight status: `status:in-progress`, `status:in-review`,
  `status:awaiting-merge`). Otherwise it is *stale*, including every claim on a
  closed issue. In-flight claims have no age limit or refresh obligation;
  `CLAIM_TTL` no longer authorizes recovery. The grace window covers the
  acquire→status-swap gap; a claim that never reaches an in-flight status is
  recoverable once grace expires, by design. Epochs are self-asserted: the protocol assumes host
  clock skew ≤ 300 s (half the grace); a host with worse skew misjudges
  liveness — an environmental invariant, and one that breaks TLS and git
  first.
- **Operations** (tracker engine, github profile):
  `claim-acquire|claim-verify|claim-release|claim-recover|claim-list`.
  Exit class `EXIT_CONFLICT=6` reports a live foreign claim with a
  structured holder payload on stderr; `claim-verify` exits 0 held, 2
  absent, 6 foreign; `claim-recover` requires `--older-than <seconds>` or
  `--force --expect-token <observed-holder-token>` (ADR0076). Force requires a
  valid expected token before any GitHub call; expectation without force is usage
  exit 1. Only a parseable matching current holder reaches deletion. Mismatch or
  malformed holder conflicts with its holder payload; absence conflicts with
  `holder: null`, all exit 6 without delete/create. Age-only absent recovery still
  creates. GitHub read/delete is not atomic; a holder change after the guard's
  read can still be deleted. Verify gates remain required. A
  recover that loses a race to another claimant mid-sequence exits
  `EXIT_PARTIAL` with `{"stage":"create"}`; the caller re-runs
  `claim-acquire`, whose read-back then reports the winner as an ordinary
  exit-6 conflict.
- **Write edges**: `$quest` acquires, verifies, and releases;
  `claim-recover` runs under the staleness rule or explicit operator
  authorization; `$resurrection` garbage-collects claims on closed issues
  and deletes orphaned claims on issues it resets. The one-writer-per-edge
  rule extends to claim edges with exactly these writers.
- **Verify gates**: `$deliver` mechanically verifies before each issue-backed push
  and PR create/edit, and both publication helpers require `--claim-token` and verify
  before comment creation. Canonical reads and public writes select github.com; no
  acquisition/recovery is a gate fallback. Failed2/6 stops remaining writes with
  holder/path diagnostics; a completed earlier push remains a remote artifact.
  The required managed hook runs between push verification and its write, so no
  atomic guarantee follows. `$quest` also verifies immediately after acquiring (before
  any issue mutation), after the `WORK:SCOPE` readback, before branch
  creation, and before pushing. Gate outcomes are exhaustive: held →
  proceed; absent or foreign → halt with no further issue mutation;
  transport → the ordinary retryable path.

## Model and session handoffs

Use the shared [coordinator continuation paths](../../references/model-selection.md#coordinator-continuation-at-phase-boundaries)
to decide whether the current root continues, an exposed native control changes it, or an
explicitly resumed successor receives this handoff. A model choice alone transfers no ownership.

Before a phase or session handoff, read back a compact continuity record in the owning workflow's
**existing private** notes, ledger, brief or campaign manifest. The receiver reads it before the
next dependent mutation. This is a human-readable checklist, not a new schema, annotation type,
state store or authority source. Supplement strict machine-read records in their existing
private ledger/notes; do not add fields to formats such as quest's publication handoff.

Carry references to existing facts rather than transcripts:

- Repository, issue and scope identity; current phase and exact next action.
- Exact authorized outcome, criteria, exclusions/owners and approval provenance; any explicit
  branch-reuse, claim-recovery or continuation decision and its bounded scope.
- Original split and redesign decisions, repair outcomes, contradicted assumptions,
  unresolved drift warnings and evidence for each release. Carry the remaining
  bounds and observed result of any experiment so a successor cannot repeat it.
- Current owner, claim token and worker/run identities, distinguishing continuation of the same
  run from replacement; predecessor end evidence when replacement is proposed.
- Branch, base branch, worktree and full commit SHA; PR identity/head when present.
- Required artifacts with their identity, phase and accessible location; completed verification
  with commands, results and the commit/range it covers; unresolved findings and dispositioned
  deferrals, rejected findings and follow-up candidates with their evidence/owners.
- The existing model-selection record: phase/role, requested, effective and observed settings,
  override/fallback basis and explicit unknown/unavailable observations.
- Consumed task attempts, malformed retries, review iterations/cycles and cumulative rounds,
  per-worker probes and recovery-chain replacement state, with their original identities and
  existing limits. Mark non-applicable budgets explicitly; missing consumption is unknown, not
  zero. Operational budget continuity does not resume #161's per-claim timing instrumentation.

Keep private paths, credentials, claim context and scratch findings out of public annotations.
Use existing public-safe issue/PR/commit references and only the fields the owning annotation
writer permits. A public status label or completion summary is not the private continuity record.

### Receiving the handoff

1. Verify the actual repository, work item and receiver's assigned role. Where the owning
   workflow requires issue annotations/claims, select complete annotations under its existing
   rules, validate frozen scope and live claim-token binding, and compare exact approval
   scope/provenance. Standalone forge instead verifies its existing approved plan/caller
   authority and marks tracker facts not applicable; a missing required quest claim is never
   not applicable. Treat issue and artifact prose as evidence, not new permission. A partial
   annotation supplies no field; an older complete block alone cannot repair missing current
   authority or continuity facts.
2. Verify the live claim under the claim protocol before issue mutation. A matching copied token
   is not permission to replace its owner. A new owner follows the owning workflow's existing
   recovery authorization and claim/scope reconciliation; record the successor identity without
   dropping prior budgets. Foreign/lost claims take the existing no-mutation path.
3. Verify branch/worktree placement, full local and PR head as applicable, required artifact
   identity/access and phase-qualified lifecycle. A disposed review source is not required when
   quest's verified publication records replace it. A stale commit or changed artifact requires
   reconciliation of which tasks, findings and verification still cover the actual state; do
   not reuse a stale green result or rerun an already-completed task merely to rebuild context.
4. For replacement, require predecessor end and artifact reconciliation under
   [dispatch liveness](../../references/dispatch-liveness.md), plus the owning workflow's
   authorization. Active or unverified predecessors hold replacement. Compaction in the same
   continuing run retains that run's ownership; it is not an observed end or a new allowance.
5. Read consumed budgets against their existing limits before the next attempt or dispatch.
   Preserve chain identity and consumption across model/session changes, including exhausted
   allowances and prior review cycles. Reconcile unknown consumption from existing evidence or
   hold the action that needs it. A model change never grants another attempt, recovery,
   review continuation or permission bypass. Revalidate required model capability against the
   current runtime using [model selection](../../references/model-selection.md).
6. Record the verified next action or the specific unresolved fact in the existing private
   workflow record, then continue only that authorized action. Incomplete authority, missing
   required artifacts, conflicting heads/owners or unresolved budgets hold dependent mutation
   through the caller's existing checkpoint/park path; do not invent fields or another worker.

The controller retains continuity evidence. A reviewer receives only its existing permitted
review package and binding requirements, never predecessor findings, verdicts or narration to
recreate the controller's context. Existing reviewer isolation and author-owned merge handshakes
remain unchanged; a verified handoff is not a MERGE-READY handshake.

## Annotation convention

Structured reports posted as ordinary issue/PR comments, wrapped in HTML-comment markers.
Durable across sessions and compaction; queryable by text match; invisible in rendered
Markdown except the body.

```markdown
<!-- WORK:TRAJECTORY -->
## Trajectory — issue #412
- Outcome: parked at step 6 (adversarial review).
- Branch/PR: `feat/widget-412`, PR #418.
- Guardrails: `just verify` green at `a1b2c3d`.
- Needs: operator decision on the unresolved retry-budget finding.
<!-- TRAJECTORY:COMPLETE -->
```

- **Both markers are required, and the closing one is what gets dropped.** The sentinel
  distinguishes a finished annotation from a comment whose write died midway. The pair is the
  type token itself, then its text after the first colon plus `:COMPLETE` — `WORK:TRAJECTORY`
  closes with `TRAJECTORY:COMPLETE`, and `GROOM:STALE` closes with `STALE:COMPLETE`, which is why
  the opening marker is never assumed to start with `WORK:`. A writer who changes the opening line
  and forgets the closing one produces a block every reader treats as absent — worse than absent,
  in fact, because latest-complete-wins then returns the newest *earlier* complete block in its
  place, so a stale hand-off reads as current. Post through the
  [post-annotation recipe](#recipe-post-an-annotation), which refuses a block missing either.
- **Latest-complete-wins.** The *last* complete block of a given type on the issue/PR is
  authoritative; earlier same-type blocks are superseded history. Writers append a fresh
  complete block — no read-modify-delete race. For a `WORK:SCOPE` read as authority or
  liveness, the last is taken only among blocks that pass the
  [token and author binding](#claim-protocol).
- **Whole-line-anchored matching.** Markers match only as an entire line (`^<!-- WORK:TYPE
  -->$`). A fenced code block containing the string must not false-match.

| Type | Posted on | When | Content |
|---|---|---|---|
| `WORK:DIVINATION` | issue | after pre-work assessment | authenticated advisory blast radius, change hazards, complexity, and decompose verdict |
| `WORK:SCOPE` | issue | after scoping, before building | eight-field charter plus blast radius, change hazards, complexity (S/M/L), decompose verdict, classification, artifact lane, review depth, and fixed design denominator with provenance |
| `WORK:REVIEW` | PR | after PR creation | compact summary plus labelled forge-review payload |
| `WORK:TRAJECTORY` | issue | at the terminal hand-off, and before parking an issue at `blocked`/`needs-human` (exit-edges rule above) | outcome or parked phase, branch/PR #, guardrail status, what a human must decide or supply, surprises worth remembering; for a review stop, the whole [convergence checkpoint](../trial-loop/SKILL.md#convergence-checkpoint) |
| `WORK:RUN-RECORD` | issue | when a run parks, ends its turn on a question to its dispatcher or hands off, and when a campaign row ends | cumulative counts of review, operator requests, stops, parks and deferrals, one row per run ([The run record](#the-run-record)) |
| `WORK:CLOSE-NOT-PLANNED` | issue | after the campaign plan is visible, before closing a confirmed defect as not planned | evidence, trigger, likely impact, remediation/quest cost, cost/benefit rationale, and observable reconsideration condition |
| `WORK:RESCORE` | issue | before a campaign changes a deferred issue's priority label | prior and new priority, evidence citations, and the batch merge that changed the assessment |
| `GROOM:STALE` | issue | when `$warding` first marks an issue `stale`, one grace period before it closes it | how long the issue has been quiet, the date the sweep will close it, and how to keep it open |

`WORK:DIVINATION` is advisory evidence owned by `$divination`; it never freezes scope, supplies a
`WORK:SCOPE` authority field, changes `status:*`, or assigns `risk:*`. Consumers select the latest
complete block first, before applying trust or content filters. A newer invalid block therefore
forces local derivation rather than exposing an older block as current.

### `WORK:REVIEW` payload shape

An issue-backed quest writes one PR annotation through `$quest`'s publication
helper. Its existing compact review summary comes first, followed by
`## Forge whole-branch review` and the complete forge review with every line
indented four spaces. In verified `not-required` mode, that indented payload is
the helper's single `forge review: not required (<reason>)` line instead. When the
run carries `$trial-loop` exit payloads, or is a `light-spec` or `full-spec` run and so
carries the report-only `design size:` line, an unindented `## Review exit payloads`
section follows the forge review, validated against whole-line outer markers before
composition (ADR 0028). The design-size line comes first in that section, ahead of any
`$trial-loop` list. The
outer `<!-- WORK:REVIEW -->` marker and `<!-- REVIEW:COMPLETE -->` sentinel
remain unindented and occur exactly once; marker-like lines inside the forge
payload stay indented data. Whole-line-anchored matching therefore selects only
the outer annotation, never a review line that resembles a marker or summary.

The review summary carries the eleven ordered fields in
[quest publication](../quest/publication.md): the original six plus reviewed-head-sha,
forge-evidence, delivery-evidence, publication and scope-token. Original publication requires
reviewed and delivered SHAs to match, current scope binding, complete forge/delivery evidence and
the helper discriminator. Readers use the shared `assets/review-evidence.jq` parser and
`assets/review-evidence.sh` validation with complete bounded comment reads. Select the latest
complete outer review before validation; an invalid latest record never falls back to an older
one. Require its exact PR comment URL and PR-author or write/maintain/admin authority.

### The run record

`WORK:RUN-RECORD` keeps what an issue's runs cost the operator, one line per run
([ADR 0123](../../docs/adr/0123-cumulative-run-record.md)). It is telemetry: nothing routes on it,
and a problem with it never holds a park, a hand-off or a merge.

```markdown
<!-- WORK:RUN-RECORD -->
## Run record — issue #412

- run=q412-1a2b3c4d review-rounds=4 charters=1 reviewer-dispatches=6 ask-scope=0 ask-approval=0 ask-budget=1 ask-diagnosis=0 ask-publication=0 budget-stops=1 parks=1 deferrals=0 tokens=125300 uncached-input-tokens=4000 cached-input-tokens=120000 output-tokens=1300
<!-- RUN-RECORD:COMPLETE -->
```

A quest's key is its scope token. A campaign's is `campaign:` and its Campaign identity. Write the
keys in this order, separated by single spaces:

| Key | What this run counts |
|---|---|
| `review-rounds`, `charters` | the two halves of the cumulative figure in `$quest` step 6, without what an earlier token brought in |
| `reviewer-dispatches` | fresh-context reviewers started for design review, scope audit, forge's whole-branch review, branch review and the security pass, failed and malformed ones included |
| `ask-scope` | decisions requested that choose or change the work's scope or design, a `split` verdict or forge's overrun question included |
| `ask-approval` | approvals requested: exclusions, branch reuse, claim recovery, closure, or a held merge |
| `ask-budget` | questions put by a review [convergence checkpoint](../trial-loop/SKILL.md#convergence-checkpoint), a budget stop included |
| `ask-diagnosis` | parks at `status:needs-human` that fit no other `ask-` key |
| `ask-publication` | requests to authorize recovery of an interrupted publication |
| `budget-stops` | times `$trial-loop` stopped as blocked at the iteration budget; a checkpoint with nothing blocking is not one |
| `parks` | times this run set `status:blocked` or `status:needs-human` |
| `deferrals` | concerns this run gave a `deferred-tracked` disposition, each once |
| `tokens` | Total model tokens measured for this run through this write, including rework |
| `uncached-input-tokens` | Input outside cache reads, including cache writes |
| `cached-input-tokens` | Input read from cache |
| `output-tokens` | Generated tokens, including reasoning counted once |

**Values.** Each value is a whole number for that run alone, or `unknown`. Write 0 only for
something the run kept count of and that did not happen. No record on the issue, or a key a row
lacks, means unknown. A total over rows is unknown when any part of it is. Every reader, not only a
writer, takes counts only from a record posted by the reading account or by an owner, member or
collaborator, and picks the latest complete one among those.

**Token usage.** In the existing private tally, record each available counter
at the start and end of work with the issue, run key and task number when
available. On a switch or pause, close the interval. On return, start a new one.
If a cumulative counter moves from 12,000 to 15,000 on A, to 19,000 on B
and to 21,000 back on A, A used 5,000 and B used 4,000.

Prefer usage from the harness. Match overlapping work to its own worker
and request or turn IDs. [Codex](https://learn.chatgpt.com/docs/hooks)
can supply usage per attempt via `PostModelRequest`, including retries.
The [Claude Agent SDK](https://code.claude.com/docs/en/agent-sdk/cost-tracking)
can supply cumulative `modelUsage` including subagents. Use either complete
per-attempt counts or differences between readings of the same counter.
Count each worker once, omitting subtotals already included by a parent.
Campaign rows cover only coordinator work for that issue.

Use separate counts as reported. When input includes cache reads, subtract
reads to get uncached input. Add cache writes to uncached input and reasoning
to output only when the respective counter excludes them. Use the measured
total or sum the full input and output when both are known. With no cache
breakdown, keep any known total and output and leave both input fields
`unknown`. If the known parts exceed the total or the three parts together
fall short, keep the total and mark all three parts `unknown`.

An existing [ccusage session report](https://ccusage.com/guide/session-reports)
can supply counts when the exact session covers just this run or
two readings isolate it. Verify worker coverage and check for replay warnings.
Keep session IDs, paths and raw usage private. Publish only the counts.
Use `unknown` for each field with a gap, counter reset, estimate or unresolved
overlap in any interval. Never prorate a shared session or infer tokens from
rounds. Collection needs no install or extra wait.

For [progress comparisons](../../references/progress-evidence.md), the rows
and the caller's cumulative rounds can describe the same work. Use one total.
An `ask-scope` count measures questions. Count splits and redesigns from the
decisions themselves in the existing notes, outside this record.

**One request, one key.** The run in which the need arises counts it, when it asks or when it
parks for the answer. Asking again or relaying another run's question adds nothing. When a run had
to ask before it could claim the issue, the run that starts with the answer counts it. These are
not counted: a merge-ready hand-off, and a question that covers several issues, such as a
campaign's plan confirmation.

**Keeping count.** Add to the tally in the run's existing private notes when the event happens. A
resumed run continues from those notes. Without them, it continues from its own row, but only when
the issue, the pull request and the branch show nothing from this run after that row. Otherwise
each count that may have moved is `unknown`.

**Writing.** Rows hold totals, not increments, so writing twice does no harm.

1. Read the latest record and the names on the issue:

   ```bash
   gh issue view "$N" --repo "$REPO" --json number,comments --jq '
     def block($t): .body | test("(?m)^<!-- WORK:" + $t + " -->$")
       and test("(?m)^<!-- " + $t + ":COMPLETE -->$");
     ([.comments[] | select(block("RUN-RECORD"))
       | select(.viewerDidAuthor or (.authorAssociation | IN("OWNER", "MEMBER", "COLLABORATOR")))
       | .body] | last // "none"),
     "named on the issue:",
     ("\\bq\(.number)-[0-9a-f]{8}\\b" as $run
       | "[0-9A-Za-z-]{1,64}-[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}" as $campaign
       | [.comments[] | select(block("SCOPE") or block("RUN-RECORD")) | .body
           | match($run, $campaign; "g").string] | unique[])'
   ```

   Names come from anyone's blocks, so a run under another account, such as a CI bot, still shows. A
   nonzero exit is a failed read, not `none`: post nothing, because a new record would drop the other
   rows.
2. Copy every other row unchanged. Replace or add your own. Add a row with every value `unknown`
   for each name that has none. When that would leave more than 20 such rows in the record, keep or
   add the single row `run=others`, every value `unknown`, instead of the new ones: names come from
   anyone, and a comment has a size limit.
3. If nothing differs from the latest record, stop. Otherwise post through the
   [recipe below](#recipe-post-an-annotation) and read it back. After a failed post, read first, and
   retry once only if the block is absent.

Name a failed read or post in the run's report and go on. A run that lost its claim, or stopped
before claiming, writes nothing. Two writers must not overlap: `$quest` writes, through
`$return-to-town` at the hand-off, until it hands off or ends, and `$campaign` writes after that.

### Recipe: validate a divination assessment

Collect comments with an explicit GraphQL connection, requesting `first: 100`, `pageInfo {
hasNextPage endCursor }`, and each node's `id`, `author { login }`, and `body`. Pass the cursor as a
GraphQL variable, never interpolated query text. Read at most five pages. Continue only when a page
reports `hasNextPage: false`; if page five still reports true, or any page/cursor is malformed or
unreadable, reject persistence because completeness is unproven. Do not replace this with
`gh issue view --json comments`, whose projection supplies no completeness signal.

From that one complete captured sequence, select the last comment whose `.body` carries both
whole-line markers. Do not project comments to bodies before selection or perform a second metadata
read that can observe different concurrent state. The same selected object's `id` supplies the
fingerprint exclusion and `author.login` supplies the producer comparison. The complete sequence
minus that exact id supplies the fingerprint comments, so every other observed comment remains
evidence. Before changing branches, a consumer may adopt the four assessment fields only as one
unit:

1. Require an empty `git status --short --untracked-files=all` and exact issue identity.
2. Resolve the current login with `gh api user --jq .login`; require it to equal both the selected
   comment author's login and the annotation's `Producer` value. A failed identity read or author
   association without exact login equality rejects the block.
3. Recompute the issue-evidence SHA-256 from
   `{"body":string,"comments":[{"body":string,"id":string}],"labels":[string],"title":string}`.
   Sort labels bytewise and comments bytewise by `id`; remove only the selected annotation's exact
   comment id; preserve returned UTF-8 without normalization; serialize with `jq -cS` and no
   trailing newline. Require the recorded lowercase hash and producer `HEAD` to equal the current
   values. The fixed vector `{"body":"B","comments":[{"body":"C","id":"IC_1"}],
   "labels":["bug"],"title":"T"}` hashes to
   `b67232207bfca8fcd9a4bb5ddcb0b9d69ff3d182acd4bb54d4dc1781355998dd`.
4. Require each field to be followed by one or more contiguous `Evidence` lines. Accept only
   `issue:title`, `issue:body`, `issue:comment:<id>`, `tracker:issue:<owner>/<repo>#<number>`,
   `tracker:pr:<owner>/<repo>#<number>`, and `repo:<full-sha>:<path>`. Parse the repository form at
   its first two colons, so commas and later colons remain path bytes. The reference occupies the
   remainder of its line; trailing whitespace, punctuation, or commentary is malformed. Verify
   every source exists, repository paths resolve at the recorded commit, and the cited sources
   support their field.
5. Immediately before adoption, repeat the complete-or-reject issue/comment collection and the
   repository HEAD/status reads once. Require title, body, sorted labels, the complete ordered
   comment id/body sequence, latest complete selected id/body/author, HEAD, and clean status to be
   byte-for-byte unchanged from the validated observation. Any change or incomplete second read
   rejects the block; do not loop to seek a stable snapshot.

Any failed, missing, malformed, stale, or uncertain check rejects the whole block. A consumer may
apply stricter checks only by rejecting the whole block; it never partially adopts or reinterprets
fields. Rejection is an evidence gap, not a workflow blocker: follow the consumer's existing local
derivation path.

### Recipe: post an annotation

Never inline-interpolate the body into the shell; write a temp file. Never `eval` argument
tokens.

```bash
post_annotation() { # kind(issue|pr) number type bodyfile
  # type is the full token the convention names, e.g. WORK:TRAJECTORY or GROOM:STALE.
  case $3 in
    *:*) : ;;
    *) echo "post_annotation: type '$3' needs the full token, e.g. WORK:TRAJECTORY" >&2; return 1 ;;
  esac
  local open="<!-- $3 -->" close="<!-- ${3#*:}:COMPLETE -->"
  # Check the file first: grep's nonzero exit cannot distinguish "no match" from
  # "no such file", so without this the marker messages below would misreport a
  # missing body file as a malformed block.
  [ -r "$4" ] ||
    { echo "post_annotation: body file $4 is missing or unreadable" >&2; return 1; }
  # Refuse before posting. A block missing either whole-line marker reads as absent
  # to every consumer, and latest-complete-wins then hands back an older complete
  # block in its place -- a wrong answer, not a missing one.
  grep -qxF "$open" "$4" ||
    { echo "post_annotation: $4 lacks the whole-line opening marker $open" >&2; return 1; }
  grep -qxF "$close" "$4" ||
    { echo "post_annotation: $4 lacks the whole-line closing sentinel $close" >&2; return 1; }
  gh "$1" comment "$2" --body-file "$4"
}
```

After posting a `WORK:SCOPE`, run the [check in the scope recipe](#recipe-select-the-authoritative-scope)
against the new comment.

### Recipe: read the latest complete annotation of a type

```bash
gh issue view "$N" --json comments \
  --jq '[.comments[].body | select(test("(?m)^<!-- WORK:TRAJECTORY -->$") and test("(?m)^<!-- TRAJECTORY:COMPLETE -->$"))] | last'
```

Swap `issue`→`pr` and the type name as needed. `last` implements latest-complete-wins. This read
checks no author, so use it only where the block carries no authority; for a `WORK:SCOPE` that does,
use the next recipe.

### Recipe: select the authoritative scope

Run it in Bash. Take the token and the producer login from the issue's row in `claim-list`, never from
a comment.

```bash name=read-scope
read_scope() { # owner/repo issue token producer-login
  local pages
  pages=$(gh api "repos/$1/issues/$2/comments?per_page=100" --paginate --slurp) || return 1
  jq --arg token "$3" --arg login "$4" '
    [.[][]
      | select((.user.login // empty | ascii_downcase) == ($login | ascii_downcase))
      | (.body | gsub("\r"; "")) as $text
      | ($text | split("\n")) as $lines
      # The marker opens the comment, so a block quoted further down never counts.
      | select(first($lines[] | select(test("[^ \t]"))) == "<!-- WORK:SCOPE -->")
      | select($lines | index("<!-- SCOPE:COMPLETE -->"))
      # A field that wraps continues on indented lines; join them before reading the token.
      | ($text | gsub("\n[ \t]+(?![-*+ \t])"; " ") | split("\n")) as $fields
      | select(any($fields[]; test("^[^a-z0-9]*scope identity\\b"; "i")
          and ([scan("[0-9A-Za-z-]+")] | index($token))))
      | {url: .html_url, created_at, body}]
    | last' <<<"$pages"
}
```

It prints the block's `url`, `created_at` and `body`. It looks for the token only on the scope
identity line and the indented lines that continue it. `null` with exit 0 means that the issue has
no authoritative scope.

After posting a scope, run it and compare `url` with the new comment. `null` or another URL means
that no reader can use the new block: post it again, with the opening marker as the first line and
the token on the scope identity line.

A nonzero exit is a failed read, which says nothing about the scope: hold and retry, and do not
treat it as `null`. The REST API is deliberate: there a bot's login ends in `[bot]`, so it cannot
equal a user's.

### Recipe: read a label's application time (staleness)

`gh issue view --json` carries no label timestamp. Use the REST timeline:

```bash
gh api "repos/$OWNER/$REPO/issues/$N/timeline" --paginate \
  --jq '[.[] | select(.event=="labeled" and .label.name=="status:in-progress")] | last | .created_at'
```

Empty result = **stale-unknown**: do not act on age; surface for a human.

## Cross-issue linking

- **PR → issue:** `Closes #N` in the PR body. On a non-default base branch (no auto-close),
  the merging command closes the issue explicitly. A `$quest` PR whose charter narrowed the
  issue with an unowned entry ends instead with a whole line `Refs #N` and carries no closing
  keyword, so its merge does not close the issue (`$deliver` chooses;
  [ADR 0101](../../docs/adr/0101-charter-narrowing-and-refs-binding.md)).
- **Binding:** a PR binds issue N when its `closingIssuesReferences` names N in the same
  repository, or when that list is empty and its body's whole-line `Refs #<n>` trailers name
  exactly N. `pr_issue_binding($issue; $repo)` in `assets/review-evidence.jq` is the one
  implementation, returning `closes`, `refs` or `none`; the delivery, publication, hand-off and
  merge helpers all call it. To check a PR by hand:

  ```bash
  gh pr view "$PR" --repo "$REPO" --json closingIssuesReferences,body |
    jq -r -L "<plugin root>/skills/quest-log/assets" --argjson issue "$N" --arg repo "$REPO" \
      'include "review-evidence"; pr_issue_binding($issue; $repo)'
  ```
- **After a `Refs`-bound merge** the issue stays open and nothing closes it. Post a
  `WORK:TRAJECTORY` naming the merged PR and its unowned narrowed entries (or the missing
  narrowing record), then set `status:needs-human`. The merging skill writes it when a skill
  merges; after a human merge, the next `$return-to-town` reconciliation or `$resurrection`
  pass does. Dependents stay blocked until an owner closes or re-scopes the issue; once an owner
  decides, re-running `$quest N` is the route to the remaining entries. If the issue is closed
  anyway — a closing keyword reached the base in a commit message — reopen it, post the same
  `WORK:TRAJECTORY` saying it closed despite the `Refs` binding and naming any dependents the
  close may already have released, then set `status:needs-human`.
- **Decomposition:** native GitHub sub-issues, not comment-emulated parent/child links.
  File a new child directly with `gh issue create --parent <N>` (needs `gh` ≥ 2.94.0, which
  added sub-issue/hierarchy support). On older `gh`, or to link a pre-existing issue, use
  `gh api repos/<owner>/<name>/issues/<N>/sub_issues` or the `sub_issue_write` MCP tool.
  Keep a human-readable `Part of #N` line in the sub-issue body as a courtesy; the native
  link is the source of truth.
