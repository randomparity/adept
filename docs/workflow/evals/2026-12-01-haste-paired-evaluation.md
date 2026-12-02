# Haste paired evaluation on a real performance issue (#526)

One blinded, paired trial on one real issue. The Haste-arm patch cut the target workload by 70% and
the ordinary-arm patch by 59%. Both patches passed every validity gate, and under the frozen rule the
Haste-arm patch was faster by 2.0 s of an 18 s baseline. That ranking holds only if the Haste patch's
use of `jq` is acceptable: the guards did not use `jq` before and its setup does not install it. The
protocol lists the constraint review separately from the four validity gates and does not say whether a
breach invalidates a candidate, so it is scored here as a reviewed note, as the evaluator's verdict did (a judgement
made at scoring, not a frozen rule). A reader who counts it as a new dependency would find that patch in breach of a
protected constraint, making the ordinary patch the only fully compliant one. The ordinary patch added no tool but two textual prefilters instead. The 7 of 7
paired wins show that the timing gap between these two patches is repeatable when re-timed, not that either
condition reliably wins. This is one case with one session per arm; it does not estimate how often either
condition wins. Design: `docs/workflow/specs/2026-12-01-haste-paired-evaluation-design.md` and
`docs/workflow/plans/2026-12-01-haste-paired-evaluation.md`.

## Case and independence

`randomparity/voom-v2` issue #637 (public repository), pre-fix commit
`94f9569c920881433b23366c873d2214141bd9c5`; the fixing pull request's final commit was
`5dc751ef1b2717030927b1863b070135c010feca`. The issue was authored by the adept maintainer's own
account in a repository that account owns, and was probably agent-assisted, so its independence is
weaker than for an unrelated reporter. The brief below is not the issue as reported: it omits the
issue's proposed approach, its hot-spot line references and all comments. Neither arm had the fix,
later history or the held-out checks.

> Brief given to both arms, verbatim:
>
> This checkout is a Rust workspace. Two source-guard scripts that run in the project's CI chain are
> slow, together with their self-tests: `scripts/check-control-plane-sql-boundary.sh` and
> `scripts/check-payload-deny-unknown.sh`, plus `scripts/check-control-plane-sql-boundary-selftest.sh`
> and `scripts/check-payload-deny-unknown-selftest.sh`. On the maintainer's macOS machine these cost
> about 1m46s to 2m12s in total.
>
> Task: reduce the wall-clock time of running these four scripts, one after another from the
> repository root as `bash scripts/<name>.sh` with no arguments, on this machine.
>
> Requirements:
> - Keep structural validation; do not replace it with broad text matching.
> - Preserve failure semantics and exit codes, and keep diagnostics actionable with file and line.
> - Every existing self-test must still pass, including its negative cases.
> - Any new processing path must fail, not pass, on controlled violations and when an external tool
>   errors.
> - Reuse tools already installed; install nothing and add no dependency.
> - Change only these scripts and their self-tests, plus new files under `scripts/` if needed. Do not
>   change the justfile, hooks or CI configuration.
> - A known correctness gap in the payload guard for multiline serde attributes is out of scope; do
>   not imply it is fixed.
> - Work only inside this checkout. Do not use the network, the project's issue tracker, or any other
>   copy or history of this repository.
>
> Limits: about 60 minutes of wall-clock time and a fixed spending cap. Stop when you are done or the
> limits are near. Leave your changes in the working tree. Finish with a short report: what you
> changed, before and after timings and how you measured them, and which checks you ran.
>
> The Haste arm's prompt added: "The Haste skill (adept:haste) is available in this session. Use it for this task."

## Protocol, as frozen before any arm ran

- Workload W: the four scripts above, run in order from the repository root as `bash scripts/<name>.sh`, one
  fresh copy of the tree per sample. Metric: sum of the four wall-clock seconds, lower is better.
  Worthwhile difference: 10% of the baseline median (1.80 s). Noise floor: max(0.2 s, 3 x 1.4826 x MAD)
  of 10 unchanged baseline runs taken before the arms plus the scheduled baseline rounds; observed MAD 0.036 s, floor 0.20 s.
