# Haste paired evaluation (#526) implementation plan

Goal: publish one blinded, paired Haste-versus-ordinary-prompt case report on voom-v2 #637.
Architecture: private ledgers and disposable checkouts under `$LEDGER` (outside the adept tree,
never committed) hold the frozen harness, arm exports, samples and the sealed label key; the only
committed outputs are one evaluation record and a version bump. Tech stack: bash, python3
standard library, git, bubblewrap, `claude -p` headless sessions, ast-grep 0.45.0 (installed).

## Global Constraints

- Public repository: no absolute host paths, hostnames, usernames or emails in committed text;
  write `$WORK` and `$LEDGER`.
- Target-project changes exist only in disposable checkouts under `$LEDGER`.
- `.claude-plugin/plugin.json` version is exactly `7.19.3` (assigned; base is 7.19.1).
- No arm or evaluator starts before the operator's `DECISION:` approving the bounded run and caps.
- Nothing automated asserts on prose; no `skills/` change.

Expected implementation size: 90-140 changed lines (M) — one eval record of about 90-130 lines and a one-line version change; design artifacts excluded.

File map: create `docs/workflow/evals/2026-12-01-haste-paired-evaluation.md`; modify
`.claude-plugin/plugin.json`. `$LEDGER/frozen/` holds `brief-common.md`, `brief-haste-suffix.md`,
`eval-correctness.sh`, `eval-timing.sh`, `eval-decide.py`; `$LEDGER/ref/` holds the baseline export
`base`, the withheld fix tree `fixed`, held-out copies and the bare mirror; `$LEDGER/arms/` holds
the two exports and transcripts; `$LEDGER/samples/`, `$LEDGER/key`.

## Task 1: Freeze and validate instruments (done in this design cycle; results below)

Verification: Mode: focused-test. Contracts: (a) `bash frozen/eval-correctness.sh base fixed <tree>`
exits 0 for `base` and `fixed` and 1 for a tree whose SQL guard always prints OK; (b) `python3 -I
frozen/eval-decide.py rounds.tsv cal.tsv validity` labels the fix tree `improved` and an unchanged
copy `not-demonstrated` on 7 interleaved rounds; (c) a sandboxed probe session lists no operator
home, ledger or key. Steps: record sha256 of every frozen file; run (a), (b), (c); commit.
Results of this cycle: (a) base PASS, fix tree PASS, always-OK SQL stub FAIL (SQL cases `query`, `macro`, `append` DIFF); (b) fix tree improved 7/7 with median 9.36 s versus baseline 18.01 s, unchanged copy not demonstrated (ratio 0.997, 4/7 wins), calibration floor 0.20 s; (c) a probe session in the sandbox listed only `/work`, the fresh home and read-only system directories, with no operator home. The frozen files stay private (never committed); the record publishes their hashes.

## Task 2: Calibrate, then run arms (gated on operator approval)

Verification: Mode: task-test-not-applicable — runs paid sessions; the evidence is the retained
stream-json transcript, exit status and cost per arm, audited in Task 4.

1. Calibrate: `frozen/eval-timing.sh <seed> 10 base=$LEDGER/ref/base > samples/cal.tsv`. Confirm no
   stray processes and record loadavg.
2. `shuf -i 0-1 -n1` fixes arm order; record it in `$LEDGER/key`.
3. Auth preflight: a one-turn probe session must succeed before each arm.
4. Per arm: `git archive 94f9569c920881433b23366c873d2214141bd9c5` into a fresh directory, `git
   init`, one commit, no remote. Run `timeout 3600 bwrap --die-with-parent --unshare-pid
   --unshare-ipc --unshare-uts --ro-bind /usr /usr --ro-bind /etc /etc --ro-bind
   /run/systemd/resolve /run/systemd/resolve --symlink usr/bin /bin --symlink usr/lib /lib
   --symlink usr/lib64 /lib64 --symlink usr/sbin /sbin --proc /proc --dev /dev --tmpfs /tmp --bind
   <fresh-home> $SBX_HOME --ro-bind <claude-binary> /opt/claude --ro-bind <ast-grep> /opt/bin/ast-grep
   --bind <export> /work --setenv HOME $SBX_HOME --setenv PATH /opt/bin:/usr/bin --chdir /work
   /opt/claude -p --model <M> --effort <E> --max-budget-usd <CAP> --setting-sources project
   --strict-mcp-config --permission-mode acceptEdits --allowedTools Bash Edit Write Read Glob Grep
   --output-format stream-json --verbose --no-session-persistence -- "<brief>"`. `<fresh-home>` holds
   only a copy of the session credential. Ordinary arm adds `--disable-slash-commands`; the Haste arm
   adds `--ro-bind <plugin-export> /opt/haste --plugin-dir /opt/haste` and its brief carries the
   suffix. `<M>`, `<E>`, `<CAP>` are the approved values, identical for both arms.
