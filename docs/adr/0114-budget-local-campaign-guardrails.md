# 0114 Budget local campaign guardrails at dispatch

## Status

Accepted (2026-12-10)

## Context

Issue #580 records simultaneous full suites exhausting a shared tmpfs inode pool.
Worker concurrency and filesystem capacity can change independently.

## Decision

Campaign owns full-suite admission and temporary placement. Use current capacity and
free-space observations at dispatch. Reserve capacity conservatively for each quest that
can run a suite and give each a private directory on qualifying disk. Degraded placement
admits at most one. Retain uncertain ownership until reconciliation. Dispose only of the
original allocation after ownership release.

## Consequences

A worker doing design can occupy a test reservation. This trades utilization for enforcement
without introducing a cross-agent lock service. Resource budgets are scheduling estimates.

## Considered & rejected

- Use only the worker cap. verified: #580 records shared inode exhaustion at the existing cap.
- Reuse free counts from attunement. verified: ADR 0107 classifies free bytes and inodes as volatile.
