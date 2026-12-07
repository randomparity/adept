# Label observable behavior changes — design

Issue: #547. No ADR: the section is an additive PR-body convention that no script parses, and
removing it later costs one paragraph edit.

## Problem

No skill requires a behavior change to be labeled as one. A downstream campaign audit found 3 of
61 PRs that changed what a user could observe — a flag stopped opening a browser, a fallback was
removed, a redirect began refusing scheme upgrades — inside commits typed `refactor` and PRs
titled as refactors or fixes, with the change mentioned only in body prose. With no human review
before merge, the title, commit type and a fixed body section are what an operator scans.

## Scope

An **observable behavior change** is a change to what a user or caller can observe: output, exit
code, accepted input, network behavior, a default, or an invocation's contract.

1. `skills/deliver/SKILL.md` step 2, PR-body paragraph. Every PR `$deliver` creates carries a
   `## Behavior changes` section: one bullet per observable behavior change, or the single line
   `none`. Its sources are the diff, plus the spec's Scope and the branch review's findings when
   the delivery has them. It sits above `Narrowed from issue` and the trailer, so the trailer
   stays the last line `$deliver` writes and `$quest`'s later `## Review exit payloads` append
   (ADR 0028) still follows it. On a `$quest` delivery the existing rule keeping closing
   keywords out of the body (ADR 0101) covers the section's text. The section stays current with
   the diff: a later push that adds an observable change (such as a CI repair) updates the
   section in place without altering the rest of the body, including any appended
   `## Review exit payloads`; any `pr-edit` body rewrite keeps the section present and current.
2. `skills/forge/SKILL.md` Guardrails: a commit containing an observable behavior change is not
   typed `refactor` or `style`, or any other type the repository's commit convention defines as
   excluding behavior change; it takes the convention's type for that change (`fix`, `feat`).
   A repository convention that defines its types differently governs; a repository with no
   typed convention is unaffected.
3. `skills/forge/implementer-prompt.md` step 5: the same rule in one sentence, because dispatched
   implementers make the commits and read only their prompt.

Out of scope (operator-approved exclusions): an enforcing gate or script (CLAUDE.md rule 4),
rewriting past PR titles, automatic behavior-change detection. A rule for PR title types was
cut at scope audit: no completion criterion covers titles.

Considered and rejected: a GitHub label instead of a body section (needs label bootstrap in every
target repository and is invisible in `git log`); a `!` breaking-change marker (marks breakage,
not every observable change).

## Failure model

1. Actors and deployments: an agent running `$deliver` directly or under `$quest`/`$campaign`;
   an agent or dispatched implementer committing under `$forge`; an operator reading PR titles,
   bodies and `git log` before or after merge.
2. Invariants and assets: the `Closes`/`Refs` trailer and its closing-keyword rule; the
   `## Review exit payloads` append; a repository's own commit convention.
3. Accepted failure classes: a behavior change the author does not recognise is listed as `none`
   — accepted because detection is an approved exclusion and the review still reads the diff;
   commit types whose definition a repository leaves open (such as `docs` in a repository whose
   instructions are its product) are judged by that repository's convention, not this rule.
4. Covered elsewhere: commits already pushed cannot be retyped — the harness forbids history
   rewrites and rewriting past titles is excluded.

## Success

- A `$deliver` PR body contains exactly one `## Behavior changes` section, above any
  `Narrowed from issue` heading and the trailer.
- `$forge` and its implementer prompt both state the commit-type rule with the repository
  convention precedence.

## Validation

- Contract: deliver PR-body section. Mode: task-test-not-applicable — the
  contract is instruction prose with no executable consumer; CLAUDE.md rule 4 forbids asserting
  on it. `just verify` keeps the structural gates green.
- Contract: forge commit-type rule and implementer prompt. Mode: task-test-not-applicable — same
  reason.
