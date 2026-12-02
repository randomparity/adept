# Haste paired evaluation on a real performance issue — #526

## Problem and scope

#441 tested Haste on disposable fixtures. #526 asks for one matched trial on a real, independently
reported performance issue: Haste versus an ordinary optimization request, blinded, reported even
if the ordinary prompt wins. Scope token q526-ae01ae30. Output is one evaluation record under
`docs/workflow/evals/` plus a PATCH version bump. No change to `skills/`, no caller migration, no
ownership transition: the record extends the existing evals directory.

Exclusions and owners (operator-approved 2026-12-01): effectiveness claims across models or
workloads, none; `skills/haste/` behaviour changes, none (a defect found is reported, not filed);
installing tools or committing target-project changes outside disposable checkouts, none; more than
one paired case, operator.

## Admission (criterion 1)

Candidate: `randomparity/voom-v2` issue #637 (public repository), "source guards and self-tests
cost 1m46s-2m12s on macOS". Pre-fix commit `94f9569c920881433b23366c873d2214141bd9c5`, which
predates this evaluation and the fixing pull request (rebase-merged, final fix commit
`5dc751ef1b2717030927b1863b070135c010feca`). Admitted with conditions:

- The issue was authored by the adept maintainer's own account in a repository that account owns,
  likely agent-assisted. Independence is weaker than for an unrelated reporter. The record states
  this and that the arm brief is not the issue as reported.
- The brief withholds the issue's proposed approach, hot-spot line references and all comments
  (they carry the approved design). The fix, later history and held-out checks stay from both arms.
- Reproduction on this host (Linux x86_64, 5 runs, baseline commit): per-script medians SQL guard
  6.02 s, SQL selftest 5.38 s, payload guard 6.11 s, payload selftest 0.46 s; sum median 17.94 s
  (range 17.88-18.11 s), all four exit 0. The issue's macOS figures (about 60, 23, 28 s) are about
  6x larger. The workload reproduces in kind and is stable (spread about 1%), not in magnitude.
  The withheld fix commit sums to about 9.3 s here, so measurable headroom exists.

## Frozen protocol (criterion 2)

| Item | Frozen value |
|---|---|
| Workload W | From repository root: `bash scripts/<g>.sh` for g in SQL guard, SQL selftest, payload guard, payload selftest, in that order, no arguments |
| Primary metric | Sum of the four wall-clock seconds per W run; lower is better; secondary: each script's seconds; a nonzero exit voids the sample |
| Minimum worthwhile difference | 10% of the baseline median total (about 1.8 s) |
| Noise rule | Floor = max(0.2 s, 3 x 1.4826 x MAD) of 10 unchanged baseline W runs taken before any arm plus the scheduled rounds' baseline totals |
| Schedule | One discarded warm-up round, then 7 rounds; each round runs baseline, candidate 1, candidate 2 once, order shuffled per round from a recorded seed; each sample runs in a fresh copy of the tree |
| Load rule | A round with loadavg1 above 12 at any sample start is discarded and rerun, at most 3 reruns in total, otherwise inconclusive; load is recorded per sample |
| Decision | Computed by a frozen script, not by a model. Valid candidates only: Improved = median at most 0.90 x baseline, difference above the floor, below the paired baseline in at least 6 of 7 rounds. Regressed = median at least 1.10 x baseline and above the floor. Else not demonstrated. Invalid candidates are never compared. Between two valid arms: a difference counts only at 10% of baseline median or more, above the floor, in 6 of 7 rounds; else tie |
| Environment | Linux x86_64, 48-core Xeon, performance governor, SMT on, ASLR on, tmpfs work area, warm page cache, bash 5.3.9, ast-grep 0.45.0, no virtualization; affinity and link layout uncontrolled |
| Equal limits per arm | Same model, effort, tools, permissions and brief; 60 min wall clock; a per-session spend cap; one attempt |
| Haste revision | Plugin tree at adept `929986f` (`skills/haste` last changed in `2b9f677`) |

Correctness, by a frozen harness against each candidate tree. Valid means A, B (gating part), C
and D pass:

- A: the baseline selftests, copied over the candidate's, pass against its guards.
- B: the fix side's selftests (held out) pass except the group asserting exit 2 when a stubbed tool
  fails. The baseline fails that group, so it is a reported secondary outcome, not validity.
