---
name: attunement
description: "Discover and record a repository's instructions, default branch, working- tree state, guardrail commands, GitHub authentication, decision-record coupling, and parallel-work context before changing code. Use when starting implementation, issue, pull-request, shipping, or campaign work."
---
# Preflight: Discover the Working Environment

Discover and record the repo environment before touching code or switching
branches. Record every finding in the task plan — later steps (`$spellcraft`,
`$forge`, `$deliver`) depend on `BASE_BRANCH` and the guardrail commands
discovered here. When invoked under `$campaign`, report `BASE_BRANCH` and the
guardrail commands back to the orchestrator, which records them in the campaign
manifest — the orchestrator is the manifest's sole writer, and the manifest
outlives the task plan across a fresh-session resume.

If you are running as part of a larger workflow (e.g. `$quest`),
completing preflight means proceed to the next step, not stop. Stop only on a
genuine blocker you have named.

## 1. Read the repo instructions

Read `AGENTS.md`, `CLAUDE.md`, and any nested instruction files that apply to
the files you will touch. If those instructions name an installed language
reference for the files' language (Python, TypeScript, Rust, Bash, or GitHub
Actions), read that reference before writing code — it holds the strictness and
supply-chain rules that are no longer inline in `AGENTS.md`.

Record the repository's declared contract seams and reference implementations as
`CONTRACT_SEAMS` and `REFERENCE_IMPLEMENTATIONS` in the task plan, each entry with the path or
module the instructions name and the guard command, if any, that holds them in parity. Record
`none declared` when the instructions are silent; never infer a seam from directory names. The
rules that follow from these records live in
[contract seams](../../references/contract-seams.md), not here.

Before invoking a helper, including step 2's detector and resolver, apply step 5's
prerequisite validation to that invocation. Extend the inventory as later task commands
are discovered; do not wait until step 5 to check an earlier operation's dependencies.

## 2. Record architecture context

From the target checkout, run `"<plugin root>/skills/attunement/scripts/detect-host-architecture"`. `<plugin root>` is
the installed plugin's own root — the directory two levels above this skill's own directory,
which the harness names when it loads the skill. Substitute it before running the command; it
is never the target repository, which has a `scripts/` of its own. Capture the script's stdout
and exit status even when it returns 2 or 3; do not merge stderr into the payload and do not
evaluate the payload as shell code. Accept only these status/payload pairs, carried by
stdout's first line:

- exit 0 with `ok<TAB><normalized>`;
- exit 2 with `unsupported<TAB><raw-or-empty>`; or
- exit 3 with `detection-failed<TAB><reason>`.

Unsupported Bash-representable text uses `%q` so it remains observable without adding
fields, records, or terminal control sequences. Never evaluate that representation as
shell code. The detector assumes the resolved `uname` is the operating system tool and its
output is text; shell variables cannot retain binary NUL bytes. Anything else is a
malformed detector result and stops preflight with the observed status
and a request to repair the installed preflight package. Render `HOST_ARCHITECTURE` as the
normalized value, `unsupported (<raw-or-empty>)`, or `detection failed (<reason>)`.

The status line is not the whole payload. After it, on every exit path, the same
detector emits eight one-sided records in the same `KEY<TAB>VALUE` shape:

- `HOST_SHELL` — family and version of the shell that invoked the detector (the
  tool-call shell), read from the invoking process and the interpreter's own
  version variable. Never from `$SHELL`: that is the login shell, a third shell
  distinct from the tool-call shell and from a script's shebang interpreter.
- `HOST_USERLAND` — `gnu` or `bsd`, derived from the userland's tool behaviour
  (`sed --version`, corroborated by `date -d`), since the OS name alone is not
  actionable.
- `HOST_TOOL_STEERING` — names only, never values, of the tool-steering
  environment variables that are set (`RIPGREP_CONFIG_PATH`, `GREP_OPTIONS`,
  `GIT_CONFIG`, `LC_ALL`, `LANG`, and any `GH_*`), or `none` when no such
  variable is set.
