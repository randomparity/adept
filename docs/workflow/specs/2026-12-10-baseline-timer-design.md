# Cancel the baseline deadline on phase completion

Issue #585 observed a completed prerequisite waiting on its remaining deadline.
The original trigger is unknown. A failed signal followed by an unconditional
wait reproduces the delay.

## Design

Keep guardrail process groups, completion-first sampling and ADR 0112 verdicts.
Use a private FIFO as the timer's input. Start the phase before opening the
FIFO read/write in the runner and opening a second, read-only descriptor while
the first is live. Launch the timer with that read-only endpoint as stdin and
close both extra descriptors in the child. Close the runner's redundant reader.
The timer's Bash builtin waits on stdin with the phase's relative timeout.
On completion or EXIT, close the sole writer before reaping. EOF wakes a reader
even if it starts late. Every phase begins with fresh endpoints.

A stronger signal would still couple reaping to signal delivery. Bash 3.2's
integer SECONDS can shorten a near-boundary phase by nearly a second. The FIFO
preserves a relative deadline without a new runtime dependency. The handshake
is internal to one runner and preserves the existing failure policy, so ADR
0100 calls for recording this choice here.

## Failure model

On macOS Bash 3.2 both EOF and read timeout return 1. State identifies the event:
while the parent still holds its writer, a timer ending after a valid timed
read indicates expiry. Closing that writer on phase completion or EXIT releases
the reader through EOF. When both finish between samples the phase still wins.
Check channel allocation, opening and child redirection separately. Preserve
unexpected timer failures that Bash can distinguish. Clean up the owned FIFO
with the private scratch directory on normal and trapped exit.

Bash 3.2 on macOS and Linux. No additional runtime dependencies.

## Verification

Inject failed PID cancellation and record any old timer reaching its surrogate
deadline. Check the prerequisite verdict, empty guardrail output, and scratch
cleanup. Retain real process timeout and near-budget success cases. Exercise
shortened cold-phase deadlines through the timed read, including macOS /bin/bash 3.2.
