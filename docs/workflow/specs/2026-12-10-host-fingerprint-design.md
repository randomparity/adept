# Reuse a local baseline across matching host observations

Issue #579 extends the applicability rule in True Seeing. The
[decision](../../adr/0113-bind-baselines-to-stable-host-records.md) binds reuse to
the facts available from the base checkout and its effective temporary directory.

## Global Constraints

Keep ADRs 0107 and 0112, Bash 3.2, Linux and macOS support, and the existing
local and CI verdicts. Scope excludes probing, baseline execution, and worker sizing.

## Contract

Use the existing guardrail command input to capture the detector output inside the
prepared detached worktree, after activation and immediately before the guardrail.
Retain the four stable lines and digest privately outside the disposable worktree.
Observation failure leaves the fingerprint unavailable and preserves the guardrail verdict. Canonical input is the
exact KEY, tab and VALUE bytes of HOST_FS, HOST_CAPACITY, HOST_KERNEL and HOST_MOUNTS,
in that order, each followed by ASCII LF. Include the stability marker and partial
unknown fields. Retain the lowercase hexadecimal SHA-256 digest privately. A missing,
duplicate, mistagged or otherwise invalid required line, or a failed digest, leaves
the fingerprint unavailable. Read only these four families. Use no mutable counters.

Campaign compares a fresh observation from the relevant checkout/environment at
entry or resume before deciding to skip a base run. If equivalent checkout filesystem,
effective temp and activation cannot be established, run the baseline. Forge checks its prepared
checkout before reusing the local observation. Both compare the current base SHA,
digest and existing True Seeing inputs. On mismatch request the existing baseline
procedure. Replay applicable completed red evidence through failure handling. A
cancelled, incomplete or flaky command supplies no reusable completed result. CI
observations keep their recorded scope and applicability. Report the classification
and current applicable fingerprint with every failing forge baseline, explicitly
unknown when either cannot be established.

For a local failure with a comparable green CI run at the same SHA, inspect the four
stable records before forming a hypothesis. Keep unknown values visible. A genuinely
environmental disposition requires this list and evidence from the investigation.

## Failure model and validation

| Case | Expected outcome |
|---|---|
| Caller temp is disk-backed, activated guardrail uses tmpfs | Bind the run to tmpfs |
| Only free bytes/free inodes change | Same digest, reuse applicable result |
| A stable fact, SHA, dirty input, target or scope changes | Run again |
| Truncated payload, legacy record, failed digest | Run again |
| Matching completed local red and CI green | Report divergence and fingerprint, investigate |
| Stable record contains an explicit unknown | Preserve bytes, keep existing environment checks |
| CI at another SHA | Cannot establish same-commit host divergence |

Darwin leaves mount roots unknown by design. Equal observations cannot establish
unobserved facts. Issue #577 owns probing, #578 owns execution and classification.
Campaign, forge and debugging on Linux and macOS rely on the existing applicability checks.

Use a two-observation dry run with a SHA-256 implementation and a manual review of
the campaign, forge and debugging paths. No gate asserts on instruction text.
