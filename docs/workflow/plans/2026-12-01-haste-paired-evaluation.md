# Haste paired evaluation (#526) implementation plan

Goal: publish one blinded, paired Haste-versus-ordinary-prompt case report on voom-v2 #637.
Architecture: private ledgers and disposable checkouts under `$LEDGER` (outside the adept tree,
never committed) hold the frozen harness, arm checkouts, samples and the sealed label key; the
only committed outputs are one evaluation record and a version bump. Tech stack: bash, git,
`claude -p` headless sessions, ast-grep 0.45.0 (already installed).

## Global Constraints

- Public repository: no absolute host paths, hostnames, usernames or emails in committed text;
  write `$WORK` and `$LEDGER`.
- Target-project changes exist only in disposable checkouts under `$LEDGER`.
- `.claude-plugin/plugin.json` version is exactly `7.19.3` (assigned; base is 7.19.1).
- No run starts before the operator's `DECISION:` approving the bounded run and spend cap.
- Nothing automated asserts on prose; no `skills/` change.

Expected implementation size: 90-140 changed lines (M) — one eval record of about 90-130 lines and a one-line version change; design artifacts excluded.

File map: create `docs/workflow/evals/2026-12-01-haste-paired-evaluation.md`; modify
`.claude-plugin/plugin.json`. `$LEDGER` holds `frozen/` (brief, harness, hashes), `base/` (baseline
export), `fixed/` and `heldout-base/` (reference, never given to arms), `arm-*`, `samples/`, `key`.

## Task 1: Freeze (done in this design cycle)

Verification: Mode: focused-test. Contract: harness accepts correct trees and rejects a stub.
Red/green: `bash $LEDGER/frozen/eval-correctness.sh $LEDGER/base $LEDGER/fixed <tree>` exits 0
for `base` and `fixed`, and exits 1 with `gateC sql:... DIFF` for a tree whose SQL guard always
prints OK. Steps: 1 record sha256 of every file in `frozen/`; 2 run the three trees above; 3 run
`eval-timing.sh seed 2 base=$LEDGER/base` and confirm per-round order lines and 8 TSV rows per
round. Commit the spec and plan.

## Task 2: Arm sessions (gated on operator approval)

Verification: Mode: task-test-not-applicable — executes paid sessions; evidence is the retained
stream-json transcript, exit status and cost per arm, audited in Task 4.

1. `COIN=$(shuf -i 0-1 -n1)` fixes arm order; record it in `$LEDGER/key`.
2. For each arm create an export: `git -C $LEDGER/voom-v2.git archive 94f9569c920881433b23366c873d2214141bd9c5 | tar -x -C $LEDGER/arm-<name>`; then `git init`, add, commit once; no remote.
3. Run, with `GH_CONFIG_DIR` pointing to an empty directory and cwd the export:
   - ordinary: `timeout 3600 claude -p --model <M> --effort <E> --max-budget-usd <CAP> --setting-sources project --disable-slash-commands --permission-mode acceptEdits --allowedTools Bash Edit Write Read Glob Grep --output-format stream-json --verbose --no-session-persistence "$(cat brief-common.md)" > transcript.jsonl`
   - Haste: the same plus `--plugin-dir $LEDGER/haste-plugin` (a `git archive 929986f` export of adept), without `--disable-slash-commands`, and the prompt `brief-common.md` followed by `brief-haste-suffix.md`.
   `<M>`, `<E>`, `<CAP>` are the values the operator approves; identical for both arms.
4. Never resume or re-run an arm. A timeout, cap stop or crash is the arm's result.
5. Save `git diff HEAD` (including untracked files via `git add -N .`) as the arm patch, the final
   message, cost and duration from the result event.

## Task 3: Blinded evaluation

Verification: Mode: focused-test for the harness (Task 1); evaluator verdict is a review output.

1. `shuf` with a recorded seed assigns labels C1/C2; the mapping goes only to `$LEDGER/key`.
2. Strip files whose name or first lines identify Haste (ledgers, notes) from each patch into
   `$LEDGER/blind/C<n>.patch`; list stripped files for the blinding limitations.
3. Apply each patch to a fresh copy of `base/` as `cand-C1`, `cand-C2`.
4. Run `eval-correctness.sh $LEDGER/base $LEDGER/fixed cand-C<n>`; keep outputs.
5. Calibration: `eval-timing.sh <seed> 10 base=$LEDGER/base`; warm-up round discarded; then
   `eval-timing.sh <seed> 7 base=$LEDGER/base C1=cand-C1 C2=cand-C2`, honoring the load rule.
6. Launch the evaluator: a fresh `claude -p` session (same flags as the ordinary arm, read-only
   tools, cap from the approval) given `frozen/`, protocol text, the two blind patches and the
   harness and timing outputs, asked to score each candidate per the protocol's Improved,
   Regressed, Tie and Invalid rules and constraint review, writing `verdict-before-reveal.md`.
7. Only then open `$LEDGER/key`.

## Task 4: Record, version and ship

Verification: Mode: task-test-not-applicable — a prose evaluation record. Changed surface:
`docs/workflow/evals/` and the version string. No executable consumer validates the record's
shape; the repository gates (`just plugin-check`, `just version-check`, `just records`, the
public-safety check) run through `just verify`.

1. Audit transcripts for access to the network, the issue tracker, plugin or Haste paths outside
   the checkout, and signs of familiarity; report exact counts.
2. Write `docs/workflow/evals/2026-12-01-haste-paired-evaluation.md`: brief verbatim, frozen
   protocol, candidate and independence statement, per-arm baseline/final raw samples, spread,
   effects, gates, tool-error outcome, constraints, cost and time, failed attempts, blinding
   limits, decision under the protocol rules. Redact all private paths.
3. Set `.claude-plugin/plugin.json` version to `7.19.3`.
4. Run `just verify` once, then push through the managed hook (timeout 10 min) and deliver.

## Self-review

Spec requirements to tasks: admission (done, Task 1), protocol (Task 1), arms and equal limits
(Task 2), blinding and evaluator (Task 3), report contract (Task 4), failure model audit items
(Task 4 step 1). Names used in later tasks (`eval-correctness.sh`, `eval-timing.sh`, `key`) are
defined in Task 1 and the file map.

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

Frozen file hashes (sha256 prefix): brief 0ec2443b78b9, Haste suffix 41aa11a2269a, correctness harness 70c2647b4de5, timing script 9ab8c5d15fcb.
