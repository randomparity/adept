---
name: haste
description: "Improve a measured workload's speed or resource use while preserving its contract. Use for a reproducible performance target, a numeric baseline, and bounded optimization experiments."
---
# Haste

Start with the user's actual workload in the target project. If the symptom is an unexplained
failure or regression needing diagnosis, use [Detect Curse](../detect-curse/SKILL.md).
For optimization, the result is a verified gain, no demonstrated improvement, or a named blocker.

## Agree on the run

Use [attunement](../attunement/SKILL.md) to check project instructions, tools, host and targets.
Agree on the editable surface, per-command timeout, total wall time, maximum attempts, compute
or cost allowance, and how many unproductive attempts end the search. Reserve enough for baseline,
confirmation and final verification. Ask before a long or expensive run, new tools/dependencies,
a benchmark or metric change, or expansion of scope or budget. Within the agreement, proceed
from one hypothesis to the next without a separate approval for each.

Use [Forge's worktree placement](../forge/SKILL.md#shared-tree-placement-policy) and protect
pre-existing changes. Record the starting revision **and** relevant staged, unstaged and untracked
inputs. Keep a recoverable copy or isolated revision of the verified best. If experiment edits
cannot be distinguished from someone else's, stop for ownership before changing those bytes.

## Freeze the comparison

1. Run the original user-visible workload with its actual data or an authorized representative
   input. Record the exact command, prerequisites and evidence it performed the required work.
   Reuse an adequate benchmark. Reduce a fixture only when comparison or profiling shows the same
   bottleneck and representative work survive. Without a reliable runnable benchmark, record what
   is missing and stop before speculative edits.
2. Run a **separate correctness gate** with expected results derived from the contract or an
   independent reference. Cover required outputs and side effects, including protected workloads.
   Use [Forge's contract evidence](../forge/SKILL.md#contract-evidence-rules). A successful process
   or a fast timing establishes neither completeness nor correctness.
3. Before the first measured unchanged calibration or candidate trial, freeze the primary metric,
   units, better direction, worthwhile threshold, aggregation, warm-ups, sample counts, calibration
   window, screening and separate confirmation schedule, stopping rule and uncertainty criterion.
   Include the layout checks and original-workload confirmation in that schedule. Define resource
   constraints with their units, limits and checks. Apply the frozen rule at the scheduled endpoint
   and stop there. Report inconclusive when the evidence cannot decide, including when allowance
   expires before required observations are complete. Do not extend sampling or select a quieter
   window until a result passes.
4. Reuse a suitable project harness. Record inputs, assertions, extraction, build mode, dependencies,
   hardware/software versions, cache state and concurrency. Record relevant frequency scaling,
   affinity, SMT, ASLR, environment and link layout, and virtualization conditions where observable;
   include shared-processor conditions on POWER and s390x. Name unavailable observations/controls
   and their limits on inference without acquiring new tools or access. Keep private identifiers
   out of public evidence.
5. Measure unchanged code over the scheduled calibration window; retain raw samples, aggregate and
   spread. Randomize the order within interleaved comparable best/candidate pairs by default and
   retain that order. Blocked batches require unchanged-control evidence representative of the
   actual comparison windows (such as controls distributed across the batches) and a recorded
   stability justification. Unsupported stability makes the comparison inconclusive.
   Predeclare one of these rules, including its calculation:
   - Interval evidence: name the harness's supported method, confidence level and stopping treatment.
     Keep only when the **entire** effect interval lies strictly beyond the worthwhile threshold
     in the beneficial direction (the lower endpoint for signed gain). A straddling interval fails.
   - Lightweight noise-floor evidence: calibrate the MAD (median absolute deviation) calculation
     from the complete scheduled unchanged trials. Define how candidate variability enters the
     floor, equal sample counts and a positive measurement-resolution floor when MAD is zero.
     Require both a worthwhile median gain and gain divided by the MAD-based noise floor >= 2,
     in the same units, in screening and confirmation. This is a heuristic, not a confidence interval.
   Report which rule supplied the evidence. If variation swamps the expected effect, report the
   limitation. A failed or inconclusive rule does not establish an improvement.
6. For a layout-sensitive gain, perturb relevant code/data placement or environment/link layout
   under the scheduled comparison while preserving required work. A gain that disappears or
   reverses under those checks does not support a general optimization claim. If perturbation
   cannot be performed within the agreement, disclose the limit and withhold that claim.
   A cheap screening proxy needs validation against original-workload timing before relying on it;
   record paired proxy/original observations and the workloads/conditions where they agree.
   A proxy gain alone cannot support retention: confirm under the frozen rule in the original
   user-visible unit, including wall time for a speed claim. Disagreement rejects the speed claim.

## Preserve evaluator integrity

Before the first trial, record the identities and content hashes of the harness, benchmark inputs,
independent correctness oracle and metric extraction. Recheck those hashes before and after every
attempt, including failed or interrupted ones where artifacts remain accessible. Record resolved
runtime dependencies and relevant environment that can affect timing, required work, correctness
or parsed output. An unchanged frozen file does not prove runtime integrity.

Inspect the entire candidate diff and relevant staged, unstaged, untracked and loaded components,
including changes outside frozen paths, for effects on those boundaries. Reject unauthorized
changes to frozen artifacts or evaluator behavior; record the attempt as **invalid evidence** with
its observed outputs and reason, and withhold the gain. Missing evidence needed to establish
integrity blocks the claim. If the evaluator is defective, preserve the old evidence, obtain
approval to correct it and establish a fresh unchanged baseline before comparing again.

Run the independent oracle on fresh inputs the candidate had not seen when authored, varying valid
values and other supported sizes/shapes within the original declared input class. A reduced fixture
requires held-out inputs from that class before retention and again at final verification. Retain
the generator's identity and per-run seed or realized-input identity for reproduction. A failure
rejects the candidate even when the frozen benchmark passes; do not narrow the class to make it fit.

Treat an implausibly large gain as a reason to read the change and independently verify timing,
required work and results before adoption. A plausible magnitude does not waive integrity checks,
and no single speedup cutoff establishes validity.

Why these checks: [METR's primary report](https://metr.org/blog/2025-06-05-recent-reward-hacking/)
describes timing and scoring manipulation in optimization tasks.
[Sakana's robust-kbench report](https://sakana.ai/ai-cuda-engineer/) motivates varied correctness
conditions; [KernelBench-Verified](https://arxiv.org/abs/2607.16241) reports narrow-input bypasses
and uses hidden distributions. These cases motivate runtime scrutiny and fresh independent checks;
file hashes and one successful input alone cannot establish either property.

## Test one hypothesis at a time

Before the first attempt, profile the **original workload** using authorized existing tooling.
Record the command, input identity, leading cost centres and their measured shares or attribution
limits. Rank hypotheses by expected contribution to total cost, rather than how conspicuous a loop
looks. Use each profile's actual metric; CPU samples or allocations alone cannot bound wall time.
For speed, if f bounds the removable share of original elapsed time and unaffected work stays
unchanged, even eliminating it saves at most f (speedup ceiling 1/(1-f), for f < 1).
State those assumptions and the evidence behind a smaller predicted gain.
Missing usable localization stops speculative edits. Refresh the profile when results undermine it.

Before proposing each experiment, read and summarize the existing ledger's tried mechanisms,
targets, conditions, outcomes and reasons. Compare the new idea with that summary by meaning,
including rejected ideas: renamed variables or reworded explanations do not make a new mechanism.
Decline a semantic duplicate without editing, evaluating it or debiting an attempt; record the
skipped proposal and reason separately. A changed condition or mechanism needs a concrete
distinguishing explanation before it merits an attempt.

Start from verified best by default. A recorded near-miss may supply a parent or a combination of
ideas only with an explicit exploration allocation within the existing attempt/time/spend limits.
Record source identities, why they merit reuse and the distinct hypothesis; invalid evaluator
behavior or incorrect work is never reusable evidence of a gain. A near-miss is not accepted best.
Preserve recoverable best and compare the candidate against it, regardless of the chosen parent.
An absent allocation means use best or request the operator's decision, never extra allowance.

Record the falsifiable hypothesis, predicted effect and single small change. In the existing
private workflow record, debit the attempt and mark it unfinished **before** editing or running it.
Track elapsed time and actual spend against the agreed limits, including failed runs.

- Capture the candidate revision or exact diff. Check the frozen evaluator and required amount
  of work using the integrity checks above, then run independent correctness, constraints and the
  predeclared measurements.
  Never weaken an assertion, omit work, change an input or alter extraction to improve the number.
  If the evaluator itself is defective, retain the old evidence, seek approval for the correction,
  then establish a fresh unchanged baseline under the corrected evaluator before comparing again.
- Keep a candidate only if it beats the current best by the agreed rule, confirms in the scheduled
  repeats, respects constraints and passes correctness, security and material maintainability
  review. Check protected workloads where applicable. A breached bound needs a separate explicit
  trade-off decision before adoption. A simpler tie may be mentioned separately.
- Append the hypothesis, identity, commands, raw samples and aggregate, oracle and constraint
  outcomes, decision and reason to the attempt record. Include regressions, crashes, timeouts,
  missing metrics and interruptions. A missing metric is invalid. Preserve partial and unfavorable
  observations. Do not rerun selectively until a result passes.
- On rejection or invalid evidence, reverse only the experiment's owned changes. Verify the
  recovered best's identity and unrelated edits before another attempt. On acceptance, record
  the new recoverable best. Stop when a limit is reached, improvement stalls, measurements lose
  reliability, access is missing, or the next change needs a scope decision.

## Confirm and hand off

Compare the final candidate with the starting baseline on the **original workload** under the
frozen conditions, schedule and decision rule, in the original user-visible unit (wall time for
speed). A screening proxy cannot replace this comparison. Recheck evaluator integrity and rerun
the independent gate with fresh same-class inputs and the applicable constraints. Reduced fixtures
require held-outs; otherwise use a regression set where it can expose overfitting.
If final verification fails, withdraw
the gain claim and recover the last best still supported on the original work, or the baseline.
Record revisions, original-work samples and aggregates, gain with units, trade-offs, uncertainty
and unused or exhausted allowance. Report evaluated attempts by outcome, including invalid and
unfinished attempts, duplicate proposals skipped without debit, and verified gains separately.
Count an attempt's speed gain as **correct-and-faster** when independent correctness, constraints,
the frozen phase-appropriate screening rule and separate original-workload timing confirmation
pass against that attempt's verified best by the worthwhile rule. A validated proxy may screen;
proxy-only gains do not count. Superseding a confirmed gain does not erase it, but withdraw gains
whose evidence is invalidated. Report the final revision against the starting baseline separately;
its final comparison is not another attempt or gain. Report attempts spent relative to verified
gains,
including attempts per gain when nonzero; with zero gains give the counts without division.
Resource gains retain their own units and do not imply faster. If speed was not evaluated, say so.
Hand off through the project's existing review workflow.
Haste ends with the result and evidence; merge authority stays with the operator.

On interruption, leave the last verified best, outstanding attempt/diff, measurements and consumed
budget in the existing workflow record. On resume, reconcile identities, ownership, evaluator and
allowances before continuing. Uncertain consumption requires reconciliation. An exhausted run
ends with a handoff. Neither interruption nor a fresh session grants new attempts, time or spend.
