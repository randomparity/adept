# Run record metrics implementation plan

Goal: `$bards-tale` reports operator requests, budget stops and parks per merged pull request.
Architecture: the collector sums the latest trusted run record per issue and folds the issues into bound pull
requests; the skill renders that object. Tech stack: Bash 3.2, `jq`, Markdown.
Spec: `docs/workflow/specs/2026-12-24-run-record-metrics-design.md`.

Expected implementation size: 230–300 changed lines (M) — about 100 in the collector, 130 in its suite, 40 in the skill, 5 elsewhere

## Global Constraints

- Bash 3.2 floor, tab indentation, `set -euo pipefail`. No new `gh` call, script or dependency.
- `schema_version` is exactly `1.7`; every 1.6 field keeps its name, type, place and meaning. No JSON `null`.
- `.claude-plugin/plugin.json` version is exactly `7.61.0`.
- No gate or test asserts on prose. The repository is public: no host paths or private names.
- Conventional commits, imperative, subject at most 72 characters. Branch `feat/run-record-metrics-608`;
  `BASE_BRANCH` `main`.

## Files

- `skills/bards-tale/scripts/collect-telemetry`: owns collection and computation; gains one extraction helper, three
  entry fields, one object, three coverage counts.
- `tests/fixtures/bards-tale/collect-telemetry-test.sh`: gains one scenario; two version pins and one exact coverage
  assertion change.
- `skills/bards-tale/SKILL.md`: field descriptions (section 1) and the report block (section 3, *Metrics*).
- `skills/quest-log/SKILL.md`: the trusted-author sentence moves from *Writing* step 1 to *Values* and
  addresses every reader.

No caller migrates and no path becomes obsolete.

## Task 1: collect, render, document (Cast)

One task: figures nobody renders, or a report section without figures, are not acceptable alone.

**Interfaces.** Consumes the blob from `issue_side_comments` (`{comments:[{body, viewerDidAuthor,
authorAssociation}]}`), `metric_json`, and the `pr` field. Produces `run_record_counts BLOB ISSUE`, which prints three
space-separated values, and `metrics.per_merged_pr` as the spec shows it.

**Verification**

- Contract: per-issue fields, trust filter, row validation. Mode: focused-test. The new scenario in the suite;
  red: the fields are absent; green: `just test collect-telemetry`.
- Contract: `per_merged_pr`, its sentinels, `excluded_issues`. Mode: focused-test. Same scenario and the existing
  empty-population one; red: the object is absent; green: the same command.
- Contract: version and coverage shape. Mode: focused-test. The existing assertions, changed first; red: `1.6`
  is emitted; green: the same command.
- Contract: the declared plugin version. Mode: focused-test.
  `BASE_SHA=$(git rev-parse origin/main) just version-check` fails before the bump and passes once it is committed.
- Contract: report text and the quest-log sentence. Mode: task-test-not-applicable. They are prose an agent follows,
  with no parser; the spec's cases E1 and E2 judge the report text.

**Steps**

1. In the suite, change both `"1.6"` pins on the emitted document to `"1.7"` and add
   `operator_assistance: 0, budget_stops: 0, parks: 0` to the exact coverage assertion. Issue 103 (no record) gets
   an assertion for `unknown(no-run-record)` in each field.
2. Add the scenario `run records`. Closed issues, with the PR each one binds to:

   | Issue | PR | Comments | Expected (requests, stops, parks) |
   |---|---|---|---|
   | 1101 | 1 | two rows by `OWNER`; a later complete record by `NONE` with other counts for the same runs | sums over both rows |
   | 1102 | 1 | one row by `viewerDidAuthor` with association `NONE` | its counts; PR 1 counts once |
   | 1103 | 2 | row lacks `ask-scope`, `parks=unknown` | incomplete, number, incomplete |
   | 1104 | 3 | `run=others` row beside a numeric row | all incomplete |
   | 1105 | 4 | complete row; a scope block by `NONE` names a run without a row | all incomplete |
   | 1106 | 5 | record by `NONE` only | all `unknown(no-run-record)` |
   | 1107 | 6 | comment read fails | all `error` |
   | 1108 | none | complete row | counts in its row, in no rate |
   | 1109 | 7 | an older record, then a newer one by `COLLABORATOR` whose row for the `campaign:` run covers the name in the scope block | the newer counts |
   | 1110 | 8 | two rows with the same run key | all incomplete |
   | 1111 | 9 | `ask-scope` twice, `budget-stops=1,`, `parks=01` | incomplete, incomplete, 1 |

   Also bind a complete 1112 to PR 3 and a complete 1113 to PR 6: neither pull request may become covered.
   Without a pull request, cover a named campaign without a row (1114), a run that only an older record names (1115)
   and a later record without its closing marker (1116). Rerun with 1107 alone and assert `error` for each figure.

   Assert each row, the whole `per_merged_pr` object and the three coverage counts. In the existing empty-population
   scenario assert `bound_prs == 0` and `unknown(no-bound-pr)`. In the rate-limit scenario, where every search fails,
   assert `error` for `bound_prs` and each sum and rate. In the success scenario, whose bound pull request has no
   record, assert `unknown(no-complete-counts)`.
