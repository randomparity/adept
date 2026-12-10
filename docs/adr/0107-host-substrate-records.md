# 0107 Carry stability and partial observations in five host records

## Status

Accepted (2026-12-10)

## Context

Issue #577 adds host observations to a detector whose first line and exit code resolve
architecture. Later consumers need the filesystem and kernel facts independently of that verdict.

## Decision

Append five ordered `KEY<TAB>VALUE` lines after the three existing observations. Begin the value
with `stable` or `volatile`, followed by space-separated named fields. Only `HOST_FS_FREE` is
volatile. Keep the fields in place when a probe fails and put `unknown` at the narrowest observable
boundary. Publish known filesystem families, numeric facts, and closed marker vocabularies.
Keep only the leading dotted numeric kernel release approved for #577.

## Consequences

Readers can retain known facts from a partial probe and distinguish a stable record from its
current value. Two custom kernels can share a reported release. Unrecognized filesystem types
share one `unknown` token. Available bytes and inodes can change between two observations.

## Considered & rejected

- **Leave the payload alone.** verified: #576 describes a tmpfs inode limit and namespace mounts
  that the original observations missed.
- **Add a third tab field.** judgment: the existing two-field reader contract is worth retaining.
- **Copy kernel banners and filesystem labels.** judgment: distinguishing private builds and
  named filesystem implementations is worth less than keeping operator identity out of task plans.
