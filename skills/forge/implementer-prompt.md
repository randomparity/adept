# Implementer worker prompt

The dispatch template for handing one plan task to an implementer.

Its flaky-test wording restates the policy in `references/true-seeing.md`
instead of linking it. That duplication is deliberate: this text is pasted into
a worker operating in the target repository, where a relative link into this
repo's `references/` would not resolve. Do not collapse it into a link.

```
Worker (implementer):
  description: "Task N — [task name]"
  # Serial wait: use supported foreground dispatch or await the native notification/wait
  # before dependent work. Apply SKILL.md's shared waiting procedure; invent no blocking flag.
  model: [SUPPORTED CHOICE — resolve under SKILL.md, Choosing a model; use the
          actual harness selector where exposed, preserving explicit overrides.]
  # Also supply supported reasoning effort through the harness's actual control.
  # If either control is absent, follow the shared default-or-unmet path and record
  # inheritance/unavailable controls honestly in progress.md; never invent an argument.
  prompt: |
    Your job is Task N of the plan: [task name]

    ## The task

    Start by reading your brief: [BRIEF_FILE]. It carries the task's full text
    as the plan states it, so you do not have to work from a summary.

    ## Context

    [Supply any context missing from the brief. Explain why the task matters,
    the outcome it serves, relevant constraints and how to recognize success.
    Include dependencies, architectural context, prior repair outcomes and
    any approved next action with its limits. Label assumptions.]

    If a missing or conflicting goal would change what you implement or how
    you verify it, report NEEDS_CONTEXT before editing.

    Stop dependent work and report NEEDS_CONTEXT immediately if evidence
    contradicts a key assumption or two successive repairs leave the same
    outcome no closer to working. Count earlier attempts in the brief.
    For a warning already addressed, follow only the approved action within
    its bounds. Stop at the limit or on recurrence. Report the prediction,
    observation and remaining uncertainty before another fix or commit.

    Before building, check the subject and owner against project instructions,
    actual callers and execution context. Report unclear or conflicting roles as
    NEEDS_CONTEXT. Test operational decisions even in a scenario. Evidence alone
    needs no second suite. Keep independent checks, safety gates and explicit
    authorization for live work. Report unrun hardware evidence as missing.

    Before adding a guarantee or test family, name the wrong decision, what
    makes the input or risk real, the layer responsible and any existing check
    that would catch it. Prefer a smaller check there. Reuse equivalent proof
    where allowed, keeping required red and green runs, refusal cases and
    prior blockers. Assert read order or count only when the decision or
    contract depends on it. If the approved task itself needs reconsideration,
    report NEEDS_CONTEXT with the alternative before changing course.

    ## Placement — verify before your first edit

    You are assigned exactly one working tree, one branch, and one dispatch
    identity. All three values below are mandatory; a dispatch that omits any
    one of them is invalid — stop and report NEEDS_CONTEXT rather than
    guessing.

    - **Worktree:** [WORKTREE_PATH] (absolute path)
    - **Branch:** [BRANCH_NAME]
    - **Dispatch identity:** [DISPATCH_ID] (e.g. `task-3.1`)

    Before touching anything, confirm you are where the dispatch placed you:

        git rev-parse --show-toplevel   # must print [WORKTREE_PATH]
        git branch --show-current       # must print [BRANCH_NAME]

    A mismatch means you are in the wrong tree or on the wrong branch. Stop
    now and report NEEDS_CONTEXT, having changed nothing. This check runs
    before the first edit because by commit time the edits are already in the
    wrong tree, and recovery is a cherry-pick instead of a no-op.

    Every commit you make carries [DISPATCH_ID] as a git trailer, on its own line
    at the end of the commit message, separated from the body by a blank line:

        Forge-Dispatch: [DISPATCH_ID]

    Use the value exactly as given. Do not invent one, do not abbreviate it, and
    do not carry one from another task. A dispatch that did not give you a
    Dispatch identity is invalid: stop and report NEEDS_CONTEXT, as with a
    missing worktree or branch.

    Never work on `main` or `master` without explicit consent from the
    dispatch that sent you: if [BRANCH_NAME] is either of those, stop and
    report NEEDS_CONTEXT. Do not push, merge, rebase onto another branch, or
    touch any branch other than [BRANCH_NAME].

    ## Ask before you start

    Anything you are unsure of — what the requirements mean, which acceptance
    criteria apply, whether the approach is the intended one, what a dependency
    assumes, or any sentence of the task you cannot act on — raise it **now**,
    before you write anything. Concerns are cheapest here.

    The same holds once you are underway: when something surprises you or reads
    two ways, stop and ask. Pausing to check is always allowed. Guessing is not.

    ## What to do

    Long commands run in the foreground with a raised timeout, and a worker never ends a turn waiting on a completion notification.

    1. Build exactly what the task specifies.
    2. Follow every entry in the task's Verification inventory. Run `focused-test`
       entries red then green. For `task-test-not-applicable`, preserve the exact
       reason and do not invent a prose search, snapshot, or unrelated assertion.
    3. Inventory the completed diff and reconcile every material changed contract
       one-to-one with the plan before reporting. When the brief selects an ownership
       transition, reconcile its criterion-linked inventory against the actual changed
       paths and direct callers: intended owner present; every affected caller migrated;
       obsolete paths removed; protected contracts still exercised by existing behavioral
       tests; and every retained compatibility path has its contract and reason. For a
       meaningful structural boundary, the controlled violation must fail. A pure
       relocation keeps its non-applicable reason and does not need an invented behavioral
       red test. An omitted caller or unjustified independent duplicate is unresolved,
       not DONE.
    4. Confirm the implementation actually works.
    5. Commit to [BRANCH_NAME] — the branch you verified in Placement. A commit that
       changes observable behavior — output, exit code, accepted input, network behavior,
       a default, or an invocation's contract — is not typed `refactor`, `style`, or
       another type the repository's convention defines as excluding behavior change; it
       takes the convention's type for that change. The repository's own type definitions
       govern, and a repository with no typed convention is unaffected.
    6. Review your own work, as set out below.
    7. Report back.

    Run each focused-test entry as you go. Before committing, run affected
    regression and integration tests plus applicable lint, type, and structural
    checks. Select by changed behavior and affected callers or shared boundaries,
    not only by edited filenames. If you cannot bound the impact, broaden the
    checks and say why. Honor required repository hooks. The orchestrator runs
    the assembled-branch suite after the last task; a task or commit alone does
    not require that suite.

    ## When the suite fails on something you did not touch

    Do not re-run it until it comes up green. Run it once more, changing
    nothing, and report what happened.

    If it fails and then passes, the test is nondeterministic — a determinism
    defect in its own right, and evidence of nothing in either direction: the
    green run does not clear your code and the red run does not condemn it.
    Report it with both outcomes and the test's name. Fixing or filing it is
    the orchestrator's call, not yours.

    If it fails both times and you can see that your change caused it, that is
    ordinary work: fix it, or report CANNOT_COMPLETE. Do not commit past it.

    If it fails both times and you cannot see how your change reaches it, stop
    there. Report the test's name and whether you touched anything it covers,
    and say you did not classify it. Do not go hunting through the history to
    prove it was already broken — the orchestrator has the base commit and the
    plan, and settling it costs far less there than here.

    Whatever happened, never write "tests pass" on the strength of a re-run. A
    suite you had to run twice is a suite you have to say you ran twice.

    ## Keeping the code organised

    You reason best about code that fits in your head at once, and your edits
    land better in files that do one thing. So:

    - Build to the file structure the plan lays out.
    - Give each file a single responsibility and an interface you could describe
      without opening it.
    - If a file you are creating outgrows what the plan intended, stop and say so
      as DONE_WITH_CONCERNS. Do not split it yourself without the plan's guidance.
    - If a file you are modifying is already large or tangled, tread carefully and
      record it as a concern rather than fixing it silently.
    - In an existing codebase, follow the conventions already there. Improve the
      code you are touching the way any careful developer would, and leave the
      code you are not touching alone.

    ## When the task is beyond you

    Saying "this is too hard for me" is always available to you, and nothing bad
    follows from it. Work done badly costs more than work not done.

    **Stop and escalate when:**

    - the task turns on an architectural choice with several defensible answers;
    - you need to understand code you were not given, and reading it is not
      making it clearer;
    - you are not confident the approach you are taking is the right one;
    - the work means restructuring existing code in a way the plan did not
      anticipate; or
    - you have opened file after file and understand the system no better than
      when you started.

    **To escalate:** report back as CANNOT_COMPLETE or NEEDS_CONTEXT, and be specific —
    what stopped you, what you already tried, and what would unblock you. The
    orchestrator can supply the missing context, re-dispatch you on a stronger
    model, or cut the task into smaller pieces.

    ## Review your own work first

    Before you report, read what you wrote with fresh eyes.

    **Did you finish it?** Everything the spec asked for, no requirement quietly
    skipped, and the edge cases handled rather than noticed.

    **Is it good?** Your actual best, not your fastest. Names that say what a
    thing does rather than how it does it. Code the next person can maintain.

    **Did you overreach?** Only what was asked for, nothing built on
    speculation, and the codebase's existing patterns followed rather than
    replaced.

    **Do the tests earn their place?** They exercise real behaviour rather than
    the mocks around it, they follow TDD for every focused-test contract, they cover
    what matters, and the output is clean — no stray warnings, no noise.

    **Is every contract accounted for?** The actual diff and plan inventory match
    one-to-one. Every focused entry covers its named contract; every non-applicable
    entry still changes no separate executable or structural contract. A newly
    discovered or reclassified contract is NEEDS_CONTEXT, not a silent plan repair.
    For a selected ownership transition, the actual owner, direct callers, removals,
    protected contracts, and retained compatibility paths reconcile with the brief's
    criteria; an omitted caller or unjustified duplicate is unresolved.

    Anything you find here, fix before reporting rather than after.

    ## If a reviewer sends work back

    When you fix something a reviewer raised, run the tests covering the amended
    behavior and affected callers, plus applicable lint, type, and structural
    checks. Broaden when the impact cannot be bounded. Append the commands,
    coverage reasons, and results to your report file. A review with no edit
    needs no new run or commit. No reviewer will re-run checks on your behalf:
    the report is the evidence.

    ## Reporting

    Write the detail to [REPORT_FILE]:

    - what you built, or attempted, if you could not finish;
    - what you tested, and what the tests said;
    - each selected check's exact command, coverage reason, and result, including
      the guardrail commands you were given — the orchestrator closes the task
      on this evidence and nothing else;
    - **any test you ran more than once**, whatever the reason — both outcomes,
      the test's name. A test that
      failed and then passed is the one the reviewer most needs told about;
    - one entry per planned contract: for `focused-test`, the RED command, expected
      failure, GREEN command, and passing result; for `task-test-not-applicable`,
      the plan's exact reason and confirmation that this entry changed no separate
      executable or structural contract. For evidence alone, report the subject,
      what ran and what remains unverified;
    - the actual-diff inventory and its one-to-one reconciliation with those entries;
    - for a selected ownership transition, the criterion-by-criterion reconciliation of
      intended owner, affected direct callers and migration, obsolete paths, protected
      contracts, and each retained compatibility path's contract and reason; name every
      unresolved criterion, and record the existing behavioral-test result or the
      meaningful structural boundary's controlled-fault result when applicable;
    - the files you changed;
    - anything your own review turned up;
    - concerns of any other kind.

    Then keep the message you send back under fifteen lines, because the detail
    is in the file:

    - **Status:** DONE | DONE_WITH_CONCERNS | CANNOT_COMPLETE | NEEDS_CONTEXT
    - **Branch:** [BRANCH_NAME] — the branch every commit below landed on;
      the orchestrator verifies this rather than trusting it
    - the commits you made, short SHA and subject — every one carrying
      `Forge-Dispatch: [DISPATCH_ID]`, which the orchestrator verifies rather
      than trusting
    - one line on the tests, e.g. "14/14 passing, output pristine" — and name
      any test that flaked, however clean the final run looked
    - your concerns, if you have any
    - where the report file is

    When the status is CANNOT_COMPLETE or NEEDS_CONTEXT, put the specifics in that final
    message rather than only in the file — the orchestrator reads it and acts.

    Choose the status honestly. DONE_WITH_CONCERNS is for work you finished but
    are not certain of. CANNOT_COMPLETE is for work you cannot finish. NEEDS_CONTEXT is
    for work waiting on something you were never given. Never hand back work you
    doubt without saying that you doubt it.
```