3. Run `just test collect-telemetry`; expect a failure on the version assertion.
4. In the collector, after `latest_complete_block`:

   ```bash
   run_record_counts() { # blob-file issue-number
   	jq -r --argjson n "$2" '
   		def block($t): (.body // "") | test("(?m)^<!-- WORK:" + $t + " -->$")
   			and test("(?m)^<!-- " + $t + ":COMPLETE -->$");
   		def values($k): [.[] | select(.k == $k) | .v];
   		def count($k): values($k)
   			| if length == 1 and (.[0] | test("^[0-9]{1,6}$")) then .[0] | tonumber
   				else null end;
   		def total($keys): [.[] | count($keys[])]
   			| if any(. == null) then "unknown(incomplete-run-record)" else add end;
   		([.comments[] | select(block("RUN-RECORD"))
   			| select(.viewerDidAuthor == true
   				or ((.authorAssociation // "") | IN("OWNER", "MEMBER", "COLLABORATOR")))
   			| .body] | last) as $record
   		| if $record == null then [range(3) | "unknown(no-run-record)"]
   		else
   			([$record | split("\n")[] | select(test("(^|[^0-9A-Za-z_-])run="))
   				| [splits("\\s+") | capture("^(?<k>[^=]+)=(?<v>.*)$")]]) as $rows
   			| [$rows[] | values("run") | if length == 1 then .[0] else "" end] as $runs
   			| ("\\bq\($n)-[0-9a-f]{8}\\b" as $quest
   				| "[0-9A-Za-z-]{1,64}-[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}" as $campaign
   				| [.comments[] | select(block("SCOPE") or block("RUN-RECORD")) | .body
   					| match($quest, $campaign; "g").string]) as $names
   			| if ($runs | length) == 0 or any($runs[]; . == "" or . == "others")
   				or ($runs | unique | length) != ($runs | length)
   				or ($names - [$runs[] | ltrimstr("campaign:")] | length) > 0
   			then [range(3) | "unknown(incomplete-run-record)"]
   			else [($rows | total(["ask-scope", "ask-approval", "ask-budget",
   					"ask-diagnosis", "ask-publication"])),
   				($rows | total(["budget-stops"])), ($rows | total(["parks"]))] end
   		end | map(tostring) | join(" ")' "$1"
   }
   ```

   In `collect_issue`, beside the other readers of the blob, start the three variables at `error` and, when the blob
   is non-empty and the helper succeeds, `read -r` them from its output. Add them to the entry with `metric_json`.
5. After `coverage`, compute the object:

   ```bash
   per_merged_pr=$(jq -s '
   	([.[] | select(.pr | type == "number")] | group_by(.pr)) as $prs |
   	any(.[]; .pr == "error") as $search_failed |
   	def figure(f):
   		[$prs[] | [.[][f]]
   			| if any(.[]; . == "error") then "error"
   				elif all(.[]; type == "number") then add
   				else "unknown" end] as $v |
   		[$v[] | numbers] as $known |
   		([$v[] | select(. == "error")] | length) as $errors |
   		(if $errors > 0 or $search_failed then "error"
   			elif ($prs | length) == 0 then "unknown(no-bound-pr)"
   			else "unknown(no-complete-counts)" end) as $none |
   		{covered: ($known | length),
   		 unknown: ([$v[] | select(. == "unknown")] | length),
   		 error: $errors}
   		+ (if ($known | length) == 0 then {covered_sum: $none, rate: $none}
   			else {covered_sum: ($known | add),
   				rate: (($known | add) / ($known | length) * 100 | round / 100)} end);
   	{bound_prs: (if ($prs | length) == 0 and $search_failed then "error"
   		else ($prs | length) end),
   	 operator_assistance: figure("operator_assistance"),
   	 budget_stops: figure("budget_stops"),
   	 parks: figure("parks"),
   	 excluded_issues: ([.[].pr | select(type == "string")] | group_by(.)
   		| map({key: .[0], value: length}) | from_entries)}' "$entries")
   ```

   Add the three coverage counts and pass the object into `metrics`. Set `SCHEMA_VERSION='1.7'` and add a
   header comment in the style of the 1.6 one; drop the sentence that says the version stays 1.6.
6. Run `just test collect-telemetry`; expect `ok`. Then put in three faults one at a time, and see the scenario fail
   for each before reverting it: accept every author; take the last block before the filter; read an unknown as 0.
7. In `skills/bards-tale/SKILL.md`, add a section 1 bullet for the fields and the object, and a section 3 *Metrics*
   bullet with the spec's *Report* list. Do the arithmetic nowhere in the skill. In `skills/quest-log/SKILL.md`,
   move the trust sentence.
8. Set the plugin version. Run `just shape-check`, `just version-check`, `just lint` and `just test collect-telemetry`;
   commit.
9. Run the spec's evaluation with a fresh evaluator. Run the collector live over `2026-12-20..2026-12-24`; expect
   exit 0, `1.7`, and no numeric figure.

**Acceptance.** The spec's Success items hold when read against the diff, and E1 and E2 pass.
**Rollback.** Revert the commits. Written sidecars stay readable: a 1.6 collector accepts any 1.x prior.