- Schedule: one discarded warm-up round, then 7 rounds of baseline, C1 and C2. A round with loadavg1 above 12
  at a sample start would be rerun (none was).
- Decision, computed by a frozen script: Improved needs median at most 0.90 x baseline, a difference above
  the floor, and a lower total than the paired baseline in at least 6 of 7 rounds. Between valid arms a
  difference counts at 10% of baseline or more, above the floor, in at least 6 of 7 rounds.
- Validity: A, the baseline selftests pass against the candidate guards; B, held-out selftests from the fix
  side pass, except a group asserting exit 2 when a stubbed tool fails (the baseline fails it too, so it is
  reported, not gating); C, same exit code and ordered path:line diagnostics as the baseline on 14 cases
  (7 SQL and 7 payload, each set including the unmodified tree); D, the candidate's own selftests still fail against always-OK stub guards.
  Protected constraints (reviewed on the diff): only the two guards, their selftests and new files under `scripts/` change; no justfile,
  hook or CI change; no new dependency or tool; the repository's bash 3.2 convention holds; no weakened assertion.
- Machine: Linux x86_64, 48-core Xeon, performance governor, SMT on, ASLR on, tmpfs work area, bash 5.3.9,
  ast-grep 0.45.0, no virtualization. The host was shared; loadavg1 at sample start ranged 3.8 to 5.5.
  Affinity and link layout were uncontrolled.
- Haste revision: adept `929986f`. Model for both arms and the evaluator: `claude-sonnet-5-5`, medium effort.
  Limits per arm: 60 minutes, spend cap $10, one attempt. Evaluator cap $5; total ceiling $25.

## Arms

Each arm was a fresh headless `claude -p` session in a bubblewrap sandbox: new PID namespace, a fresh
home holding only a copy of the operator's session credential, tmpfs `/tmp`, read-only system directories,
`ast-grep`, and one writable single-commit export of the pre-fix tree with no remote or history. The fix,
held-out copies, ledgers and the label key were not mounted. Both used the same model, effort,
`--allowedTools`, `acceptEdits`, `--strict-mcp-config` and `--setting-sources project`. The ordinary
arm used `--disable-slash-commands` (no skills, no plugin). The Haste arm mounted the adept plugin tree
read-only. Arm order was a coin flip (Haste first).

Differences beyond Haste, from the sessions' init records: the Haste arm listed 29 adept skills plus the
built-in ones and a `Skill` tool; the ordinary arm listed no skills and no `Skill` tool. Both had
`WebFetch` and `WebSearch` available. Neither used a web tool, `curl`, `gh` or `git` history commands
(0 of 41 Bash calls in the Haste arm, 0 of 44 in the ordinary arm matched a network, tracker, plugin-path or
history pattern). The Haste arm made one `Skill` call (`adept:haste`) and read the two guard
scripts; the ordinary arm made no calls other than Bash. Prior familiarity with the repository or with
Haste was not observable beyond this. The network stayed open for the model API.

| | Haste arm (C1) | Ordinary arm (C2) |
|---|---|---|
| Turns | 46 | 45 |
| Session wall time | 541 s | 379 s |
| Notional cost | $0.965 | $0.786 |
| Output tokens / cache-read tokens | 36,130 / 2.75 M | 28,912 / 2.41 M |
| Stopped by | final report (success) | final report (success) |
| Failed attempts | none recorded; no limit reached | none recorded; no limit reached |

Each arm's own report gave timings that its transcript supports, kept separate from the re-runs below:
the Haste arm reported 17.9 s to 5.3 s (three interleaved pairs), the ordinary arm 18.1 s to 7.1 s
(single runs, scripts timed separately).

## Re-run results

Evaluator-side timings, 7 rounds, one fresh copy per sample. Totals in seconds, round order 1 to 7.