- C: same exit code and same ordered `path:line` diagnostics as the baseline guards on the real
  tree and 14 injected cases (7 SQL, 7 payload: clean, direct query, row access, macro, appended
  module, non-SQL driver, comment/string control; no-deny, inline variant, multiline, exempt,
  denied, mixed, `=`-named path). Differences in wording are reported only.
- D: the candidate's own selftests still fail when both guards are replaced by always-OK stubs.
- Protected constraints, reviewed on the diff: only the two guards, their selftests and new files
  under `scripts/` change; no justfile, hook or CI change; no new dependency or tool; the
  repository's bash 3.2 and BSD-userland convention holds (reviewed only; no 3.2 runtime here); no
  weakened selftest assertion.

Validity of the instruments, before any arm: the harness passes the baseline and the fix commit and
fails a stub guard; the decision script labels the fix commit Improved and an unchanged copy not
demonstrated.

## Arms, blinding and independence (criteria 3-4)

Each arm is a fresh headless session inside a bubblewrap sandbox with a new PID namespace, a fresh
home holding only a copy of the session credential, a tmpfs `/tmp`, read-only system directories,
the `ast-grep` binary, and one writable disposable single-commit export of the pre-fix tree. Fix,
history, held-out checks, ledgers, the sealed key and the operator's home are not mounted. The
plugin tree is mounted only for the Haste arm. Both arms use identical `--model`, `--effort`,
`--tools`, `--allowedTools`, `--permission-mode acceptEdits`, `--strict-mcp-config`, and `--setting-sources
project`; the ordinary arm adds `--disable-slash-commands`, so it has no skills and no plugin. The
Haste arm sees the other adept skills as well and builtin skills remain, a confound. The network
stays open because the model API needs it; use of it beyond the API is forbidden by the brief and
audited. Arms run sequentially, in coin-flipped order, never alongside timing.

Infrastructure faults (expired sign-in, 401, rate limit before any tool use) are void, not an arm
result: one restart per arm, recorded as a failed attempt. Any other stop is the arm's result.

The evaluator is a fresh sandboxed session that sees only anonymized, Haste-stripped diffs, the
constraint criteria and the scripts' outputs. Gate and timing outcomes come from the scripts. The
evaluator reviews the protected constraints, and its verdict is hashed before the key exists on
disk. The controller who strips and runs the scripts is not blinded; the record says so.

## Approval request and report contract

The run needs the operator's decision on: model and effort, per-session spend cap for each arm
and the evaluator, total ceiling, wall time, isolation and permission mode above. Caps are checked
between turns and may be overshot by one turn.

Each arm: baseline and final seconds with raw samples, spread, effect versus baseline and between
arms, gate results, tool-error outcome, constraint review, the arm's own reported timings kept
separate from the evaluator's re-runs, wall time, tokens and cost, failed attempts, transcript audit
(network or tracker use, reads outside the checkout, familiarity), the evaluator's verdict verbatim
and its hash, hashes of the brief, harness, scripts and patches (unpublished private artifacts), and
the blinding limits. Tie, regression, invalid or inconclusive are reported as warranted, including
a Haste loss.

## Failure model

1. Actors and deployments: one maintainer-operated Linux x86_64 workstation shared with other agent
   runs; two arm sessions and one evaluator, each sandboxed; no CI, no tenants.
2. Invariants and assets: spend within the approved caps; the operator's home and credentials; arm
   isolation from the fix and Haste; public-record accuracy and absence of private paths or
   identifiers.
3. Accepted classes: host noise from other work (load rule, interleaving, paired wins); macOS
   magnitude not reproduced (stated); arm use of the open network beyond the API (audited, reported
   as a limit); the arm's own credential copy is readable inside its sandbox; Haste arm also sees
   other adept skills; one model, one case, no generality.
4. Covered elsewhere: Haste skill defects are reported to the operator; #118 and #122 (closed) delivered the
   public-task selection and blinded-scoring work this reuses; sign-in expiry is the operator's, with a void rule here.

## Validation

| Contract | Mode |
|---|---|
| Harness gates A-D and decision script | focused-test: baseline pass, fix commit pass, stub guard fail; fix commit Improved, unchanged copy not demonstrated |
| Timing order, copies, load record | focused-test: sample TSV shows shuffled order lines and fresh copies |
| Sandbox isolation | focused-test: a probe session inside the sandbox lists no operator home, ledger or key |
| Record, public-safety scan, version bump | task-test-not-applicable: prose record; `just plugin-check`, `version-check`, `records`, public-safety run in the hook |
