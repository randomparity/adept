# 0131 A WORK:SCOPE is authority only when the claim's producer posted it

## Status

Accepted (2026-12-29)

Amends [0076](0076-campaign-claim-attribution-and-guarded-recovery.md) by one note in its Status section.

## Context

The claim token decides which `WORK:SCOPE` is the charter, reserves record numbers and shows liveness. The
token is public, and anyone can comment on a public issue, so a copied block passes the token check. `$deliver`
and `$forge` each added an author check; the other readers have none (#648).

## Decision

1. A `WORK:SCOPE` is authoritative only when its scope identity names the live claim's token and the claim's
   producer login posted it. Readers take the latest complete block among those that meet both, so another
   account's later block neither counts nor hides the right one.
2. `$quest-log` owns the rule and one recipe. Other skills refer to them.
3. The author check adds to the token match. As 0076 says, a shared login does not show which run owns a claim.
4. Without a well-formed claim there is no producer, so no block is authoritative. A complete block may then
   only be read as history or stop a cleanup.

## Consequences

- When another login recovers a claim, the former owner's block stops counting, even with the same token, until
  the new owner posts its own. A number it reserved is not visible as a scope in that time; a pushed branch or
  a pull request still shows it, and the conflict check before merge remains.
- Without a claim, an outsider's block can delay the reset of an abandoned issue. An operator sees the issue in
  the sweep's table and can decide.
- An account with write access can edit another account's comment. That account is trusted already.

## Considered & rejected

- **An author check in each reader.** verified: at `c17b7cc`, `skills/deliver/SKILL.md` and
  `skills/forge/SKILL.md` have one, `skills/resurrection/SKILL.md` and `references/numbered-reservations.md` do not.
- **Accept any owner, member or collaborator.** judgment: fit. A collaborator who did not claim the issue did
  not freeze its scope.
- **A helper script.** judgment: complexity. One API read and one filter work as a recipe.
- **Do nothing.** judgment: cost. Every new reader can forget the check, as one did in the review of #642.
