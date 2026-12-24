# 0125 Review passes judge analyzer findings that a guardrail-running session collected

## Status

Accepted (2026-12-24)

## Context

Issue #605: `$detect-evil` and `$dispel` work from reading alone, although the repository's
guardrail recipe often runs linters, type checkers and scanners. `$detect-evil` is read-only, and
running an analyzer is not a neutral act. It can write a cache into the checkout, and many load
configuration or plugins from it, which is code the diff may have changed.

## Decision

1. Evidence comes only from analyzers that the guardrail recipe invokes. Nothing merely configured
   is run and nothing is installed.
2. `$quest` collects the evidence. It wrote the branch in its own run and runs the whole recipe on it
   before shipping, so one analyzer from that recipe, with the recipe's own arguments, executes
   nothing that the workflow would not. The result is a private file that the pass receives by name.
3. A pass without such a file runs an analyzer only under the three conditions `$detect-evil` already
   sets for a guardrail: it writes nothing into the working tree, changes no Git state, and executes
   no code the diff touched, analyzer configuration and plugins included. "The diff" is then everything
   the checkout changes from its base branch, whatever the target. This holds for a direct `$dispel` too.
4. Findings are limited to the diff by changed line, or by a changed unit or dependency when the tool
   reports one. A target given as paths has no diff, so those files are the limit. The rest are counted
   and not judged.
5. Each finding within that limit is confirmed or dismissed with a reason. Dismissed means that the pass
   does not act on it, for instance because a true lint finding is no security matter. The tool's severity
   decides nothing; the finding bar and severity gate stay as they are.
6. "No analyzer in the recipe", "not run", "failed" and "ran, no findings in the diff" are separate
   states, each with the observed condition, as [0025](0025-a-skip-reports-the-condition-not-the-cause.md)
   requires.
7. `$detect-evil` owns these rules; `$dispel` and `$quest` link to them. No script ships.

## Consequences

- When the recipe fails on every finding, a branch with green guardrails has none left to judge. The
  value there is a record of what was covered. Findings to judge come from analyzers that only warn.
- `$dispel` may now run an analyzer in a pass that edits nothing. It runs before the edits and is
  evidence, not a check of the result.
- A pass with no evidence file, `$trial-loop --reviewer detect-evil` included, often reports `not run`.
- A defect that the diff causes in an unchanged file is counted but not judged. The recipe still fails
  on it where the tool gates; where the tool only warns, it is missed.

## Considered & rejected

- **Do nothing.** judgment: fit. The passes keep asking for limits and categories that nothing measured.
- **Let the `$detect-evil` worker run the recipe's analyzers without conditions.** verified: in a
  scratch repository, `ruff check` 0.16.3 wrote `.ruff_cache/` into the checkout, and `pylint` 4.2.1
  executed the `init-hook` from the checkout's `.pylintrc`. The pass promises to do neither.
- **Judge by exit status.** verified: `pylint` 4.2.1 exited 1 when its `init-hook` raised an exception, and
  `ruff check` 0.16.3 exits 1 when it has findings, so one status means a crash in one tool and
  findings in the other.
- **Compare a run on the base with a run on the branch.** judgment: cost. It doubles the runs and needs a
  second checkout.
- **A reference file for the rules.** judgment: fit. There are three readers, and one is their natural owner.
- **A script that runs and filters analyzers.** judgment: complexity. Every tool has its own output and
  arguments, and picking one tool out of an arbitrary recipe is reading. It does not clear anatomy rule 2.
