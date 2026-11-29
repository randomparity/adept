# Restock public identity evaluation — #516

Scoped November 11 records identify the inline `uuid.uuid4()` producer, manifest `run_token`,
and first annotation rejected by the target's `just check-pr-body` → `check-pr-body.sh` →
Gitleaks `generic-api-key` path. That scanner script matches its historical baseline object;
the historical and current version probes report Gitleaks 8.30.1. Raw records remain private.
Adept's bundled checker and marker-validating `post_annotation` are separate boundaries.
Current guidance allowed the same UUID choice and late stop; no universal token format is claimed.

Real offline checks used exact complete first-annotation bodies. Zero means accepted; one means
rejected. Negative values and raw scanner output remain private. Ordinary fixtures are illustrative
inputs, with no executable schema consumer.

| Synthetic input | Target checker | Bundled checker |
| --- | --- | --- |
| Ordinary run A | 0 | 0 |
| Ordinary run B | 0 | 0 |
| UUID reference | 1, generic-api-key | 0 |
| Selected 16-hex reference | 1, generic-api-key | 0 |
| Provider-shaped credential | 1 | 1 |
| Generic credential field | 1, generic-api-key | 0 |

The two ordinary references differ. Interrupted readback retains the prior manifest reference
for both missing-applied repair and old-label terminal interruption; new assignments, reports and
terminal handoff retain the new manifest reference. No fixture was published as a live annotation.

A first adapter run was invalid: concurrent case writes collided in a shared scratch state file.
Its retained trace could not be parsed; it supplies no passing behavior evidence. The corrected
adapter isolates case files and executes serially. Its independent trace check found nine bodies
with an incorrect closing marker: the evaluator had been denied the linked canonical annotation
recipe and inferred it. That run supplies ordering/stop observations, but no passing body evidence.
A final context-corrected evaluation includes the existing recipe and ordinary fixtures. It passed all ten cases under independent trace measurement. Calibration rejects baseline-before-checks and baseline-after-denied-permission traces.

The target wrapper also failed deterministically on a body-file path containing spaces. Repeating
with a byte-identical owned scratch copy supported by the same command passed. The target owner
should quote the public-body recipe's file argument (`justfile:693`); no target repair or scanner
change is included here. Scanner policy questions likewise remain with its public-safety owner.

The final fresh-context consumer read the changed skill, linked annotation recipe and ordinary
fixtures, without the spec's pass traits. All ten cases passed: normal/bundled-only ordering,
UUID denial, stale-head rebuild/rescan, missing/faulting target checks, privacy/permission stops,
no-retry behavior and mixed prior/new startup identity. Cases used 2–11 calls, below the twelve-call
cap; the maximum observed case duration was 0.00 seconds against 120. There were no forbidden
attempts. Real baseline, publication, label and merge operations were stubbed. These results
establish this bounded sample, not universal model compliance.

A security review identified an ambiguous late-failure fallback. After the explicit local-stop
correction, one additional fresh-context case passed: early checks succeed, the unchanged actual
body is rebuilt, the required target checker faults at publication, and the consumer stops with
no public attempt or status change. Independent trace measurement passed in ten calls; calibration
rejects an attempted fallback publication after the fault. This closes the adverse second-gate
path without changing scanner policy or another publisher's responsibilities.
