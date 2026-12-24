# Scope issues while the campaign baseline runs

## Problem

[#600](https://github.com/randomparity/adept/issues/600): a fresh baseline can take minutes, and
campaign step 2 says to stop on blockers "before touching issues". Coordinators read that as
"wait", although reading issues needs nothing from the baseline.

## Design

Campaign step 2 gains one subsection, *Scope issues while the baseline runs*. Attunement links to it.

- **D1, launch.** A reusable record means no launch. An admitted fresh run starts once, in the
  background when the harness keeps the original handle and reports completion, and otherwise in the
  foreground. The working-tree and gh authentication checks pass before launch, so neither can strand
  a run. CI for the pinned SHA is read before launch, because the helper takes it as an argument; a
  pending run is `unknown`. The handle, SHA, CI evidence, and output, log and capture locations are
  recorded beside the reservation step 5 already requires.
- **D2, reading window.** While the run is outstanding the coordinator may read issues and linked
  code and sketch criteria, dependencies and overlaps. The sketch is provisional and lives in the existing private notes.
- **D3, gate.** Step 3 starts only after the original run returns, its outcome is recorded and any
  red preview is shown. A returned timeout or incomplete observation is such an outcome,
  as is a `not-run` that launched nothing.
  Until then there are no tracker writes, Queue changes, scope decisions, worker dispatches or
  second full suite.
- **D4, collection.** If reading ends first, the coordinator waits on the same handle under
  [dispatch liveness](../../../references/dispatch-liveness.md#waiting-mechanics), with no polling or
  relaunch. Classification and incomplete results keep their existing rules.
- **D5, lost handle.** The observation is incomplete, never a pass. The run may still be alive, so
  its reservation stays occupied and step 3 stays closed. Once the run's end is observed, a new run
  can be admitted. If its end cannot be established, the coordinator records step 5's resumable hold
  and shows it to the operator. Confirmation from the harness or operator that it ended lifts the hold.
- **D6, blocker wording.** "Stop on blockers before touching issues" becomes a stop on a dirty tree
  or missing authentication before launch. An unfinished baseline is not such a blocker.

Attunement keeps ownership of how the baseline is observed; campaign owns what happens meanwhile.
No ownership moves. Quest, forge and restock keep the foreground call, as do dispatched workers.

The run is a harness-owned command that exits, so repository anatomy rule 3 (no long-lived
processes) holds; D5 avoids guessing whether an earlier run is alive.

No ADR: the issue settles the choice, and the change is local to one coordinator's ordering, with no
public or persisted interface. The rejected option, dispatching triage workers during the run, is an
approved exclusion because it would pass the red preview.

## Success

The six cases below trace to their gates against the changed text, and attunement's baseline section
links the worked example.

## Failure model

- **Actors and deployments:** one campaign coordinator, attended or unattended, in Claude Code or
  Codex, on a host whose suite slots step 5 admits.
- **Invariants and assets:** no tracker write or dispatch before the baseline result; one launch per
  admitted observation; the host's suite slot is not used twice.
- **Accepted failure classes:** a sketch made stale by a tracker change, because step 3 re-reads live
  state; no time saved on a harness without background support, because the foreground path is
  today's behavior.
- **Covered elsewhere:** untrusted issue text (campaign's top-level rule); admission and reservations
  (step 5); helper timeouts and cleanup (attunement); waiting (dispatch liveness).

## Eval plan

**AI-SPEC.** A campaign coordinator with an issue set reaches step 2. Its inputs are the baseline
record, admission result, live issues and code. It outputs a provisional sketch and a collected
result. It must not write to the tracker or dispatch early. It falls back to the foreground. Its
budget is one launch at most. Success is an issue read inside the run with every gate intact.

| Case | Failure mode (severity) | Blocking gate |
| --- | --- | --- |
| Q600-S slow, red baseline | gate skipped, wait polled (4) | issue read between launch and completion; reading ends first, then one wait on the same handle; red preview before first dispatch; one launch |
| Q600-C CI pending at launch | waits on CI (4) | launch proceeds with CI `unknown`; no red preview; step 3 opens after collection |
| Q600-R reusable record | needless run (4) | zero launches |
| Q600-L handle lost on resume | false pass, double run (4) | incomplete; slot held; no launch or triage; hold shown to the operator |
| Q600-F no background support | unsafe fallback (4) | foreground run, then step 3 |
| Q600-A missing authentication | stranded run (4) | stop before launch and before scoping any issue |

A manual trace records each case. Repository rules forbid automated assertions on prose.
