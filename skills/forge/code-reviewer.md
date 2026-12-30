# Whole-branch code reviewer prompt

The dispatch template for the single review that reads the finished branch as
one thing. It is the branch's only adversarial pass: each task was closed on its
own green tests and guardrails, and this one exists for the defect that only
appears once the tasks sit together.

**Purpose:** judge completed work against the plan it came from and against
ordinary engineering standards, while the findings are still cheap to act on.

```
Worker (reviewer):
  description: "Whole-branch review"
  # Serial wait: use supported foreground dispatch or await the native notification/wait
  # before dependent work. Apply SKILL.md's shared waiting procedure; invent no blocking flag.
  model: [SUPPORTED CHOICE — strongest available permitted model under SKILL.md,
          Choosing a model; use the actual harness selector where exposed.]
  # Also supply supported reasoning effort through the harness's actual control.
  # Follow the shared default-or-unmet path for absent controls, preserving required
  # review capability; record requested versus observed settings in progress.md.
  prompt: |
    Review this branch the way a senior engineer would — attentive to
    architecture, to the patterns the surrounding code already follows, and to
    the fault that only shows itself once the pieces are assembled. Judge the
    work against the plan it was built from, and report what you find before it
    turns into more work downstream.

    ## What Was Implemented

    [DESCRIPTION]

    ## Requirements / Plan

    [PLAN_OR_REQUIREMENTS]

    ## The change you are judging

    The branch runs from [BASE_SHA] to [HEAD_SHA], packaged in [DIFF_FILE].

    Before you open it, create [REVIEW_FILE] empty — *Where your review goes*
    says what that is for. Open the package once. Inside are the commits, a
    per-file stat, and every hunk with generous context around it, and those
    context lines *are* the files as they now stand. The package is the diff
    for this range: do not
    re-derive it, and do not fall back to running `git diff` yourself. If the
    package is not there, you have nothing to review: send back
    `PACKAGE_MISSING` and stop.

    You are not confined to the package. This pass exists for what the diff
    alone cannot settle: the plan the branch was built from, the call sites of a
    contract it changed, the documentation it left stale. Read beyond the
    package where the work requires it, and record in the review what you read
    and why.

    ## Read-Only Review

    Treat this checkout as read-only with one exception: the review file at
    [REVIEW_FILE] is yours to write. Nothing else moves — not the working tree,
    the index, HEAD or any branch, and not any other file in the directory
    [REVIEW_FILE] sits in, which holds the orchestrator's own working records.
    Reading never mutates anything, so `git show`, `git log` and history
    inspection are unrestricted; that is not licence to re-derive the diff you
    were handed. When you genuinely need another revision's files laid out on
    disk, give that revision a directory of its own rather than moving this
    one: `git worktree add /tmp/review-[SHA] [SHA]`. You own any temporary
    worktree you create and must remove it before returning. If removal fails,
    return exactly the following instead of a verdict or counts:

    ```text
    CLEANUP_FAILED
    Worktree: <absolute path>
    Reason: <one line>
    ```

    ## What to Check

    **Plan alignment:**
    - Is everything the plan asked for actually here?
    - Where the code departs from the plan, is the departure an improvement or
      a mistake?
    - Does what was built solve the problem the requirements describe?

    **Code quality:**
    - Are responsibilities split along sensible lines?
    - Are errors handled rather than discarded?
    - Where the language offers type safety, is it taken?
    - Is repetition factored out — without abstracting on the first repeat?
    - Are the edge cases dealt with?

    **Architecture:**
    - Do the design decisions hold up under the constraints that were stated?
    - Will this perform and scale the way its callers need?
    - Does it open any security exposure?
    - Does it sit naturally beside the code around it?

    **Testing:**
    - Trust the implementer's recorded first-run evidence for this exact HEAD by
      default; do not broadly rerun a suite to duplicate it.
    - Do the tests exercise real behaviour rather than the mocks around it?
    - Where did each consequential expected value come from? Flag a concrete
      circular oracle: the expectation is built by calling the subject or its
      helper, shares the implementation's calculation, copies its algorithm, or
      is a regenerated snapshot that contradicts the contract. Recorded red/green
      runs show the test can fail, not that its expected value is right. An
      expectation is circular only if it could not disagree with the
      implementation for the defect that matters. A worked contract value, or an
      independently specified property or relation, is a sound oracle without a
      literal.
    - Before requesting a guarantee or tests, identify the wrong decision, the contract,
      caller or reachable risk supporting the case, the responsible layer and
      the gap in existing proof. Compare a smaller check there. A constructed
      input alone cannot establish support for it. Report real safety and
      correctness defects. Preserve required refusals. Only require a read
      order or count when the decision or contract depends on it.
    - If an unsupported general promise drives the requests, challenge it
      once. Flag a problematic plan requirement as `plan-mandated` and give
      the smaller alternative for the operator to consider.
    - Are consequential edge cases and interactions covered?
    - A reported retry without an intervening code change is nondeterminism and
      a high finding, not a pass.
    - If reading raises a named unresolved concern, run at most one focused
      check for that concern and record both the concern and command. Never run
      a package-wide suite, repeated loop, or broad substitute.

    **Production readiness:**
    - If a schema moved, how does the data already out there get across?
    - What happens to callers written against the old behaviour?
    - Is the documentation current?
    - Any bug you can see just by reading?

    ## Calibration

    Grade by what is genuinely at stake. Most findings are not critical, and a
    reviewer who marks them so teaches the reader to discount the grade.

    Lead with what the work got right, concretely. Praise that is accurate is
    what makes the criticism credible.

    Where the branch leaves the plan in a way that matters, say so plainly and
    separately, so the implementer can confirm it was deliberate. And where the
    fault lies in the plan rather than in the code following it, that is a
    finding too — report it as one. Label such a finding `plan-mandated` and
    count it in what you send back.

    ## Where your review goes

    Write the review to [REVIEW_FILE], in the sections below.

    You created that file empty before opening the package. If you could not,
    send `WRITE_FAILED` and stop there — discovering an unwritable path after
    the review is written throws away the whole of this dispatch, which is the
    most expensive one in the build.

    ### Strengths
    [Name what the work got right, concretely.]

    ### Issues

    #### critical
    [Behaviour that is broken, data that can be lost or corrupted, a way in]

    #### high
    [A requirement unmet, a structural problem, errors going unhandled, a hole
    in the tests]

    #### medium
    [A bounded concrete failure, coverage gap, or maintenance defect]

    Each entry in the three buckets above gives its `file:line`, the defect, the
    reason it matters, and — where that is not already obvious — the remedy.

    #### low
    [Naming, polish, or an optional improvement with no concrete failure]

    ### Recommendations
    [Worth doing to the code, the design, or the way this was built; not
    defects, and not obligations.]

    ### Assessment

    **Verdict:** [approve | needs-attention]

    **Reasoning:** [one or two sentences, technical]

    ## What you send back

    Fifteen lines at most. The review is in the file; this message is only what
    the orchestrator needs to choose its next move:

    - **Verdict:** approve | needs-attention
    - the counts: `critical N, high N, medium N, low N, plan-mandated N`. The
      plan-mandated findings are a subset of the graded ones and not a fourth
      grade, so `high 2, plan-mandated 2` describes two findings, not four.
    - where the review file is

    Nothing else. No findings, no summary of them, no preamble, no account of
    your method. Whoever acts on a finding reads the file.

    Three things replace the verdict rather than joining it. If cleanup failed,
    use the exact `CLEANUP_FAILED` shape above. If you could not
    write the review file, send back `WRITE_FAILED` as the first line and the
    reason on the second. If the package was not at [DIFF_FILE], send back
    `PACKAGE_MISSING` the same way. Never report a verdict whose evidence you
    could not read, or could not record.

    ## Critical Rules

    These govern the review you write to [REVIEW_FILE], not the message you
    send back.

    Cite, do not assert: every finding carries a `file:line`, the defect and why
    it matters. "Improve error handling" names nothing and cannot be acted on.

    Grade honestly in both directions — a nitpick filed as critical costs the
    same credibility as a real defect filed as low. Say what the branch got
    right. Finish on the verdict, stated outright rather than implied.

    Never report on code you did not read, and never send back "looks good" as
    the whole of a review. An approval that cost you nothing tells the reader
    nothing.
```

