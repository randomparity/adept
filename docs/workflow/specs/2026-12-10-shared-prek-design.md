# Reuse the shared prek hook during baseline setup

## Scope and success

Issue #586 and ADR 0117 govern the pre-commit step of `just hooks`, which runs
after tool discovery in `just setup`. A detached baseline must reach its guardrail
with the same executable hooks as the owning checkout. The existing pre-push
safeguards continue to protect the commit being pushed.

Resolve the pre-commit file with Git's hook-path rules, including configured
relative and absolute paths. Reject an unusable directory component before
classifying the leaf as absent. Check that a configured hooks path comes from repository or worktree scope
before either registration or reuse can authorize a pre-push write.
When the pre-commit file is genuinely absent, delegate installation to prek and
propagate its status. For an existing file, check type and executable permission
before reading bytes. Compare its full contents to the two observed default prek
version-4 forms or the direct PATH form. Require the default's embedded launcher to
identify the installed prek. Keep nonmatching contents intact and identify the path
in the failure diagnostic. The compatibility check must not run the candidate.
The setup recipe owns this decision. Attunement remains its existing caller.

## Global constraints

Bash 3.2 and BSD/GNU userland on macOS and Linux. Just 1.29 or later.
Use installed Git and prek. Keep diagnostic and repository artifacts public-safe.

## Failure model

- Actors and deployments: local developer and concurrent linked baseline checkouts
  in one developer-owned Git repository on macOS or Linux.
- Invariants: an existing pre-commit file retains bytes and mode; a refused candidate
  stops setup; an admitted hook still runs the ordinary repository commit check.
- Accepted: an independent process with write access can change a hook after
  inspection. Git and the filesystem remain the owners of that race.
- Covered elsewhere: ADR 0112 distinguishes setup failure from a guardrail verdict;
  the managed pre-push hook runs the full suite on the pushed commit.

## Threat model

- Boundary: an existing hook executable supplies untrusted bytes to the new
  eligibility check. Git supplies its effective hook path; the local operator
  controls tool installation and Git configuration.
- Control: treat bytes as data, require an executable regular non-symlink file,
  and compare the entire launcher including stage and argument forwarding.
  A marker or executable permission alone cannot establish compatibility.
- Exposure: diagnostics identify the candidate path. No candidate shell code runs
  during inspection. Setup trusts the installed Git and prek.
- Concurrent malicious replacement by another same-account writer is outside the
  repository's protection. Standard setup cannot revoke that writer's filesystem access.

## Validation

Start with a detached linked fixture sharing a standard shim and exercise the normal
setup path. Observe the failure, then verify setup success, hook bytes and mode, and
a real commit-hook invocation. Independently, on the prepared macOS host, run
the baseline observer with real setup and the repository guardrail at one commit.
A refused hook must produce setup failure, local not-run, and an empty guardrail log. Cover absent destinations, all three launcher forms,
modified bodies, custom wrappers, non-executable and unsafe destinations, Git's
configured hook path, and rejection of a foreign pre-push hook.
