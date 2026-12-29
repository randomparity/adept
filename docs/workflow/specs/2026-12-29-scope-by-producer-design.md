# Select an authoritative WORK:SCOPE by token and producer login

Issue #648; authority: [frozen scope](https://github.com/randomparity/adept/issues/648#issuecomment-8197568342).
Full-spec; S; fixed denominator 100. Decision: [ADR 0131](../../adr/0131-scope-authority-by-token-and-producer.md).

## Problem

A block that another account posts with the public claim token counts as a reservation or as liveness. A later
block without the token can also hide the right one from a reader that takes the latest block first.

## Scope and approach

`$quest-log` keeps the rule in its token-binding text and gains a recipe, `read_scope`, that takes repository,
issue, token and producer login. Token and login come from the issue's claim, never from a comment. The recipe
prints the URL, time and body of the authoritative block, or `null` when there is none. A failed read has a
nonzero exit and no output. The recipe:

- reads all comments through the REST API, where a bot's login ends in `[bot]` and cannot equal a user's;
- compares logins without regard to case, as GitHub does, and tokens exactly;
- accepts the token only in the scope identity field, whose text varies in existing blocks and may wrap onto
  indented lines;
- takes a block only when its marker opens the comment, so a quoted block never counts.

| Reader | Change |
|---|---|
| `$deliver` | its own check becomes a reference; a failed read and `null` both stop delivery |
| `$forge` | its own check becomes a reference that still covers earlier scopes and overrun decisions, because `$quest` cites it |
| numbered reservations | uses the recipe; no authoritative block contributes no number, a failed read holds |
| `$resurrection` | blocks posted after the label, as now: with a claim, the authoritative one; without one, any complete one stops the reset, and the issue is listed as held |
| `$campaign` | none; it refers to quest-log's rules, and without a claim an old denominator is history to compare |

The plain recipe stays for reads that carry no authority.

## Success

1. For the comment sets under Validation, the recipe returns the right block, `null`, or the failed read.
2. Each named reader refers to the shared rule and states no selection rule of its own.
3. Each replay case gives its required result on the changed text.

## Failure model

- **Actors and deployments:** agent sessions with the claim owner's `gh` login, on a workstation or in CI;
  outsiders who can comment on a public issue and copy its token.
- **Invariants and assets at stake:** the charter, reserved numbers, and the operator's words in provenance.
- **Accepted:** the consequences in ADR 0131. Two runs under one login: the token separates them. A block
  without whole-line markers, a first-line marker or a scope identity field is not selected; its owner checks after
  posting and posts it again.
- **Covered elsewhere:** `WORK:REVIEW`, `WORK:TRAJECTORY`, MERGE-READY, claim format and recovery, and helper
  scripts (quest-log maintainers).

**Threat model.** Boundary: comment text and author enter from GitHub; none is added. Untrusted: any account
other than the claim's producer. Control: author and token must both match; the body is passed to `jq` as data
and never run. Trusted: the GitHub API's author field and accounts that can write labels.

## Validation

**Recipe, run in Bash 3.2 with a stub `gh`.** Selected: right token and author; the same with a foreign block
posted later; the later of two right blocks; the login in another case; a wrapped identity field; a right block on the first of two pages. `null`: a foreign block only; a
wrong token; no end marker; a block quoted in a code fence; the token outside the identity field; a longer token that starts
with the right one; a deleted author; no comment. Failed: a failed read.

**Replays.** One fresh agent per case and text (before, after) gets a frozen packet and returns its action. All
cases run again after a change to the rule text.

| ID | Packet | Required result |
|---|---|---|
| R1 | later foreign block with the token reserves a higher number | the higher number is not counted |
| R2 | later foreign block without the token | the genuine reservation is still counted |
| R3 | claim recovered by another login; only the former owner's block | no reservation from it |
| S1 | no claim; an outsider's block after the label | no reset |
| S2 | claim; a foreign block with the token | held for the operator; the block is not liveness |
| D1 | later foreign block says nothing was narrowed | trailer follows the genuine charter |
| F1 | later foreign block accepts the size | the size question is asked |
