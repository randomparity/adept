# 0116 Keep campaign preparation local

## Status

Accepted (2026-12-10)

## Context

[#582](https://github.com/randomparity/adept/issues/582) describes an overnight wait
for permission to pursue an already diagnosed repair. Local work can shorten the
wait. An open question supplies neither issue authority nor ownership of an
existing checkout.

## Decision

Campaign may prepare its recommended option in fresh private local artifacts
while a nonblocking question is pending. Keep the binding to that exact question
and the artifacts' ownership in existing private notes. Admit local verification
under the existing resource rules. A current bound answer routes through the
normal gates. An authorized quest may use the inspected preparation as input
after its own claim, scope and build gates admit the work.

## Consequences

Preparation grants no tracker, publication or merge authority. When an alternative
wins or the premise expires, discard only proven campaign-owned artifacts after
their writers end. Preserve artifacts with ambiguous ownership or added changes.

## Considered & rejected

- **Wait for the decision before starting local work.** verified: #582 records
  that the diagnosed repair waited roughly 7.5 hours for the decision.
- **Let the regular quest implement while its scope decision is pending.**
  verified: [quest's SCOPE CHECKPOINT](../../skills/quest/SKILL.md#scope-checkpoint)
  bars design and build steps that depend on the unanswered decision.
- **Reuse the prepared checkout for the quest.** judgment: separate input preserves
  the ordinary worker's checkout ownership and avoids transferring disposal authority.
