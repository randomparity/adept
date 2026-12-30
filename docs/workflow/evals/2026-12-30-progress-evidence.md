# Growth and progress can diverge

For #662 I measured two branches of a temporary Git repository from the
same baseline `b07650e`. The diffs and membership checks below ran locally.
The review history is a manual example. No agent workflow ran.

## More cases, same open question

Can two recognized selectors redirect a write to an unapproved account?
Both revisions checked individual names against `policy/approved.txt`.
Every added case was another misspelling. Neither exercised the conflict.

| Head | Group | Added | Deleted | Net | Touched |
| --- | --- | ---: | ---: | ---: | ---: |
| `bbd1ca2` | Production | 0 | 0 | 0 | 0 |
| `bbd1ca2` | Tests | 3 | 0 | +3 | 3 |
| `14b44c1` | Production | 0 | 0 | 0 | 0 |
| `14b44c1` | Tests | 11 | 0 | +11 | 11 |

Only `tests/decisions.txt` changed. The same local check ran all cases in
that file at each head. It reported 5 and 13 correct decisions respectively.
Duration was unknown because neither run recorded it. The second change
added eight lines. Counting both snapshots as increments would report 14.

Suppose one design round and one branch pass were carried into the next
branch pass. The total is three rounds, even if a run record also reports
the first two. If the second edit was another attempt to resolve the same
question, that is one repeat attempt, zero redesigns and zero splits.

## Fewer lines, substantial work

At `067680a`, comparing the sorted unique baseline accounts with the new
file confirmed that all 1,024 distinct accounts remained, each exactly once.

| Group and path | Added | Deleted | Net | Touched |
| --- | ---: | ---: | ---: | ---: |
| Production `policy/approved.txt` | 0 | 1,024 | −1,024 | 1,024 |
| Tests `tests/decisions.txt` moved to `tests/targets.txt` | 0 | 0 | 0 | 0 |
| Generated `generated/entries.count` | 1 | 1 | 0 | 2 |
| Lockfile `yarn.lock` | 1 | 1 | 0 | 2 |
| Build | 2 | 1,026 | −1,024 | 1,028 |

Disabling rename detection made Git report two deleted and two added test
lines for the unchanged file. The build and review measurements kept rename
detection enabled and excluded `docs/workflow/plans/selection.md`. Review
excluded the lockfile too, leaving 1,026 lines touched. A build with a
reference of 250 still exceeds its 1,000-line stop line. The net deletion
explains the size and grants no exception.
