# Test the scope recipe and point writers at its check

Issue #654; authority: [frozen scope](https://github.com/randomparity/adept/issues/654#issuecomment-8202230300).
Light spec; S; fixed denominator 100. No new ADR: [ADR 0131](../../adr/0131-scope-authority-by-token-and-producer.md)
holds the selection rule.

## Problem

No committed test runs `$quest-log`'s `read_scope` recipe, so an edit could drop the author check or the
token check unnoticed. The posting recipe also does not tell a writer of a `WORK:SCOPE` to check that a
reader can select the new comment.

## Scope

- Name the recipe's code fence `read-scope`. The recipe's selection is unchanged.
- Add `tests/fixtures/quest-log/scope-recipe-test.sh`. It extracts that fence, as the attunement suite
  extracts its named fence, and runs it with `gh` stubbed. A missing fence fails the suite.
- Add one sentence to the posting recipe that links to the existing check.
- Every change bumps the plugin version (ADR 0022).

No ownership change.

### Failure model

- **Actors and deployments:** maintainers and agents running the suite locally, in hooks and in CI.
- **Invariants and assets at stake:** which `WORK:SCOPE` comment counts as authority.
- **Accepted:** the stub models only `gh api` pagination and failure, not GitHub's API. A rename of the
  `read_scope` function or the fence reddens the suite, which is intended.
- **Covered elsewhere:** the selection rule itself (quest-log maintainers, ADR 0131); suites for other
  quest-log recipes (quest-log maintainers).

## Success

1. The suite passes on the shipped recipe and fails when the author condition or the token condition of
   that recipe is removed.
2. The posting recipe sends a writer of a `WORK:SCOPE` to the check after posting.

## Validation

| Contract | Mode and evidence |
|---|---|
| Selection behavior | `focused-test`: `just test scope-recipe`. Cases: a later copy by another login; a later block with another token; only a copy; an incomplete later block; latest across pages; no comments; failed read; login case; quoted block; token outside the identity field; wrapped identity field; longer token; CRLF body. Red: before the fence is named, no fence is found. One-time build check: with the author condition, then the token condition, removed from a scratch copy, their cases fail. |
| Fence name `read-scope` | `focused-test`: the same suite extracts by this name. |
| Posting-recipe sentence | `task-test-not-applicable`: prose; repository rule 4 forbids asserting it. |
| Version bump | `focused-test`: `BASE_SHA=<base> just version-check`. |
