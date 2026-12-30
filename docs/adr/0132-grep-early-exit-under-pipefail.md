# 0132 Feed in-memory text to grep -q with a here-string

## Status

Accepted (2026-12-30)

Amends decisions 3 and 4 of [0032](0032-pipelines-capture-the-reading-stage.md).

## Context

The debt checker rejected a valid record whose Status began with `Open`
(#653). With a large section, `grep -q` found the match and exited 0 while
`printf` was still writing. The writer received SIGPIPE and exited 141.
Under `pipefail`, that became the pipeline status and the check failed.

## Decision

3. Any consumer that exits early can trigger this failure, including
   `head` and `grep -q`. Keep a live producer out of a pipeline whose
   verdict depends on such a consumer.
4. For text already in a shell variable, use a here-string, as in
   `grep -qi '^Open' <<<"$read_section_out"`. For external input, check
   the read separately first, as decision 1 of 0032 requires.

## Consequences

The match no longer depends on the section size or scheduling. A here-string
appends a newline. Account for that when a pattern can match an empty line.

## Considered & rejected

- **Ignore exit 141.** `judgment:` complexity. Interpreting each stage's exit
  status adds a special case for a pipe we can remove.
- **Keep the pipe.** `verified:` On macOS with Bash 3.2 and `pipefail`,
  `printf -v sample 'Open\n%1048576s' x` followed by
  `printf '%s' "$sample" | grep -qi '^Open'` returned 141 with stage
  statuses 141 and 0. The here-string returned 0. Commit `d681631` made
  that change in the debt checker.
