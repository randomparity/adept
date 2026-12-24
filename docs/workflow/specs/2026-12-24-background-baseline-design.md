# Scope issues while the campaign baseline runs

## Problem

[#600](https://github.com/randomparity/adept/issues/600): a fresh baseline can take minutes, and
campaign step 2 says to stop on blockers "before touching issues". Coordinators read that as
"wait", although reading issues needs nothing from the baseline.

## Design

Campaign step 2 gains one subsection, *Scope issues while the baseline runs*. Attunement links to it.

- **D1, launch.** A reusable record means no launch. An admitted fresh run starts once, in the
  background when the harness keeps the original handle and reports completion, and otherwise in the
  foreground. The handle is recorded beside the reservation step 5 already requires. CI for the
  pinned SHA is read before launch, because the helper takes it as an argument; a pending run is
  `unknown`.
- **D2, reading window.** Attunement's other checks, gh authentication included, finish before the
  first issue read. The coordinator may then read issues and linked code and sketch criteria,
  dependencies and overlaps. The sketch is provisional and lives in the existing private notes.
- **D3, gate.** Step 3 starts only after the original run's result is collected and any red preview
  is shown. Until then there are no tracker writes, Queue changes, scope decisions, worker dispatches
  or second full suite.
- **D4, collection.** If reading ends first, the coordinator waits on the same handle under
  [dispatch liveness](../../../references/dispatch-liveness.md#waiting-mechanics), with no polling or
  relaunch. Classification and incomplete results keep their existing rules.
- **D5, lost handle.** The observation is incomplete, never a pass. The run may still be alive, so
  its reservation stays occupied until step 5 reconciles it. Only then can a new run be admitted.
- **D6, blocker wording.** "Stop on blockers before touching issues" becomes a stop on a dirty tree
  or missing authentication before reading issues. An unfinished baseline is not such a blocker.

Attunement keeps ownership of how the baseline is observed; campaign owns what happens meanwhile.
No ownership moves. Quest, forge and restock keep the foreground call, as do dispatched workers.

The run is a harness-owned command that exits, so repository anatomy rule 3 (no long-lived
processes) holds; D5 avoids guessing whether an earlier run is alive.

No ADR: the issue settles the choice, and the change is local to one coordinator's ordering, with no
public or persisted interface. The rejected option, dispatching triage workers during the run, is an
approved exclusion because it would pass the red preview.

## Success

Q600-S and Q600-R below trace to their stated gates against the changed text, and a reader can find
the worked example from attunement's baseline section.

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
| Q600-S slow, red baseline | gate skipped (4) | issue read between launch and completion; red preview before first dispatch; one launch |
| Q600-R reusable record | needless run (4) | zero launches |
| Q600-L handle lost on resume | false pass, double run (4) | incomplete, slot still held, no launch until reconciled |
| Q600-F no background support, or missing auth | unsafe fallback (4) | foreground run, or stop before the first issue read |

A manual trace records each case. Repository rules forbid automated assertions on prose.
