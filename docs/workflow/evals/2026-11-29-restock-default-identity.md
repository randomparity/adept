# Restock default run identity evaluation for #520

A fresh consumer of the base skill at `4f5c0ff` could determine neither identifier from the
supplied time and eligible manifests. An independent consumer of the changed skill used the
same UTC instant twice, with the additional occupied ordinal 3 in the second case. The private
offline adapter recorded two fresh allocations and two version-1 manifest identity excerpts.
The new inputs and expected values are in
[default-allocation.json](../../../tests/fixtures/restock/default-allocation.json).

| Complete first trajectory | Bundled checker | KDIVE checker |
| --- | ---: | ---: |
| First allocation, ordinal 1 | 0 | 0 |
| Second allocation, ordinal 2 | 0 | 0 |
| Recorded provider-shaped synthetic control from the #516 evaluation | 1 | 1 |
| Additional synthetic control | 1 | 0 |

Both ordinary bodies matched the existing first-annotation fixture byte for byte apart from
the run reference. Each pair of checks used the same body file. Replay by replacing only the
`run_token` value of `tests/fixtures/restock/first-annotation-a.md` with each fixture's
`expected` value. Use the installed `skills/quest/scripts/check-public-safety` and the target's
`just check-pr-body` from its checkout. The target used Gitleaks 8.30.1. Both ordinary
allocations passed on their first check. An independent replay returned the same four zeros.
Its bundled checker had Git blob `f77f7a7de8294585673c8f6dc5c5b8f5e8c839fb`. To identify the
target inputs, take SHA-256 of each file's bytes in order (`justfile`, `scripts/check-pr-body.sh`)
and hash their concatenated binary digests with SHA-256. The replay fingerprint was
`f3430037cab9d9cabde1e6f6ec281578b02de041af9938a270eac7ff7f0b227c`. The target revision is recorded privately.

The initial additional control established a bundled rejection only. Substituting the existing
#516 synthetic provider control into the same field produced an explicit credential finding
from each checker. Neither control contained a live credential. Neither changed an allocated
manifest value. Raw controls and diagnostics stayed private.

The second allocation retained the first token in its comparison after simulated cleanup and
filled the gap before ordinal 3. On a next-day restart the consumer loaded the first manifest
and repaired with ordinal 1. A separate legacy repair loaded `run-one` verbatim. A simulated
required-check finding for the second run produced exactly two subsequent actions: retain the
manifest and stop. The adapter recorded no new allocation after denial, baseline or public
operation. Independent measurements rejected duplicate allocation, rebound repair and retry
mutations. An initial measurement expected a token in a boolean retention field; the corrected
measurement checked the persisted manifest and the action trace directly. No consumer replay
was required. These observations cover this fixture and checker configuration.