5. A timeout, cap stop or crash after tool use is the arm's result; an infrastructure fault before
   any tool use is void with one restart, recorded as a failed attempt.
6. Save the working-tree diff (`git add -N . && git diff`), final message, cost and duration.

## Task 3: Blinded evaluation

Verification: Mode: focused-test for instruments (Task 1); the evaluator's constraint review is
review output.

1. Assign labels C1/C2 with a recorded `shuf` seed; hold the mapping in memory until step 7.
2. Strip files whose name or first lines identify Haste from each diff into `$LEDGER/blind/C<n>.patch`;
   list what was stripped for the blinding limits. Apply each patch to a copy of `base` as `cand-C<n>`.
3. `frozen/eval-correctness.sh base fixed cand-C<n>` to `samples/gates-C<n>.txt`; write
   `samples/validity` from RESULT lines.
4. Warm-up round, then `frozen/eval-timing.sh <seed> 7 base=... C1=... C2=...` to `samples/rounds.tsv`,
   honoring the load rule; `python3 -I frozen/eval-decide.py samples/rounds.tsv samples/cal.tsv
   samples/validity > samples/decide.out`.
5. Evaluator: a fresh sandboxed `claude -p` session with only `blind/`, the constraint criteria,
   `gates-*.txt` and `decide.out` mounted, same flags as the ordinary arm, asked for a protected-
   constraint review and a plain verdict per candidate; output `verdict-before-reveal.md`.
6. Record `sha256sum verdict-before-reveal.md`.
7. Only then write `$LEDGER/key`.

## Task 4: Record, version and ship

Verification: Mode: task-test-not-applicable — a prose evaluation record. Changed surface:
`docs/workflow/evals/` and the version string; no executable consumer validates the record's shape.
The repository gates run in the managed pre-push hook.

1. Audit transcripts for network or tracker use, reads outside the checkout, Haste or plugin path
   access by the ordinary arm, and familiarity; report exact counts and sanitized excerpts only.
2. Write `docs/workflow/evals/2026-12-01-haste-paired-evaluation.md` per the spec's report
   contract: brief verbatim, protocol, admission and independence statement, per-arm raw samples,
   spread, effects, gates, tool-error outcome, constraints, cost and time, failed attempts, the
   evaluator's verdict verbatim with hash, hashes of unpublished private artifacts, blinding limits.
3. Scan: run `bash scripts/check-public-safety.sh`, then `rg -n --no-config` the record for the
   operator username, hostname, home path and `$LEDGER` expansion; the result must be empty.
4. Set `.claude-plugin/plugin.json` version to `7.19.3`.
5. `just plugin-check` and `just version-check`, then push through the managed hook (timeout 10
   min); no separate `just verify` while the hook covers the pushed commit. Deliver the PR.

## Self-review

Spec requirements to tasks: admission and protocol (Task 1), isolation, equal limits and void rule
(Task 2), blinding, decision script and evaluator (Task 3), report contract and leakage scan
(Task 4). Names used later (`eval-correctness.sh`, `eval-timing.sh`, `eval-decide.py`, `key`,
`validity`) are defined in Task 1 and the file map.

## Frozen brief (verbatim; private copies are hashed before any arm starts)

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
> Haste arm only, appended: "The Haste skill (adept:haste) is available in this session. Use it for this task."

Frozen file sha256 prefixes: brief-common.md 0ec2443b78b9, brief-haste-suffix.md 41aa11a2269a, eval-correctness.sh 43469eade56a, eval-timing.sh a60ff3e54af8, eval-decide.py 0ea989827e93.
