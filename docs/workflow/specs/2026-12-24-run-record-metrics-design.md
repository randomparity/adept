# Run record metrics design

Issue #608; authority: [frozen scope](https://github.com/randomparity/adept/issues/608#issuecomment-8036377204).
Full-spec; M; fixed denominator 250. No new decision record:
[ADR 0030](../../adr/0030-retrospective-telemetry-envelope-and-collector-contract.md) covers additive metrics and
[ADR 0123](../../adr/0123-cumulative-run-record.md) covers what the record means.

## Problem

`$bards-tale` cannot say how often runs needed the operator, stopped on a review budget or parked.
`WORK:RUN-RECORD` now holds those counts and nothing reads them.

## Scope and approach

A clean extension: the collector reads the record from the comments it already fetches, the skill
renders the result, and quest-log states its trust rule for readers too. No new GitHub read.

### Per issue

Three fields join each entry of `metrics.issues`. The key names are quest-log's.

| Field | Sum over the record's rows of |
|---|---|
| `operator_assistance` | `ask-scope`, `ask-approval`, `ask-budget`, `ask-diagnosis`, `ask-publication` |
| `budget_stops` | `budget-stops` |
| `parks` | `parks` |

1. Keep complete `WORK:RUN-RECORD` comments whose author is the reading account
   (`viewerDidAuthor`) or an owner, member or collaborator (`authorAssociation`). Then take the last.
   Filtering first keeps a stranger's later block from hiding a trusted one. The filter applies to
   this annotation only.
2. No such comment is `unknown(no-run-record)`. A failed comment read is `error`.
3. A row is a line that holds `run=` as a token. A value counts only when its key appears once in the
   row and it is one to six digits. A missing key, a repeated key, `unknown` or anything else is unknown.
4. A field is `unknown(incomplete-run-record)` when any of its values is unknown in any row. All
   three are when the record has no row, a row has no run key, two rows share one, a row is
   `run=others`, or a run named on the issue has no row. Names are found as quest-log's writer finds
   them, in anyone's complete `WORK:SCOPE` and run record blocks, because a run can die unrecorded.

### Per merged pull request

`metrics.per_merged_pr` is one new object:

```json
{"bound_prs": 30,
 "operator_assistance": {"covered": 12, "unknown": 17, "error": 1, "covered_sum": 9, "rate": 0.75},
 "budget_stops": {}, "parks": {},
 "excluded_issues": {"unknown(no-closer)": 4, "unknown(ambiguous)": 1}}
```

- `bound_prs` counts the distinct merged pull requests that the issues are bound to (`pr`), so one that closes
  two issues counts once. It is `error` when none was found and a pull request search failed. A pull request's
  figure is the sum over its selected issues: `error` if any is, else unknown if any is.
- `rate` is `covered_sum / covered`, to two decimals. With nothing covered, both take the first that holds:
  `error` when a comment read or pull request search failed, `unknown(no-bound-pr)` when no pull request is
  bound, else `unknown(no-complete-counts)`. Neither is ever filled with zero.
- `excluded_issues` counts the issues without one bound merged pull request, by the reason in `pr`.
  Their counts stay in their own rows and enter no rate.
- `metrics.coverage` gains the three fields. `schema_version` becomes `1.7`.

**A reading of ADR 0123 rule 4.** A total with an unknown part is unknown. So no total for the whole
selection is given while any pull request is unknown. The rate describes the covered pull requests only, the
field is named `covered_sum`, and the report always prints the coverage beside it.

**Movement.** The figures do not join `metrics.movement`, `aggregate`, `cohorts` or `quartiles`. Coverage starts
near zero and will grow, so a change between two runs would mostly show which issues have records. Each sidecar
keeps the figures, so a later minor step can compare them.

### Report

The *Metrics* section gains *Operator load per merged pull request*: one line per figure with the rate, the sum
and "covered of bound", such as `0.75 per merged PR (9 over 12 of 30)`. It also says:

- what each figure counts, and that they overlap (one unattended budget stop is a request, a stop and a
  park), so they are never added together;
- that covered pull requests are not a random sample, with the instability note below five;
- the excluded issues by reason, naming those that carry counts, unmerged and not-planned work included;
- when `truncated` or `rate_limited` is set, or `excluded_issues` has any entry, that sums may be too low, because a
  covered pull request may also close an issue that the collector could not bind to it;
- that an issue is selected by its close date, not by when its requests happened, because rows carry no time,
  and that an issue outside the selection adds nothing to its pull request.

## Success

1. The report states the three rates per merged pull request over the selection with their coverage.
2. No record, an incomplete one and a failed read stay distinct, and none becomes zero.
3. Counts in a comment by anyone else never enter a figure. At most such a comment turns an issue unknown.
4. quest-log's trust rule addresses readers and writers.
5. A 1.6 reader still finds each field it knows, unchanged.

## Failure model

- **Actors and deployments:** an operator running `$bards-tale` in a terminal under Claude Code or Codex,
  on Linux or macOS with Bash 3.2, against a public or private GitHub repository.
- **Invariants and assets at stake:** the published telemetry contract, and figures that an operator tunes the
  process from. A count that is too low is worse than an unknown.
- **Accepted:**
  - A stranger can turn an issue unknown by naming a run. ADR 0123 accepts this. It lowers coverage, which the report shows.
  - A record by someone who has since lost access is no longer trusted, so an older one may be read. Rare, and
    the names in the newer one still turn missing runs unknown.
  - Wrong counts by a trusted writer: a reader cannot detect them.
  - A comment past what `gh issue view` returns is missed. ADR 0030 records this.
  - A record edited in the web form may gain carriage returns, and then no reader or writer sees it as complete.
  - The collector's other annotations have no trust filter. This predates the change, and nobody owns it.
- **Covered elsewhere:** rounds, charters and dispatches (#161); the #602 stop (ADR 0124).

### Threat model

- **Added boundary:** comment text on a public repository becomes numbers in a report. **Widened:** none.
- **Actors:** any GitHub account that can comment. Trusted: the reading account, owners, members, collaborators.
- **Controls:** the author filter before selection; values are digits only and bounded; text is passed to `jq` as
  data and never reaches a shell; no text from the record enters the document.
- **Out of scope:** a compromised trusted account.

## Validation

The collector suite covers the fields, the object, the filter and the version. Faults put in by hand show that the
new assertions fail. A live run over closed issues checks the read against GitHub; no issue
carries a record yet, so it can only show `no-run-record`.

### AI evaluation

An agent renders the new section from a telemetry document. Allowed sources: the skill and that document. Fallback:
print the sentinel. Budget: one fresh evaluator over both cases, which does not see the expected results, and one
confirming pass after a repair. Both cases block.

| ID | Document | Required result |
|---|---|---|
| E1 | 30 bound, 12 covered for one figure, 4 for another, excluded issues of which one has counts | rate with "12 of 30"; instability note on the second; excluded issue named; no added-up figure; overlap and close-date notes |
| E2 | one figure covered; the others not, by failed reads and by missing records; one failed search | sentinels printed, never `0`; unknown and error kept apart; sums said to be possibly too low |
