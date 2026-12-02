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
- The brief withholds the issue's proposed approach, its hot-spot line references and all comments
  (they carry the approved design). The fix, later history and held-out checks stay from both arms.
- Reproduction on this host (Linux x86_64, 5 runs, baseline commit): per-script medians SQL guard
  6.02 s, SQL selftest 5.38 s, payload guard 6.11 s, payload selftest 0.46 s; sum median 17.94 s
  (range 17.88-18.11 s), all four exit 0. The issue's macOS figures (about 60, 23, 28 s) are about
  6x larger. The workload reproduces in kind and is stable (spread about 1%), not in magnitude.
  The unshared fixed commit gave 9.3 s (sum of medians), so measurable headroom exists here.

## Frozen protocol (criterion 2)

| Item | Frozen value |
|---|---|
| Workload W | From repository root: `bash scripts/<g>.sh` for g in SQL guard, SQL selftest, payload guard, payload selftest, in that order, no arguments |
| Primary metric | Sum of the four wall-clock seconds per W run; lower is better; secondary: each script's seconds |
| Minimum worthwhile difference | 10% of the baseline median total (about 1.8 s) |
| Noise rule | Floor = 3 x 1.4826 x MAD of calibration totals, minimum 0.2 s. Calibration = 10 unchanged baseline W runs before arms plus the baseline runs of the scheduled rounds |
| Schedule | One discarded warm-up round, then 7 rounds; each round runs baseline, candidate 1, candidate 2 once, order shuffled per round from a recorded seed |
| Load rule | A round with loadavg1 above 12 at any sample start is discarded and rerun, at most 3 reruns in total, otherwise inconclusive; load is recorded per sample |
| Improved | Candidate median total at most 0.90 x paired baseline median, difference above the floor, candidate below paired baseline in at least 6 of 7 rounds, and all gates pass |
| Regressed | Median at least 1.10 x baseline and difference above the floor |
| Arm vs arm | Difference counts only at least 10% of baseline median, above the floor, and at least 6 of 7 paired rounds; else tie |
| Environment | Linux x86_64, 48-core Xeon, performance governor, SMT on, ASLR on, page cache warm, bash 5.3.9, ast-grep 0.45.0, no virtualization; unobservable controls (affinity, link layout) are not controlled |
| Equal limits per arm | 60 min wall clock, spend cap (set by the operator's approval), same model, effort, tools and permissions; one attempt, no re-run |
| Haste revision | Plugin tree at adept `929986f` (`skills/haste` last changed in `2b9f677`), loaded as a plugin directory |

Correctness gates, evaluated by a frozen harness against each candidate tree:

- Gate A: the baseline selftests, copied over the candidate's, pass against its guards.
- Gate B: the fix side's selftests (held out) pass except the group asserting exit 2 on a stubbed
  tool failure. The baseline fails that group, so its results are informational and reported as a
  secondary outcome per arm.
- Gate C: exit code and diagnostics are byte-identical to the baseline guards on the real tree and
  on 14 injected cases (7 SQL, 7 payload: clean, direct query, row access, macro, appended module,
  non-SQL driver, comment/string control; no-deny, inline variant, multiline, exempt, denied,
  mixed, `=`-named path).
- Protected constraints, reviewed on the diff: only the two guards, their selftests and new files
  under `scripts/` change; no `justfile`, hook or CI change; no new dependency or tool; the
  repository's bash 3.2 and BSD-userland convention holds (reviewed only, no 3.2 runtime here); no
  edit that weakens an existing selftest assertion.

Validity: the harness was run on the baseline (pass), the fix commit (pass) and a stub guard that
always prints OK (fails Gate C), before arms start.

## Arms, blinding and independence (criteria 3-4)

Both arms run as fresh headless sessions with identical model, effort, tools, permissions and brief,
each in its own disposable single-commit export of the pre-fix tree (no remote, no history). The
brief is frozen verbatim in the record. The Haste arm's brief adds one sentence naming the skill.
The ordinary arm runs with all skills and plugins disabled (`--setting-sources project
--disable-slash-commands`), so Haste is not reachable by the harness; reading plugin files by
shell is prevented only by instruction and audited from the transcript. Arms are sequential, in a
coin-flipped order, never concurrent with each other or the timing runs.

The evaluator is a separate fresh session that receives only anonymized candidate diffs (labels
from a sealed seeded shuffle), the frozen protocol and harness output. It records its verdict
before the key is opened. Haste-specific files in a diff (ledgers, notes) are stripped from its
input and listed as blinding limits.

## Report contract

Each arm: baseline and final seconds with raw samples, spread, effect vs baseline and between arms,
gate results, tool-error secondary outcome, constraint review, consumed wall time, tokens and cost,
failed attempts, transcript audit (network/tracker access, plugin-path reads, familiarity with the
repository). Report tie, regression, invalid or inconclusive when warranted, including a Haste loss.

## Failure model

1. Actors and deployments: one maintainer-operated Linux x86_64 workstation, shared with other
   agent runs; a headless session per arm; no CI, no tenants.
2. Invariants and assets: spend within the approved cap; the maintainer's account credentials and
   home directory; the public record's accuracy and PII safety; independence of the arms.
3. Accepted classes: host noise from other work (bounded by the load rule and paired order);
   macOS magnitude not reproduced (stated); arm reads outside the checkout or the network despite
   the brief (audited and reported, not prevented); Haste arm also sees other adept skills;
   one model, one case, no generality; evaluator and controller are the same model family.
4. Covered elsewhere: Haste skill defects are reported to the operator; #118 and #122 own public
   task selection and blinded scoring methodology; the sign-in expiry window is the operator's.

## Validation

| Contract | Mode |
|---|---|
| Harness gates and decisions | focused-test: harness on baseline (pass), fix commit (pass), stub guard (fail Gate C) |
| Timing script order, load rule | focused-test: dry run on baseline only, two rounds |
| Evaluation record shape and version bump | task-test-not-applicable: prose record; `just verify` runs the repository's structural gates (`plugin-check`, `version-check`, `records`, public-safety) |