- `HOST_FS` (stable) records the filesystem types for the worktree root and effective temp
  directory. The detector uses TMPDIR when set and otherwise the platform temp directory.
- `HOST_FS_FREE` (volatile) records available bytes and free inodes for both directories.
- `HOST_CAPACITY` (stable) records logical CPUs and total memory rounded down to a power of
  two in GiB, with a minimum bucket of one GiB.
- `HOST_KERNEL` (stable) records the kernel family, numeric release prefix and observable
  virtualization or container marker.
- `HOST_MOUNTS` (stable) records the sorted set of filesystem types and whether a mount
  root is non-path. Darwin leaves the root observation unknown.

Copy each of these five classified lines from this invocation into the task plan, preserving
partial `unknown` values and zero counts. Windows and WSL report unknown substrate fields.

These are one-sided observations: unlike architecture they resolve against no
declared counterpart, so they earn no resolver and no precedence table — a
record line each, beside `HOST_ARCHITECTURE` in the task plan. They fail open:
an unobservable fact records the explicit marker `unknown` (or `none`) and
preflight continues; only the first line's exit status gates anything, exactly
as the pairs above define. Values of steering variables are omitted by design —
they hold host-private paths and credentials.

**Attunement records; skills branch.** Keep policy out of the detector: what a
record implies belongs to the skill that consumes it. `HOST_USERLAND=bsd` is a
record here; the rule that follows from it lives in the installed bash language
reference. `HOST_SHELL=zsh 5.9` is a record here; quest-log's rule that its
tracker recipes run in Bash, never zsh, binds against that fact there. A
detector that accumulated every consumer's rules would make this step larger
than the rest of the skill combined.

Each agent then applies its native applicable-instruction precedence to the project-local
instruction and policy files read in step 1. Those effective files are authoritative for
target architectures. Record every effective target declaration in
`TARGET_ARCHITECTURES`; record `none declared` when effective policy is silent. Never infer
a target from the host, discard a declared target because it differs from the host, or use
an overridden declaration. Contradictory effective declarations remain unresolved.

Pass the detector status and value, the target state (`conflict`, `none`, or `declared`),
and each preserved declaration as a separate argument to
`"<plugin root>/skills/attunement/scripts/resolve-architecture-context"`, resolved the same
way. Use its `HOST_ARCHITECTURE` and `TARGET_ARCHITECTURES` records and its final
`ARCHITECTURE_RELATIONSHIP` record as one context result. The resolver implements this
first-match table:

| Priority | Condition | Value |
|---:|---|---|
| 1 | Effective target declarations contradict | `unresolved-target-conflict` |
| 2 | Host is unsupported or detection failed | `host-unresolved` |
| 3 | No effective target is declared | `no-target-declared` |
| 4 | Host is in the effective target set | `included` |
| 5 | Host is not in the effective target set | `different` |

For membership only, normalize recognized target aliases with the detector's mapping;
preserve the original declarations in `TARGET_ARCHITECTURES`. The same membership rule
applies to singleton and multi-target sets.

Retain that complete result in the task plan or durable workflow state before any
architecture-sensitive generation, build, or verification, and retain them for later
operations. Architecture-insensitive work may continue when the host is unresolved.
Sensitive work stops with the detector's actionable diagnostic when the host is
unresolved, and target-sensitive work stops for project-owner clarification when targets
conflict or a required target is not declared. A host/target difference is valid context,
not an error. Cross-compilation, emulation, and multi-architecture CI are outside
preflight's scope.

## 3. Discover the default branch

Store it as `BASE_BRANCH`; do not assume `main`. Prefer
`gh repo view --json defaultBranchRef`, falling back to `git remote show origin`
if needed.

## 4. Inspect the working tree

Run `git status --short --untracked-files=all`. If unrelated local changes
exist, stop and ask the user how to proceed. Do not stash, discard, or
overwrite user work without explicit approval.

## 5. Discover the local guardrail commands

