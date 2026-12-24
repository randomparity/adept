# Campaign background baseline dry run

A fresh agent (Sonnet) with no design context read the edited campaign and attunement text and
listed the actions it would take in each case. Issues, commits and results below are fixtures: no
suite ran, and nothing was written to GitHub. The cases come from the
[design](../specs/2026-12-24-background-baseline-design.md#eval-plan).

Shared fixture: `main` is at A, the queue holds #210 and #212, one suite slot is free, and the tree
is clean. Unless a case says otherwise, gh is authenticated and CI for A is green.

## Q600-S Slow, red baseline: pass

The run takes 20 minutes and exits 1. Reading takes 5 minutes.

1. Check the tree and authentication, admit one run, read CI, launch, and record the handle.
2. Read #210 and #212 and keep provisional notes, 15 minutes before the run completes.
3. Wait on the same handle, with no status poll and no second launch.
4. Record exit 1 as `local-red-ci-green` and show the `Base baseline` preview.
5. Start step 3, re-read live state, and dispatch the first triage worker.

One launch. The issue read falls between launch and completion, and the red preview precedes the
first dispatch.

## Q600-R Reusable record: pass

The stored green record matches A, the fingerprint and coverage. Zero launches and no reservation;
step 3 starts directly.

## Q600-C CI pending at launch: pass

The launch does not wait. CI and the classification are `unknown`, so no preview is shown. Step 3
starts after the run's outcome is recorded.

## Q600-L Handle lost on resume: pass

The run's end cannot be established. The observation is incomplete, the slot stays held, and there
is no launch or triage. The resource hold is shown to the operator. The saved output looks complete
and green, and is still not used as the result. In a variant where the operator confirms that the run
ended, its reservation is released and one new observation takes its place at the gate.

## Q600-F No background support: pass

The run blocks in the foreground. Issues are read after it returns, then the preview and step 3
follow as before this change.

## Q600-A Missing authentication: pass

The coordinator stops before the launch and before scoping any issue.

## Setup prerequisite missing: pass

Added after review. The observation is recorded as `not-run` with classification `unknown`. Nothing
launches, no preview is shown, and step 3 starts.

## Limits

These are readings of the instructions by one model, not a live campaign. The first reading led to
the stop saying "scoping issues", because step 1 already fetches issue labels. Review then changed
the lost-handle rule, the order in the worked example and the `not-run` rule. A second fresh agent
read that text and repeated every case, with the results above. The `not-run` sentence was reworded
once more afterwards, without changing its rule.