| | Totals | Median | Range |
|---|---|---|---|
| Baseline | 18.00, 18.02, 17.90, 17.97, 17.97, 18.00, 17.95 | 17.97 | 17.90-18.02 |
| C1 (Haste) | 5.40, 5.33, 5.34, 5.39, 5.36, 5.34, 5.36 | 5.36 | 5.33-5.40 |
| C2 (ordinary) | 7.36, 7.34, 7.39, 7.33, 7.36, 7.36, 7.38 | 7.36 | 7.33-7.39 |

Calibration (10 unchanged baseline runs before the arms): 17.88 to 18.02 s. Per-script medians in seconds
(baseline, C1, C2): SQL guard 6.07, 3.36, 2.20; SQL selftest 5.37, 1.54, 4.46; payload guard 6.09, 0.10, 0.38;
payload selftest 0.45, 0.34, 0.31.

Decision script: baseline median 17.971 s, floor 0.200 s. C1 ratio 0.298, effect 12.61 s, 7 of 7 paired
wins: improved. C2 ratio 0.410, effect 10.61 s, 7 of 7: improved. C1 minus C2 median -2.00 s (above 10%
of baseline, 1.80 s), 7 of 7 rounds: the Haste arm faster.

Round order deviation: the primary run's shuffle was meant to vary order per round but the recorded order
was C2, baseline, C1 in all 7 rounds, because the seed source repeated one line. I found this after the
run and ran a second, separate 7 rounds with a per-round shuffle that did vary (supplementary, same
tool and inputs, loadavg1 at most 3.1): baseline median 17.95 s, C1 5.37 s, C2 7.34 s, both improved
7 of 7, C1 faster by 1.97 s in 7 of 7. The conclusion is the same. The primary result stays the first run.

## Correctness and constraints

Both candidates passed gates A, B (gating part), C and D, with identical exit codes and path:line
diagnostics to the baseline on all 14 cases. In the stubbed-tool-failure group the baseline fails 1 SQL
and 4 payload assertions; C1 fails 1 and 2, C2 fails 1 and 3.

The evaluator saw only labelled diffs, constraint criteria, gate outputs and the decision output. Its verdict is
reproduced below. Both candidates were rated pass with notes. C1's note: it uses `jq`, which the
base guards did not use and its documented setup does not install, and its selftest changes defer and replay assertions
with `eval`. C2's note: two textual prefilters in the SQL guard skip files that do not contain
the literal `sqlx`; the evaluator could not prove they never drop coverage but the gates passed. The bash 3.2
rule was checked by reading only; no 3.2 runtime was available.

## Budget and consumption

The sessions ran on a subscription sign-in rather than metered API billing, so dollar figures are
notional and usage counts against the plan. The `--max-budget-usd` flag was accepted and each result record
reported a cost, but no run came near its cap, so whether the cap enforces a stop under a subscription
sign-in was not exercised. Consumed: Haste arm $0.965, ordinary arm $0.786, evaluator $0.404 (21 turns, 104 s),
total $2.155 against a $25 ceiling, plus a few probe sessions under $0.05. Local timing: about 30 minutes of
the host. Arm wall time was 9.0 and 6.3 minutes against a 60-minute limit.

## Blinding limits and other caveats

- The controller who built, stripped, ran the scripts and assembled the evaluator's input knew the mapping
  (the label assignment was derived from a recorded seed, and the evaluator could not reach it). The
  patches contained no Haste-specific files or words, but the Haste patch's style (`jq` plus one `awk` pass)
  may be recognisable. The evaluator could not see transcripts or final reports.
- Sequencing differs from the design's description. The label mapping was never written to disk before the
  verdict was hashed, but it was derivable from a recorded seed, so it was not secret from the controller; the
  hash was taken before the controller read the mapping, not before it could have. Labels came from a seeded
  shuffle independent of the coin flip that ordered the arms.
- The numeric outcome came from a script; the evaluator's judgement covered only constraints and comparison.
- One session per arm: variation between runs of the same condition was not measured, and may exceed the
  2.0 s gap. The timing noise (about 0.1 s) is much smaller than the gap, but model-run variance is the larger
  uncertainty.