Before the first commit, discover the repo's check suite. Use repo docs, build
manifests, workflow files, and common targets such as `just ci`, `make`,
package scripts, `pyproject.toml`, `Cargo.toml`, or `.github/workflows/`.
Record the exact commands in the task plan. Note which checks CI hard-gates
**individually** vs. only via an aggregate recipe — a guard added to an
umbrella `ci` target may not gate PRs if CI calls the sub-recipes directly.
Separate iteration checks, assembled-branch integration checks, the full local
suite, mandatory push hooks, and CI. Inspect the effective installed hook as
well as its installer and target to establish whether it runs the full suite,
what object it tests, and whether it blocks a failed push; its name proves none of
these. Name the owner of final full local verification before scheduling it:
the mandatory full hook when it covers the pushed candidate, otherwise an
applicable earlier result or an explicit final run. Record any repository rule
that requires a separate full run even when the hook covers the same candidate.

Where the repo keeps an ADR index, also determine whether a gated check couples
the two — an ADR file requiring a matching index row, or the reverse. Read the
recipe rather than trusting its name; the guard is often a script the recipe
calls. Record a `coupled` / `not coupled` verdict beside the commands, and report
it to the orchestrator under `$campaign`. Step 7, `$spellcraft`, and `$campaign`
step 6 all branch on that coupling verdict.

Beside each command, record three facts the command line alone does not carry:

**Cost.** Record the approximate wall-clock time as an **observed duration**
— measured from an actual run of the command during this preflight or its
caller's work — or an explicit `unknown` when the command has never run. Do
not record a recommended timeout instead: a timeout budget is caller policy
layered on top of a measurement, and an unrun command has no observed duration.
`unknown` tells the reader to bound the first run generously; a duration tells
them what every later run costs. Update the entry when a later run replaces
an `unknown`.
Record cost and coverage separately for each phase and hook; a fast focused
check does not inherit the full suite's coverage or duration.

**Prerequisites.** Build a task-scoped inventory from the invoked installed helpers
and their called helpers, effective repository instructions, and selected guardrail
recipes and their commands. Include required tools, declared version floors, the script
interpreter, one-time setup such as hooks, and credentials or services the command needs.
A repository setup recipe covers that repository's tools; it is not a complete inventory
of an installed skill's dependencies. Commands documented as optional retain their
existing fallback or `unknown` behavior; do not promote them to mandatory holds.

Before dependent work, verify command availability in the execution context that will
run it (for example, `command -v` in that shell and PATH). Check the interpreter selected
by the actual invocation: an explicit interpreter argument, a direct shebang path, or
PATH resolution for an `env` shebang. Record its resolved path and version separately
from `HOST_SHELL` and `$SHELL`; neither establishes the script interpreter's version.
Use supported, non-mutating version probes and compare against the floor declared for
that dependency by its applicable instructions or recipe. Compare version components
using the tool's version rules, not string ordering. Do not invent a floor when none is
declared or transfer a tool-call shell's version to the helper's interpreter.

In the private task plan or existing durable workflow notes, record each dependency's
source and dependent operation, resolved command/interpreter, observed version and
probe result, declared floor (or `none declared`), and availability/compatibility verdict.
Record an unavailable or unverifiable version explicitly; it cannot satisfy a declared
floor. Keep host-specific resolution paths private and redact them in public summaries.
Reuse evidence only while its invocation, requirements and execution context still apply;
recheck affected entries after a relevant change such as PATH or interpreter selection.

When required availability or compliance with a declared floor cannot be verified, use a
documented equivalent only when it preserves the required behavior and the actual caller
supports selecting it. Verify the equivalent's availability and applicable floor, and
record the documentation, chosen invocation and preserved behavior. A similarly named
tool or an alias unseen by the helper is not evidence of equivalence.

Without a verified usable equivalent, name the dependency, failed requirement, dependent
operation and actionable installation or PATH remedy (including the needed floor when
declared). Stop that operation and work depending on it; continue independent work that
needs none of the unmet prerequisites. Never skip a required safety check or substitute
a weaker check to proceed. Do not install tools or run a setup/install target without
applicable existing authorization; otherwise leave that remedy for the operator.

