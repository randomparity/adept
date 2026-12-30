# One decision across a campaign restart

For #664 I walked through a synthetic campaign using the measured
[test changes](2026-12-30-progress-evidence.md) and
[selector results](2026-12-30-outcome-evidence.md). The split, merges,
messages and operator answers are examples. No live workers ran.

## Before another repair

The parent requires writes to stay on the approved account. At `b07650e`
there is no proof for conflicting selectors. One approved split gives A
and B parts of that same authorization decision.

1. A adds three typo cases at `bbd1ca2`. Five pass. After A merges, the
   conflict is still untested. Record one unsuccessful repair and B as
   the remaining owner. The split and both child reports count as one split.
2. Restart with A on the base. B inherits the original observation and A's
   result before dispatch. B adds eight more typo cases at `14b44c1`. All
   13 pass. Relative to the original baseline, production is unchanged
   and tests grew by 11 lines. The second repair leaves the decision open.
3. Pause before a third repair. A repeated report at handoff and a restart
   leave two repairs and one pending question. Hold B and a dependent
   release PR, even if adopted with green checks. A worker already pushing
   receives the hold at its next boundary. Check what landed before acting.

A separate decision about sorting entries in the same test file inherits
no warning. File overlap still constrains scheduling. An independent docs
row can proceed. The [1,024-line deletion](2026-12-30-progress-evidence.md)
preserving all distinct accounts keeps its ordinary size review.

## Which approval applies?

I recommended checking the parser's resolved target once. Another spelling
case would cost another review without testing the write. The operator
authorizes one [bounded probe](2026-12-30-goal-drift.md) and it refuses
the write. The probe is spent. Its result and receipt grant no further work.

Now the original wrapper writes to `beta` for `--target alpha -t beta`.
This contradicts the assumption that it checks the effective account.
A delayed copy of the earlier approval leaves the new warning open.
An edited issue requesting preview only also needs a new scope decision,
even with identical exclusions. Neither change erases the earlier attempts.

If the operator instead keeps the write goal and approves the resolved
target fix for the open warnings, retain the conflicting-selector regression.
After the usual gates and merge, credit the refusal with zero writes only
where the evidence covers the landed change. At completion report any
untested paths separately, even if every issue has closed.