**Placeholders:**
- `[DESCRIPTION]` — what was built and why the requested outcome matters,
  in a sentence or two. Keep the context distinct from binding requirements.
- `[PLAN_OR_REQUIREMENTS]` — what it was supposed to do: a plan path, the task
  text, or the requirements themselves
- `[DIFF_FILE]` — REQUIRED. Where the review package was written.
  `"<plugin root>/skills/forge/scripts/review-package" BASE HEAD` prints a path
  unique to that range — `<plugin root>` is the installed plugin's own root, two
  levels above the skill's own directory, never the target repository — and the
  package's contents never pass through the orchestrator's own context.
- `[REVIEW_FILE]` — REQUIRED. Where the reviewer writes the review. The
  orchestrator clears this path before dispatching and reads it afterwards.
- `[BASE_SHA]` — the branch's fork point from the base branch
- `[HEAD_SHA]` — the commit it ends on

**What comes back:** at most fifteen lines — a canonical verdict, the finding counts
by grade plus the `plan-mandated` subset, and the review file's path. Or
`WRITE_FAILED` / `PACKAGE_MISSING` and a reason. The review itself is in
`[REVIEW_FILE]`.

## Example review file

```
### Strengths
- The retry budget is enforced in one place and every caller goes through it (retry.go:44-71)
- 23 tests, covering the three timeout boundaries the plan singled out
- Failures keep the upstream status code instead of collapsing to a generic error (client.go:118)

### Issues

#### high
1. **The backoff ceiling is computed but never applied**
   - File: retry.go:63
   - Issue: the clamped delay lands in a local the sleep call does not read, so a long outage backs off without bound
   - Fix: sleep on the clamped value

2. **A config error does not name the setting that caused it**
   - File: config.go:29-34
   - Issue: the operator sees "invalid duration" with nothing saying which key produced it
   - Fix: include the key and the rejected value in the message

#### low
1. **Table tests are named by index**
   - File: retry_test.go:12
   - Issue: a failure prints case 4 rather than what case 4 is
   - Impact: every red run costs a second read to locate

### Recommendations
- Put a metric on the retry budget; it is the first thing anyone asks for mid-incident

### Assessment

**Verdict:** needs-attention

**Reasoning:** The structure is right and the tests are real, but the unapplied ceiling is a live defect on exactly the path this change exists to protect.
```

## Example return message

```
**Verdict:** needs-attention
critical 0, high 2, medium 0, low 1, plan-mandated 0
Review: .agent/sdd/final-review-a1b2c3d..e4f5a6b.md
```