**Known landmines.** Behaviors that look like failures but are not. A managed
pre-push hook that re-runs the whole check suite in an isolated worktree can
outlast a two-minute default tool timeout — that is slowness, not a hang, and
re-invoking after an apparent timeout restarts the suite instead of ending
it. Repo instruction files often name such hazards; carry them into the
record so a reader of the task plan does not have to find them there.

**Verification results.** In this same task plan or durable workflow record,
carry each result that later work may consult: tested commit/tree, paths and
content identity of relevant dirty or untracked inputs, exact command and
scope, exit status and output reference, environment and target, and observed
duration. Record no result for a command that has not run; keep its cost as
`unknown` until measured. On resume, compare these facts with current inputs
and scope using [true-seeing](../../references/true-seeing.md) before making a claim or
reusing a baseline. Missing facts do not establish applicability; failed,
cancelled, incomplete, and flaky results cannot support a passing claim.

Also identify mandatory per-PR edits shared by concurrent branches: paths that
a repository rule requires every pull request to change, such as release
metadata. Record each path, its governing rule, its value or ordering
constraint, and how a moved base can make an assigned value stale. Under
`$campaign`, return these facts to the orchestrator for row-specific
assignment; do not assign the values here.

Before the first build, check prior art for exactly these facts. Search
`docs/solutions/` for tooling-involved records (`rg -li '<tooling keyword>'
docs/solutions/`, then scan the hits' frontmatter tags) — `$grimoire` fills
that directory, and its record format carries a tooling slot in `tags` for
precisely this read. This is the compounding loop `$detect-curse` runs before
investigating a failure, applied before anything goes red. No hit is a normal
result and costs one command — as is no `docs/solutions/` at all.

### Observe the base-tip guardrail

After discovery, pin the full commit SHA of the freshly fetched canonical base branch tip.
Keep any discovery-only placement check read-only. For quest and campaign only,
apply the [project goal check](../../references/project-goal.md) at that tip before
baseline setup, launch or reuse. A hold returns to the caller immediately.

When the caller supplies a completed base-tip observation, compare it with this
SHA, a current capture for the equivalent prepared environment and the
[baseline reuse rule](../../references/true-seeing.md#reusing-a-base-tip-baseline).
Carry an applicable observation and its verdict into the task plan for forge; skip only
the repeated baseline run. If current applicability cannot be established, observe anew.

When the caller permits execution,
run the repository's full **local** guardrail once in a new detached worktree at that SHA.
Read the recipe, setup and prerequisite instructions from that commit. Use the repository's
authorized setup recipe, including its documented hook and host effects. If no setup is
prescribed, use the shell no-op `:`. Separate the prerequisites for **running setup** from
those setup supplies. Verify the former before setup and the latter inside the prepared
worktree, including the guardrail entry point. A missing required permission, unavailable
base, setup prerequisite or full command records `local: not-run (<reason>)` and an unknown
classification. Continue the independent CI read when the commit is known.

Select the CI workflow(s) that step 5 identified as verifying that guardrail. Use the
canonical GitHub repository and host and the applicable branch/event context at this SHA.
For example, for a push workflow on the base branch use the following per workflow:

```sh
gh run list --repo "$repo" --workflow "$workflow" --branch "$base" --event push \
  --commit "$sha" --limit 1 --json headSha,headBranch,event,status,conclusion,databaseId,attempt
```

Require the returned SHA and context to match and retain the run ID and attempt. Use
`green` for completed success and `red` for completed failure. Missing or pending evidence,
an inconclusive conclusion, an unreadable response or an ambiguous workflow selection yields
`unknown`. Across applicable workflows, an unknown makes the CI observation unknown,
otherwise any red makes it red, otherwise it is green. An empty set is unknown.
Keep read failures and their causes visible. Look up CI without waiting for a pending run.

Choose the external parent used for repository worktrees (configured location, otherwise
the repository's sibling worktree directory). Resolve it physically outside the repository's
checkouts and create it if needed and authorized. Create separate setup/diagnostic and
guardrail logs in a private directory outside those checkouts. Pass only the trusted shell
commands selected from the pinned base. CI data and command output never supply command text.
Each phase starts in a fresh shell. Run the state-changing setup or installation once. If
the repository documents a shell activation, apply it in the prerequisite shell before its
checks and again in the guardrail shell before its command. Source the activation on its own
line so errexit applies inside the sourced file. An activation on the left of `&&` can mask
an early failure. For example, prepare this prerequisite argument for a documented activation:

```sh
prerequisites='. ./project-env
command -v just'
```

Use a fresh owner-only directory for this invocation's logs, with an absolute
`private_log` and its unused sibling `"$private_log.capture"` reserved for this run.
Invoke the installed helper from the repository. In its last argument, place capture
preparation inside the command substitution between the trusted activation and guardrail
command. This example uses `. ./project-env` and `just verify`; supply the actual approved
commands, omitting the activation line when none is needed. Quote the resolved installed
detector path as one Bash argument inside the substitution. Keep capture preparation there;
the caller's variables, positional
arguments and exported project environment remain available to the original phases.
The substitution prints an empty fragment when preparation is unavailable.

```bash name=baseline-host-capture
"<plugin root>/skills/attunement/scripts/observe-baseline" \
  "$sha" "$worktree_parent" "$cost" "$ci" "$setup" "$prerequisites" \
  ". ./project-env
$(
  set -- "$private_log.capture" "<plugin root>/skills/attunement/scripts/detect-host-architecture"
  if [[ $1 == /* && $2 == /* && -x $2 ]] && (umask 077; mkdir "$1"); then
    printf 'if [[ $- != *m* ]]; then
  (
    (
      set -- %q %q
      umask 077
      exec 2>"$1/diagnostic"
      if "$2" >"$1/partial"; then set -- "$1" 0; else set -- "$1" "$?"; fi
      case $2 in
        0|2|3) mv "$1/partial" "$1/ready.$2" ;;
      esac
    ) </dev/null >/dev/null &
  ) || :
fi' "$1" "$2"
  fi
)
just verify" 2>"$private_log" 3>"$guardrail_log"
```

Bash's `%q` binds both paths before activation. The short-lived launcher keeps the probe
out of the guardrail's job table, so a bare `wait` can return independently. If activation
enables job control, the fragment skips capture to preserve the existing process group.

The phase runner cleans up remaining processes when the guardrail exits or times out.
After the helper returns, accept only a completed `ready.<status>` file from this run's
reserved directory whose status and payload pass step 2. Keep its four stable lines and
[host fingerprint](../../references/true-seeing.md#reusing-a-base-tip-baseline) with the
private baseline. Without a valid completed capture, record the fingerprint as unavailable.
Remove this run's scratch capture files and directory after retaining the evidence.

Use the observed full-command cost rounded **up** to whole seconds (at least one), or
`unknown`. The guardrail gets three times that cost, or 1,800 seconds for unknown. Cold setup and
prerequisite checks each get their own 1,800-second allowance. The helper samples completion
every 0.1 seconds. If the command and timer both finish between samples, the completed command
provides the verdict. Scheduling can extend this interval.
Allow the enclosing call sufficient time for setup, checks, the guardrail and cleanup.
Keep its original handle until completion. A tool yielding the handle is no timeout.
`$campaign` alone may run this call in the background, after step 6's authentication check, and read
issues meanwhile; see [its worked example](../campaign/SKILL.md#scope-issues-while-the-baseline-runs).
Every other caller runs it in the foreground.
The child shell uses Bash with errexit, nounset and pipefail; pass an explicit interpreter
when the repository requires one. Keep setup-produced files required by the command.
If the helper itself fails, retain its diagnostics and report the incomplete observation.

In step 5's verification record retain the base SHA, command and output reference, setup and
prerequisite verdicts, CI run evidence, local and CI states, classification, guardrail exit
status, failure count, elapsed seconds and timeout budget. Read the runner summary from the
guardrail-only log for failure count, zero for a completed green command, and `unknown` if no tally is established.
An unstarted run has unknown guardrail exit and duration. A timed-out run has elapsed time
and unknown guardrail exit. Only a completed command updates the observed full-command cost.
Read `both-red` as a failing base on both sides and `local-red-ci-green` as host divergence.
`both-green`, `local-green-ci-red` and `unknown` preserve the other comparison outcomes.
Keep the details private under the existing verification-result rules.

## 6. Confirm gh authentication

Confirm `gh` is authenticated enough to read the issue and later create a PR.
If authentication is missing, stop with the exact command the user should run.

## 7. Detect parallel-run context

Run one unconditional probe here, whether or not you were told you are one of several
agents: `git worktree list`, and step 4's already-captured
`git status --short --untracked-files=all` result (no second status call). Record a new
one-sided line in step 2's `KEY<TAB>VALUE` shape:

- `SHARED_TREE` — raw counts, not a judged verdict: `siblings: <n> (<branch names, or
  none>); pre-existing dirty or staged paths: <yes|no>`. `git worktree list` always
  includes this session's own working tree; exclude the row whose path equals your own
  working directory (`pwd -P`) before counting `n`, since it is not a sibling. A row with
  no branch (e.g. `(detached HEAD)`) still counts toward `n` and is listed as
  `(detached HEAD)`. The dirty/staged half reflects step 4's read time, not step 7's —
  it may be stale by however long steps 4-6 took. If either half cannot be determined,
  that half alone reads `unknown` (e.g. `siblings: 2 (...); pre-existing dirty or staged
  paths: unknown`); record the whole line as `unknown` only when the probe itself cannot
  run (e.g. `git worktree list` errors). Fails open like step 2's records — `unknown`
  never blocks attunement. The counts cannot attribute a sibling worktree or dirty state
  to a cause — this session's own resumed work, another agent, a stale worktree — so the
  record states the observation only, leaving attribution to the downstream reader.

No policy attaches to this record: the disclosed-case bullets below are unchanged, byte
for byte. What the counts imply in the undisclosed case is `$quest`'s and `$forge`'s own
future work, the same as "Attunement records; skills branch" above (SKILL.md:69) already
argues for step 2's records.

If you were dispatched as one of several agents working sibling issues
concurrently, honor what the orchestrator handed you:

- Use the **ADR / migration numbers it assigned**. Do not pick "next free" —
  parallel agents all read the same "next free" and collide on ADR and
  migration filenames. If no number was assigned and you need one, ask the
  orchestrator rather than guessing.
- Stay strictly within the **file scope** you were given; do not edit files
  another agent owns, even to fix an adjacent nit — flag it instead.
- **Leave an ADR index alone** (e.g. target-repository: `docs/adr/README.md`). Write only
  your own ADR file and report `index row pending`; the orchestrator owns the row.
  Rows appended by parallel agents conflict even when their numbers are disjoint,
  because git conflicts on adjacent insertions.
  **Unless a check gates the index** — the gate outranks the run type because the row is
  a merge precondition and this rule is a convention. Take the coupling verdict
  from your dispatch prompt if the orchestrator supplied one, and otherwise run step 5's
  coupling check yourself; only a check that individually blocks the commit or the merge
  counts — whether CI hard-gates it or a local hook such as pre-commit does — not one
  reachable solely through an umbrella recipe. Where such a check enforces "one index row per ADR
  file", withholding the row puts your own stop condition out of reach: the
  check stays red until the row exists, and the orchestrator appends only
  rows whose PRs have merged — the merge that check is blocking. Add your own
  single row in your own PR then, matching the length and tone of the rows around
  it; where the table carries a `Status` column, give its cell the same value as your
  record's own `## Status` — such a guard often compares the two. Touch no other row
  and do not reflow the table; the orchestrator's serial-merge branch refresh
  (`$campaign` step 6) reconciles the adjacent-insertion conflicts between siblings.
- Expect generated-doc and snapshot files to be cross-agent conflict zones; keep
  your edits to them minimal and additive.
