# 0113 Bind local baseline observations to stable host records

## Status

Accepted (2026-12-10)

## Context

The base-tip comparison in ADR 0112 can outlive the host environment that ran it.
Free bytes and inode counts fluctuate between observations on the same filesystem.

## Decision

True Seeing defines the canonical SHA-256 input using the four stable record lines
from ADR 0107. Attunement retains that digest with the local baseline. Campaign and
forge compare it alongside the base SHA and existing applicability evidence.
A matching completed failure remains evidence of failure. Detect Curse uses the
underlying observations to investigate same-commit local divergence.

## Consequences

Older records with no usable fingerprint require a fresh observation. Equal digests
mean the recorded substrate facts match. Partial observations leave facts unknown.

## Considered & rejected

- Hash every detector line. verified: ADR 0107 marks the free-space line volatile.
- Compare the digest alone. verified: True Seeing also requires matching tested inputs,
  command coverage, environment and target.