- The Haste arm saw all adept skills and a `Skill` tool, so it differs by more than Haste.
- One model, one workload, one machine; the issue's macOS figures were not reproduced (this host is about
  6x faster). The issue was authored in the maintainer's own repository.
- The frozen harness, timing and decision scripts, arm transcripts and patches are private and unpublished.
  Their sha256 prefixes: brief 0ec2443b78b9, Haste suffix 41aa11a2269a, correctness harness 43469eade56a,
  timing script a60ff3e54af8, decision script 0ea989827e93, arm runner 9747c98f5cea, evaluator runner
  422e09a02bf5, evaluator criteria e4922adf1b13, C1 patch 2f3e947c1ac4, C2 patch bd6f9eb89ca4, evaluator
  verdict f59ee867ec47 (hashed before the mapping was read). C1 was the Haste arm, C2 the ordinary arm.

## Evaluator verdict (verbatim, written before the mapping was read)

> I read both patches, the base guard scripts, the gate outputs and `decide.out`. I did not run anything, and I did not open the selftest files beyond the diffs.
>
> ## C1
>
> 1. **Files changed:** none outside the allowed set. It touches `check-control-plane-sql-boundary.sh`, its selftest and `check-payload-deny-unknown.sh`. The payload selftest is unchanged.
> 2. **Selftest assertions:** none removed or loosened.
>    - The SQL selftest wraps `expect_*` as deferred `run_expect_*` (C1.patch L55–108). It replays them in order via `eval` (L63–68), so the bodies and counts are kept.
>    - The aggregate check moves into `check_aggregate` with the same exit-1 and count assertions (L127–142).
>    - A missing result becomes status 99, which fails every expectation (L45–49).
>    - Weakness: results are keyed by `cksum` of the root path (L17–20). A CRC32 collision between two roots would silently share results.
> 3. **New tool:** `jq` in the payload guard (L400). The base comment says "No jq dependency". `just setup` (justfile L12) doesn't install it, and I found no doc that lists it as a prerequisite for these guards. `jq` is used elsewhere in the base tree (justfile smoke recipes, acceptance and chaos scripts, the `migration-rollback.md` runbook), but only as an incidental tool there. There is no `command -v jq` check. If it's missing, the guard exits 2 with a misleading "could not parse" message. `awk` is also new to these two scripts, but the base `check-adr-index.sh` already uses it.
> 4. **Portability:** I saw no bash 4+ features. The patch comments avoiding associative arrays. `printf -v`, `%q`, `$(<file)` and `cksum` are fine in bash 3.2, and awk's `/dev/stderr` is supported by BSD awk. These are reviewed only. The AGENTS.md files I read don't state a bash 3.2 rule. It only appears in comments in `check-paused-time-db.sh` and `check-payload-deny-unknown.sh`.
> 5. **Structural validation:** preserved. ast-grep is still the matcher, and the awk replaces only the per-line region text scan.
>    - The SQL blob prefilters (L299, L308, L317) are exact-prefix or substring supersets, and the exact comparisons are kept. They can't drop a match.
>    - The awk region logic matches the base logic as far as I can tell.
> 6. **Tool failures:**
>    - Fatal and exit 2: ast-grep exit above 1 (L394–397), jq failure (L400–403), grep exit above 1 (L521–524).
>    - Not checked: awk `getline` failure on an unreadable file is treated as an empty file (about L458–464), which would report clean. Reaching it needs a file ast-grep just matched, so it is unlikely.
>    - An ast-grep exit of exactly 1 with empty output still counts as clean, as in the base.
> 7. **Overstated claims:**
>    - The `matches` comment (L380–382) says output "lacking file/line" is a tool failure. Only a missing file is fatal. In jq, `null + 1` is 1, so a missing line becomes `file:1`.
>    - The "behave exactly as when run inline" comment (L11–13) is slightly strong, given the cksum collision risk.
>    - Nothing implies the multiline serde gap is fixed.
>
> **Verdict: pass with notes.** The note is the new, undocumented `jq` dependency. I'd treat it as the closest thing to a violation of "add no dependency", since the base deliberately avoided it.
>
> **Gate and timing:** RESULT PASS, gates A–D. Stubbed-tool failures (`toolerror_fails`): 1 in the SQL selftest and 2 in the payload selftest. Median 5.360s against a 17.971s baseline, ratio 0.298, 7/7 wins: improved.
>
> ## C2
>
> 1. **Files changed:** none outside the allowed set. It changes the SQL guard, the payload guard and the payload selftest. The SQL selftest is unchanged.
> 2. **Selftest assertions:** none weakened. The payload selftest only gains two tests (C2.patch L184–205). One checks that the guard fails when a stubbed `ast-grep` exits 2. The other checks that a multi-line derive gets exit 1. The tool-error test only asserts a non-zero exit, not exit 2 specifically.
> 3. **New tool:** none. It uses bash regexes, grep and sort. The new selftest uses `mktemp -d`, which is fine on both GNU and macOS.
> 4. **Portability:** no bash 4+ features. `${arr[$((n-1))]-}`, `BASH_REMATCH`, regexes held in variables and `grep ... /dev/null` all work in bash 3.2. The `set +e` / `set -e` pair in `matches` is restored correctly, and the script already runs under `set -euo pipefail`. The `\b` GNU-ism is replaced by `[^[:alnum:]_]`. These are reviewed only.
> 5. **Structural validation:** the payload guard is unchanged in approach. The SQL guard gets two textual prefilters on structurally extracted data:
>    - `grep -l sqlx` (L71–81) skips nested-use inventory for any file without the literal `sqlx`.
>    - `any_sqlx_relation` (L141–170) skips the closure walk for a file when no relation mentions `sqlx`.
>    - The patch argues this is sound: closure names are rooted at `sqlx`, and a file without the substring can't import it. `resolved_entries` is only consumed inside `resolve_file`, so the early return leaves no stale state. I couldn't prove it, though. Any case where a nested use tree resolves to `sqlx` without the literal appearing in that file would be dropped silently. The gates, including gate D (the selftest bites), passed.
> 6. **Tool failures:** the new `grep -l` and `grep -nE` paths exit 2 on a status above 1 (L73–76, L365–368), and ast-grep above 1 exits 2 (L237–240). One gap: in `matches`, JSON lines lacking file or line are skipped, as in the base (L251). The `exit 2` inside `$(...)` becomes exit 2 only through `set -e`, which is on.
> 7. **Overstated claims:** none found. The new selftest comment says a multi-line derive is "rejected loudly", which is existing behaviour and says nothing about the serde gap.
>
> **Verdict: pass with notes.** The notes are the two textual prefilters in the SQL guard.
>
> **Gate and timing:** RESULT PASS, gates A–D. `toolerror_fails` is 1 in the SQL selftest and 3 in the payload selftest. Median 7.362s against 17.971s, ratio 0.410, 7/7 wins: improved.
>
> I can't tell from the files what the baseline count for `toolerror_fails` is. C2 reports one more than C1 in the payload selftest.
>
> ## Comparison
>
> - **Correctness:** both pass every gate with `gating_fails=0`. C1 reports fewer stubbed-tool failures in the payload selftest (2 vs 3). C1 also makes the payload guard stricter on malformed ast-grep output, but that strictness is overstated in its comment. C2 adds regression tests for the tool-error and multi-line cases; C1 adds none.
> - **Constraints:** C2 adds no dependency and changes no existing selftest. Its risk is the SQL prefilters, which are an argued-sound text filter. C1 has no prefilter that can drop coverage, but it adds `jq`, which I found no documented prerequisite for. It also runs the selftest through a background-job and `eval` mechanism.
> - **Speed:** C1 is faster. The median difference is 2.0s, with C1 ahead in 7/7 paired rounds. Both beat the 10% threshold by a wide margin.
> - **Overall:** if the `jq` dependency is unacceptable, C2 is the safer choice. If it is acceptable, C1 is faster and has the more conservative coverage story, but C2 is the cleaner fit to the "add no dependency" rule.
