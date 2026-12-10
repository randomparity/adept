# Repair baseline timer shutdown

Goal: #585 returns promptly on completed phases and preserves actual timeout behavior.
Expected implementation size: 45–95 changed lines (S) — private timer channel, cancellation fixture, timeout fixture adaptation and version bump.

## Global constraints

Bash 3.2 on macOS and Linux. No additional runtime dependencies.

## Task 1 — cancel and reap the private deadline

**Interfaces.** Keep the runner's seven arguments, file descriptors, observation fields
and shell options. The timer, owned entirely by the runner, receives one cancellation
event when the sole writer closes, or expires at the existing relative deadline.

1. focused-test: extend tests/fixtures/attunement/attunement-baseline-test.sh so failed
   one-argument cancellation lets the original surrogate timer reach its deadline.
   Verify the failing assertion on the original helper; require the same failed
   prerequisite verdict, empty guardrail log and removed private worktree.
2. Modify skills/attunement/scripts/observe-baseline to allocate and remove the
   private channel in its existing scratch directory, open it per phase and close it
   the sole writer before reaping on all shutdown paths. Give the timer only the
   read endpoint. Validate setup/redirection separately; use the runner's state
   to interpret EOF and timeout, which both return 1 on macOS Bash 3.2.
   Keep process-group handling intact.
3. Adapt the two accelerated cold-phase timeout cases to shorten the timed read;
   preserve real guardrail process timeout, near-budget completion and all old outcomes.
4. task-test-not-applicable: the manifest contains release metadata. Set
   .claude-plugin/plugin.json to 7.43.1 and run the repository version gate.
5. Run just test attunement-baseline, review the entire branch, then exercise the
   managed pre-push gate and both required remote OS legs on the candidate.
