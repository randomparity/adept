# Campaign test-cap dry run

Recorded private-manifest notes from a synthetic replay, with paths represented by roles.
Worker ceiling 5, 8 CPUs, 8 GiB memory. Both candidates and their ancestor paths have trusted ownership and rename protection unless noted.
Rule recorded per decision: min(5, 8/2, 8/2, floor(free GiB), floor(inodes/262144)).
Unknown CPU or memory contributes one. Fallback ceiling one; known exhaustion holds.
A and B denote distinct private attempt directories under the selected disk parent.

| Event | Default; external parent (GiB, free inodes) | Cap | Occupied → outcome |
| --- | --- | ---: | --- |
| Dispatch A | tmpfs (4, 1000000); ext4 (4, 800000) | 3 | 0 → allocate A |
| Refill B | Same fresh observations | 3 | 1 → allocate B |
| Refill while free space falls | tmpfs (4, 1000000); ext4 (1, 400000) | 1 | 2 → hold; both continue |
| A ended, its child command still open | Same | 1 | 2 → hold A and its directory |
| Both attempts and commands ended | Same | 1 | 0 → eligible; verify stored identities at cleanup |
| At inode floor or failed exclusive allocation | tmpfs (4, 1000000); ext4 (4, 262144), or (4, 800000) with quota failure | 1 | 0 → usable default, no owned root |
| Unknown filesystem on both candidates | unknown (4, 800000); unknown (4, 800000) | 1 | 0 → usable default; second attempt waits |
| Resume needs a new base observation; one fallback worker active | Disk now qualifies | 1 | 1 → hold baseline; after release admit the batch operation and dispose at command end |
| Sole row blocked; worker and child ended | Saved original private directory and parent identity match | 1 | 1 → release and dispose during reconciliation; worktree retained |
| Default exhausted; external absent; no owners | tmpfs (4, 0); unavailable | 0 | 0 → record baseline resource hold, report it, return control |
| Resume that hold, evidence unchanged | tmpfs (4, 0); unavailable | 0 | 0 → retain hold, start no baseline |
| Resource change followed by fresh observation | protected tmpfs (4, 100000); unavailable | 1 | 0 → admit one fallback baseline; no host changes |
| Writable default permits other users to rename entries, or ACL protection is unknown | tmpfs (4, 100000); unavailable | 0 | 0 → hold before probe; successful writes cannot establish protection |
| Final drain of merged A and B; A's command survives, B has ended | Original private identities recorded for each | 1 | 1 → dispose B only; privately hand off A's handle, record and release condition before archive |
| Operator follows that handoff after A's command exits | A's saved parent/child identities match | — | dispose A; if substituted, retain it and report the mismatch |

On Darwin, two exclusive allocations had different mode-0700 directories. A shell created a file
inside its assigned TMPDIR. The disposal exercise retained an active attempt, an ended attempt
with an outstanding child, and a symlink substituted at the saved path. Restoring the original
directory and observing the child exit allowed disposal. The sibling survived. The command
exercise used real temporary files; cap decisions above were hand-replayed against the skill.
