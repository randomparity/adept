#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR=$(CDPATH='' cd -- "${BASH_SOURCE[0]%/*}" && pwd)
# shellcheck source=SCRIPTDIR/../../../scripts/test-fixture-helpers.sh
. "$SCRIPT_DIR/../../../scripts/test-fixture-helpers.sh"
clear_git_env
fixture_init refresh-merge-test
SCRATCH=$(CDPATH='' cd -P -- "$SCRATCH" && pwd)
SCRIPT="$SCRIPT_DIR/../../../skills/return-to-town/scripts/refresh-merge"
REAL_GIT=$(command -v git)
export REAL_GIT
mkdir -p "$SCRATCH/bin"
cat >"$SCRATCH/bin/git" <<'FAKE'
#!/usr/bin/env bash
set -euo pipefail
case $1 in
remote)
 if [ "${2-}" = get-url ]; then
  printf '%s\n' "${TEST_ORIGIN:-https://github.com/acme/widgets.git}"
  exit 0
 fi ;;
fetch)
 advance=no
 case ${TEST_MODE:-} in
 contended) advance=yes ;;
 refresh|publish-uncertain|readback-fail|hook-check|claim-after-refresh)
  [ -f "$TEST_STATE/advanced" ] || advance=yes ;;
 esac
 if [ "$advance" = yes ]; then
  base=$("$REAL_GIT" --git-dir="$TEST_REMOTE" rev-parse refs/heads/main)
  tree=$("$REAL_GIT" --git-dir="$TEST_REMOTE" rev-parse "$base^{tree}")
  next=$(printf 'independent base\n' | "$REAL_GIT" -c user.name=Fixture -c user.email=fixture@example.invalid --git-dir="$TEST_REMOTE" commit-tree "$tree" -p "$base")
  "$REAL_GIT" --git-dir="$TEST_REMOTE" update-ref refs/heads/main "$next"
  touch "$TEST_STATE/advanced"
 fi
 if [ -n "${TEST_REPLACEMENT_BASE:-}" ]; then
  "$REAL_GIT" "$@"
  if [ ! -f "$TEST_STATE/replacement-installed" ]; then
   "$REAL_GIT" replace refs/remotes/origin/main "$TEST_REPLACEMENT_BASE"
   touch "$TEST_STATE/replacement-installed"
  fi
  exit 0
 fi ;;
merge-tree)
 [ "${TEST_MERGE_TREE_FAULT:-0}" != 1 ] || exit 129 ;;
merge)
 printf 'refresh\n' >>"$TEST_STATE/events" ;;
push)
 printf 'push\n' >>"$TEST_STATE/events" ;;
merge-base)
 [ "${TEST_MODE:-}" != ancestry-fault ] || exit 128 ;;
esac
exec "$REAL_GIT" "$@"
FAKE
cat >"$SCRATCH/bin/gh" <<'FAKE'
#!/usr/bin/env bash
set -euo pipefail
head=$("$REAL_GIT" --git-dir="$TEST_REMOTE" rev-parse refs/heads/feat/test)
mode=${TEST_MODE:-good}
serve_comments() {
 local file=$1 page=1 total header_mode=normal
 if [ "$paginated" = yes ]; then cat "$file"; return; fi
 case $endpoint in *'&page='*) page=${endpoint##*'&page='} ;; esac
 total=$(jq length "$file")
 if [ -f "$TEST_STATE/comment-link-mode" ]; then header_mode=$(cat "$TEST_STATE/comment-link-mode"); fi
 if [ "$include" = yes ]; then
  printf 'HTTP/2.0 200 OK\r\n'
  if [ "$page" -lt "$total" ] && [ "$header_mode" != missing-next ]; then
   printf 'Link: <https://api.github.com/%s&page=%s>; rel="next"\r\n' "${endpoint%&page=*}" "$((page+1))"
  fi
  printf '\r\n'
 fi
 jq --argjson page "$page" '.[$page-1] // []' "$file"
}
case $1:$2 in
pr:view)
 [ "$mode" != transport ] || exit 1
 if [ "$mode" = timeout ]; then printf '{"partial":'; exec sleep 20; fi
 [ "$mode" != changed-head ] || head=1111111111111111111111111111111111111111
 state=OPEN
 [ ! -f "$TEST_STATE/merged" ] || state=MERGED
 case ${TEST_BINDING:-closes} in
 refs) body='Refs #101' ;;
 refs-other) body='Refs #102' ;;
 refs-multi) body=$'Refs #101\nRefs #102' ;;
 *) body='' ;;
 esac
 jq -n --arg head "$head" --arg state "$state" --argjson cross "$([ "$mode" = fork ] && printf true || printf false)" --arg body "$body" \
 '{number:42,state:$state,headRefName:"feat/test",baseRefName:"main",headRefOid:$head,isCrossRepository:$cross,author:{login:"author"},body:$body,closingIssuesReferences:(if $body=="" then [{number:101,repository:{name:"widgets",owner:{login:"acme"}}}] else [] end)}' ;;
pr:merge)
 printf 'merge\n' >>"$TEST_STATE/events"
 printf '%s\n' "$@" >"$TEST_STATE/merge-args"
 [ "$mode" != merge-uncertain ] || exit 1
 [ "$mode" != queued ] || exit 0
 touch "$TEST_STATE/merged" ;;
run:list)
 case $mode in
 no-runs|no-automation) printf '[]\n' ;;
 saturated) jq -n '[range(100)|{workflowName:"x",event:"pull_request",status:"completed",conclusion:"success"}]' ;;
 ci-fail) printf '[{"status":"completed","conclusion":"failure"}]\n' ;;
 ci-cancelled|ci-action_required|ci-stale|ci-startup_failure)
  jq -nc --arg conclusion "${mode#ci-}" '[{status:"completed",conclusion:$conclusion}]' ;;
 ci-unknown) printf '[{"status":"completed","conclusion":"mystery"}]\n' ;;
 dynamic)
  if [ ! -f "$TEST_STATE/polled" ]; then
   touch "$TEST_STATE/polled"
   printf '[{"status":"in_progress","conclusion":null}]\n'
  else
   printf '[{"status":"completed","conclusion":"success"},{"status":"completed","conclusion":"failure"}]\n'
  fi ;;
 *) printf '[{"status":"completed","conclusion":"success"},{"status":"completed","conclusion":"skipped"}]\n' ;;
 esac ;;
issue:comment)
 shift 2
 while [ "$#" -gt 0 ]; do
  case $1 in --body-file) cp "$2" "$TEST_STATE/posted"; shift 2 ;; *) shift ;; esac
 done
 printf 'publish\n' >>"$TEST_STATE/events"
 printf 'https://github.com/acme/widgets/issues/101#issuecomment-73\n'
 [ "$mode" != publish-uncertain ] || exit 1 ;;
api:*)
 shift
 endpoint=''
 include=no paginated=no
 while [ "$#" -gt 0 ]; do
  case $1 in --hostname|--jq) shift 2 ;; --include) include=yes; shift ;; --paginate) paginated=yes; shift ;; --slurp) shift ;; *) endpoint=$1; shift ;; esac
 done
 endpoint=${endpoint#/}
 if [ "${TEST_COMPOSITE_WINDOW:-0}" = 1 ]; then
  case $endpoint in
  */comments\?per_page=100*)
   case $(ps -p "$PPID" -o args=) in *publish-handoff*) /bin/sleep 2.2 ;; esac ;;
  esac
 fi
 case $endpoint in
 repos/acme/widgets/labels/quest-claim%2F101)
  [ "${GH_HOST:-}" = github.com ] || exit 98
  case $mode in
   foreign) printf 'q101-deadbeef;producer;1\n' ;;
   claim-after-refresh)
    if [ -f "$TEST_STATE/verified" ]; then printf 'q101-deadbeef;producer;1\n'
    else printf 'q101-12345678;producer;1\n'; fi ;;
   absent) printf 'gh: Not Found (HTTP 404)\n' >&2; exit 1 ;;
   *) printf 'q101-12345678;producer;1\n' ;;
  esac ;;
 repos/acme/widgets/issues/42/comments*)
  if [ "$mode" = absent-review ]; then printf '[]\n' >"$TEST_STATE/empty"; serve_comments "$TEST_STATE/empty"; else serve_comments "$TEST_STATE/review-comments"; fi ;;
 repos/acme/widgets/issues/101/comments*)
  if [ -f "$TEST_STATE/issue-page-override" ]; then serve_comments "$TEST_STATE/issue-page-override"; exit 0; fi
  author=author
  original=$TEST_APPROVED
  [ "$mode" != forged ] || author=outsider
  [ "$mode" != stale-handshake ] || original=1111111111111111111111111111111111111111
  jq -n --arg mode "$mode" --arg sha "$original" --arg author "$author" --rawfile posted "$TEST_STATE/posted" \
   '[[{id:1,user:{login:$author},body:("<!-- WORK:TRAJECTORY -->\nscope-token: q101-12345678\nreview-comment-url: https://github.com/acme/widgets/pull/42#issuecomment-71\nMERGE-READY: #42 @ "+$sha+"\n<!-- TRAJECTORY:COMPLETE -->")}]+(if $posted=="" then [] else [{id:73,user:{login:"maintainer"},body:$posted}] end)] | if $mode=="nested-comments" then map([.]) else . end' >"$TEST_STATE/issue-comments"
  case $mode in
  duplicate-token|duplicate-url)
   label=scope-token; [ "$mode" != duplicate-url ] || label=review-comment-url
   jq --arg field_name "$label" '.[0][0].body += ("\n"+$field_name+":\n")' "$TEST_STATE/issue-comments" >"$TEST_STATE/duplicate"
   cat "$TEST_STATE/duplicate" >"$TEST_STATE/issue-comments" ;;
  esac
  serve_comments "$TEST_STATE/issue-comments" ;;
 repos/acme/widgets/issues/comments/73)
  [ "$mode" != readback-fail ] || exit 1
  jq -n --rawfile body "$TEST_STATE/posted" '{body:$body,user:{login:"maintainer"}}' ;;
 repos/acme/widgets/issues/101) printf '{"number":101,"html_url":"https://github.com/acme/widgets/issues/101"}\n' ;;
 repos/acme/widgets/collaborators/*/permission)
  case $endpoint in */outsider/*) printf '{"permission":"read"}\n' ;; *) printf '{"permission":"write"}\n' ;; esac ;;
 repos/acme/widgets/commits/*/check-runs*)
  if [ "$mode" = check-fail ]; then printf '[{"total_count":1,"check_runs":[{"id":1,"status":"completed","conclusion":"failure"}]}]\n'
  else printf '[{"total_count":0,"check_runs":[]}]\n'; fi ;;
 repos/acme/widgets/commits/*/status*)
  if [ "$mode" = status-fail ]; then printf '[{"total_count":1,"statuses":[{"context":"external","state":"error"}]}]\n'
  else printf '[{"total_count":0,"statuses":[]}]\n'; fi ;;
 repos/acme/widgets/actions/workflows*)
  if [ "$mode" = no-automation ]; then printf '[{"total_count":0,"workflows":[]}]\n'
  else printf '[{"total_count":1,"workflows":[{"id":1}]}]\n'; fi ;;
 user) printf '{"login":"maintainer"}\n' ;;
 *) printf 'unexpected fake endpoint %s\n' "$endpoint" >&2; exit 97 ;;
 esac ;;
*) printf 'unexpected fake gh\n' >&2; exit 97 ;;
esac
FAKE
cat >"$SCRATCH/bin/sleep" <<'FAKE'
#!/usr/bin/env bash
# The fixture removes only the helper's between-snapshot backoff, not call bounds.
[ "$1" != 5 ] || exit 0
exec /bin/sleep "$@"
FAKE
chmod +x "$SCRATCH/bin/"*
case_number=0
new_case() {
	case_number=$((case_number + 1))
	CASE="$SCRATCH/case-$case_number"
	mkdir -p "$CASE/private" "$CASE/state"
	chmod 700 "$CASE/private"
	export TEST_STATE="$CASE/state" TEST_REMOTE="$CASE/remote.git" TEST_MODE=good
	: >"$TEST_STATE/events"
	: >"$TEST_STATE/posted"
	git init -q --bare "$TEST_REMOTE"
	git init -q -b main "$CASE/work"
	git -C "$CASE/work" config user.name Fixture
	git -C "$CASE/work" config user.email fixture@example.invalid
	printf 'base\n' >"$CASE/work/base"
	git -C "$CASE/work" add base
	git -C "$CASE/work" commit -qm base
	git -C "$CASE/work" remote add origin "$TEST_REMOTE"
	git -C "$CASE/work" push -q origin main
	git -C "$CASE/work" checkout -qb feat/test
	printf 'feature\n' >"$CASE/work/feature"
	git -C "$CASE/work" add feature
	git -C "$CASE/work" commit -qm feature
	git -C "$CASE/work" push -q origin feat/test
	TEST_APPROVED=$(git -C "$CASE/work" rev-parse HEAD)
	export TEST_APPROVED
	jq -n --arg sha "$TEST_APPROVED" '
	 [[{id:71,user:{login:"author"},html_url:"https://github.com/acme/widgets/pull/42#issuecomment-71",
	 body:("<!-- WORK:REVIEW -->\nverdict: approve\nexit: none\nfindings: 0\niterations: 1\nsecurity: not triggered\ndelivered-head-sha: "+$sha+"\nreviewed-head-sha: "+$sha+"\nforge-evidence: complete\ndelivery-evidence: complete\npublication: publish-forge-review-v1\nscope-token: q101-12345678\n\n## Forge whole-branch review\n    forge review: not required (Cast)\n<!-- REVIEW:COMPLETE -->\n")}]]' >"$TEST_STATE/review-comments"
	cat >"$CASE/verify" <<'VERIFY'
#!/usr/bin/env bash
printf 'verified\n' >>"$TEST_STATE/events"
touch "$TEST_STATE/verified"
VERIFY
	chmod +x "$CASE/verify"
	jq -n --arg work "$CASE/work" --arg head "$TEST_APPROVED" --arg verify "$CASE/verify" \
		'{format:"refresh-merge-v1",repo:"acme/widgets",issue:101,pr:42,branch:"feat/test",base:"main",worktree:$work,approved_head:$head,
		authority:{role:"campaign-root",merge_grant:"explicit finite merge grant",ownership:"observed ended worker and reclaimed checkout",scope_check:"current scope and eligible row",assignment_check:"complete snapshot; no assignments"},
		assignments:{numbered:[],versions:[]},merge_method:"merge",regenerate:[],generated_paths:[],verification:{mode:"command",argv:[$verify],hook_path:"",hook_blob:""},deadline_seconds:120,
		state:{phase:"ready",head:$head,failures:[],observations:[],lineage:[],handshake_url:""}}' >"$CASE/private/context"
	chmod 600 "$CASE/private/context"
}
mutate_context() {
	jq "$1" "$CASE/private/context" >"$CASE/private/next"
	chmod 600 "$CASE/private/next"
	mv "$CASE/private/next" "$CASE/private/context"
}
run_case() {
	local expected=$1 rc=0
	(
		cd "$CASE/work"
		PATH="$SCRATCH/bin:$PATH" GH_HOST=untrusted.example \
			bash "$SCRIPT" --claim-token q101-12345678 --context "$CASE/private/context"
	) \
		>"$TEST_STATE/out" 2>"$TEST_STATE/err" || rc=$?
	if [ "$rc" -ne "$expected" ]; then
		cat "$TEST_STATE/err" >&2
		cat "$TEST_STATE/out" >&2
		fail "case $case_number ($TEST_MODE): expected $expected got $rc"
	fi
	jq -e 'type=="object" and (.reason|type)=="string"' "$TEST_STATE/out" >/dev/null
}
no_writes() { [ ! -s "$TEST_STATE/events" ] || fail 'unexpected mutation'; }
for collection in review issue; do
	new_case
	printf 'missing-next\n' >"$TEST_STATE/comment-link-mode"
	if [ "$collection" = review ]; then
		jq '. as $p | [[range(1;101)|if .==71 then $p[0][0] else
		 {id:.,user:{login:"outsider"},html_url:("https://github.com/acme/widgets/pull/42#issuecomment-"+tostring),body:"discussion"} end],
		 [$p[0][0]|.id=101|.html_url="https://github.com/acme/widgets/pull/42#issuecomment-101"|
		 .body|=sub("q101-12345678";"q101-deadbeef")]]' "$TEST_STATE/review-comments" >"$TEST_STATE/changed"
		cat "$TEST_STATE/changed" >"$TEST_STATE/review-comments"
	else
		jq -n --arg sha "$TEST_APPROVED" '
		 {id:1,user:{login:"author"},body:("<!-- WORK:TRAJECTORY -->\nscope-token: q101-12345678\nreview-comment-url: https://github.com/acme/widgets/pull/42#issuecomment-71\nMERGE-READY: #42 @ "+$sha+"\n<!-- TRAJECTORY:COMPLETE -->")} as $h |
		 [[range(1;101)|if .==1 then $h else {id:.,user:{login:"outsider"},body:"discussion"} end],
		 [$h|.id=101|.body|=sub("q101-12345678";"q101-deadbeef")]]' >"$TEST_STATE/issue-page-override"
	fi
	run_case 1
	no_writes
done
for terminal_history in info/grafts shallow; do
	for terminal_mode in good changed-head transport; do
		new_case
		mutate_context '.state.phase="merge-pending"'
		touch "$TEST_STATE/merged"
		printf '%s\n' "$TEST_APPROVED" >"$CASE/work/.git/$terminal_history"
		export TEST_MODE=$terminal_mode
		expected=0
		[ "$terminal_mode" != changed-head ] || expected=1
		[ "$terminal_mode" != transport ] || expected=4
		run_case "$expected"
		no_writes
		if [ "$expected" -eq 0 ]; then
			jq -e '.state.phase=="merged"' "$CASE/private/context" >/dev/null
		fi
	done
done
for binding in refs refs-other refs-multi; do
	new_case
	mutate_context '.state.phase="merge-pending"'
	touch "$TEST_STATE/merged"
	export TEST_MODE=good TEST_BINDING=$binding
	expected=1
	[ "$binding" != refs ] || expected=0
	run_case "$expected"
	no_writes
	unset TEST_BINDING
done
new_case
git -C "$CASE/work" checkout -qb substitute-base main
printf 'local replacement content\n' >"$CASE/work/injected"
git -C "$CASE/work" add injected
git -C "$CASE/work" commit -qm substitute
TEST_REPLACEMENT_BASE=$(git -C "$CASE/work" rev-parse HEAD)
export TEST_REPLACEMENT_BASE TEST_MODE=refresh
git -C "$CASE/work" checkout -q feat/test
run_case 0
unset TEST_REPLACEMENT_BASE
git --no-replace-objects --git-dir="$TEST_REMOTE" ls-tree -r --name-only refs/heads/feat/test >"$TEST_STATE/physical-tree"
if grep -qx injected "$TEST_STATE/physical-tree"; then fail 'local substituted base tree obtained remote review coverage'; fi
for history_file in info/grafts shallow; do
	new_case
	printf '%s\n' "$TEST_APPROVED" >"$CASE/work/.git/$history_file"
	run_case 1
	no_writes
done
for duplicate_mode in duplicate-token duplicate-url; do
	new_case
	export TEST_MODE=$duplicate_mode
	run_case 1
	no_writes
done
new_case
mkdir "$CASE/hooks"
cat >"$CASE/hooks/post-merge" <<'HOOK'
#!/usr/bin/env bash
set -euo pipefail
printf 'ran\n' >"$TEST_STATE/post-merge-ran"
printf 'generated by required hook\n' >generated
git add generated
tree=$(git write-tree)
IFS=' ' read -r old first second <<<"$(git rev-list --parents -n 1 HEAD)"
next=$(printf 'hook generated tree\n' | git commit-tree "$tree" -p "$first" -p "$second")
git update-ref HEAD "$next"
HOOK
chmod +x "$CASE/hooks/post-merge"
git -C "$CASE/work" config core.hooksPath "$CASE/hooks"
export TEST_MODE=refresh
run_case 1
[ -s "$TEST_STATE/post-merge-ran" ] || fail 'required post-merge hook did not execute'
if grep -q '^push$' "$TEST_STATE/events"; then fail 'hook-authored merge tree was pushed'; fi
new_case
export TEST_MODE=refresh TEST_MERGE_TREE_FAULT=1
run_case 4
unset TEST_MERGE_TREE_FAULT
if grep -q '^push$' "$TEST_STATE/events"; then fail 'unavailable merge proof reached push'; fi
for generator_phase in regeneration verification branch; do
	new_case
	cat >"$CASE/rewrite-merge" <<'GENERATOR'
#!/usr/bin/env bash
set -euo pipefail
if [ "${REWRITE_PHASE:-}" = branch ]; then git checkout -b other; exit 0; fi
printf 'authored output\n' >generated
git add generated
tree=$(git write-tree)
IFS=' ' read -r old first second <<<"$(git rev-list --parents -n 1 HEAD)"
[ -n "$old" ] && [ -n "$first" ] && [ -n "$second" ]
next=$(printf 'generated authored tree\n' | git commit-tree "$tree" -p "$first" -p "$second")
git update-ref HEAD "$next"
GENERATOR
	chmod +x "$CASE/rewrite-merge"
	if [ "$generator_phase" = regeneration ]; then
		jq --arg gen "$CASE/rewrite-merge" '.regenerate=[[$gen]]|.generated_paths=["generated"]' "$CASE/private/context" >"$CASE/private/changed"
	else
		jq --arg gen "$CASE/rewrite-merge" '.verification.argv=[$gen]' "$CASE/private/context" >"$CASE/private/changed"
	fi
	cat "$CASE/private/changed" >"$CASE/private/context"
	export TEST_MODE=refresh
	export REWRITE_PHASE=$generator_phase
	run_case 1
	unset REWRITE_PHASE
	if grep -q '^push$' "$TEST_STATE/events"; then fail 'authored merge rewrite was pushed'; fi
done
new_case
composite_original=$SCRIPT
mkdir -p "$CASE/plugin/skills" "$CASE/plugin/scripts"
for composite_skill in quest quest-log return-to-town deliver; do
	cp -R "$SCRIPT_DIR/../../../skills/$composite_skill" "$CASE/plugin/skills/$composite_skill"
done
cp "$SCRIPT_DIR/../../../scripts/check-public-safety.sh" "$CASE/plugin/scripts/check-public-safety.sh"
SCRIPT="$CASE/plugin/skills/return-to-town/scripts/refresh-merge"
# shellcheck disable=SC2016 # Scale the copied code's literal request/composite bounds.
sed -e 's/run 120 bash "$PUBLISH"/run 4 bash "$PUBLISH"/g' \
	-e 's/run "$deadline" bash "$PUBLISH"/run 16 bash "$PUBLISH"/g' "$SCRIPT" >"$CASE/scaled"
cat "$CASE/scaled" >"$SCRIPT"
for composite_file in "$CASE/plugin/skills/quest-log/assets/review-evidence.sh" \
	"$CASE/plugin/skills/return-to-town/scripts/publish-handoff"; do
	sed -e 's/evidence_read 120/evidence_read 4/g' -e 's/read_budget=120/read_budget=4/g' "$composite_file" >"$CASE/scaled"
	cat "$CASE/scaled" >"$composite_file"
done
export TEST_MODE=refresh TEST_COMPOSITE_WINDOW=1
run_case 0
unset TEST_COMPOSITE_WINDOW
SCRIPT=$composite_original
new_case
export TEST_MODE=nested-comments
run_case 4
no_writes
new_case
export TEST_MODE=absent-review
run_case 1
no_writes
# A successful generic fetch may leave a base tracking ref stale in a consumer
# checkout. The actual gate must fetch its selected base despite this config.
new_case
prior_base=$(git -C "$CASE/work" rev-parse origin/main)
git -C "$CASE/work" config remote.origin.fetch '+refs/heads/feat/test:refs/remotes/origin/feat/test'
tree=$(git -C "$CASE/work" rev-parse "$prior_base^{tree}")
next=$(printf 'independent base\n' | git -C "$CASE/work" commit-tree "$tree" -p "$prior_base")
git -C "$CASE/work" push -q origin "$next:refs/heads/main"
[ "$(git -C "$CASE/work" rev-parse origin/main)" = "$prior_base" ] || fail 'fixture did not retain stale base'
run_case 0
[ "$(cat "$TEST_STATE/events")" = "$(printf 'refresh\nverified\npush\npublish\nmerge')" ] || fail 'narrow fetch skipped current base'
[ "$(git -C "$CASE/work" rev-parse origin/main)" = "$next" ] || fail 'selected base was not refreshed'
new_case
run_case 0
[ "$(cat "$TEST_STATE/events")" = merge ] || fail 'ordinary merge path'
[ "$(cat "$TEST_STATE/merge-args")" = "$(printf 'pr\nmerge\n42\n--repo\ngithub.com/acme/widgets\n--merge\n--match-head-commit\n%s' "$TEST_APPROVED")" ] || fail 'guarded arguments'
for mode in ci-fail ci-unknown saturated dynamic check-fail status-fail no-runs forged stale-handshake changed-head fork ancestry-fault foreign absent transport; do
	new_case
	export TEST_MODE=$mode
	case $mode in foreign) expected=6 ;; absent) expected=2 ;; transport | ancestry-fault) expected=4 ;; *) expected=1 ;; esac
	run_case "$expected"
	no_writes
	if [ "$mode" = ancestry-fault ]; then jq -e '.state.failures|length==0' "$CASE/private/context" >/dev/null; fi
done
for conclusion in cancelled action_required stale startup_failure; do
	new_case
	export TEST_MODE=ci-$conclusion
	run_case 1
	no_writes
	jq -e --arg conclusion "$conclusion" '.reason==("exact-head check holds: "+$conclusion)' "$TEST_STATE/out" >/dev/null || fail 'lost check conclusion'
done
new_case
export TEST_MODE=no-automation
run_case 0
new_case
export TEST_MODE=timeout
mutate_context '.deadline_seconds=1'
run_case 4
no_writes
new_case
export TEST_MODE=refresh
run_case 0
[ "$(cat "$TEST_STATE/events")" = "$(printf 'refresh\nverified\npush\npublish\nmerge')" ] || fail 'complete refresh route'
jq -e '.state.phase=="merged" and (.state.failures|length)==1 and (.state.lineage|length)==1' "$CASE/private/context" >/dev/null
for mode in publish-uncertain readback-fail merge-uncertain queued claim-after-refresh; do
	new_case
	export TEST_MODE=$mode
	expected=5
	[ "$mode" != claim-after-refresh ] || expected=6
	run_case "$expected"
	cp "$TEST_STATE/events" "$TEST_STATE/prior"
	run_case 1
	cmp "$TEST_STATE/prior" "$TEST_STATE/events"
done
for edit in '.authority.merge_grant=""' '.extra=true' '.state.phase="refresh-pending"' '.state.failures=[.state.head]' '.regenerate=[["echo","bad\narg"]]' '.generated_paths=["../foreign"]'; do
	new_case
	mutate_context "$edit"
	run_case 1
	no_writes
done
new_case
chmod 644 "$CASE/private/context"
run_case 1
no_writes
new_case
mv "$CASE/private/context" "$CASE/private/real"
ln -s real "$CASE/private/context"
run_case 1
no_writes
new_case
export TEST_MODE=contended
run_case 1
[ "$(rg --no-config -c '^refresh$' "$TEST_STATE/events")" = 2 ] || fail 'two refresh limit'
[ "$(rg --no-config -c '^push$' "$TEST_STATE/events")" = 2 ] || fail 'two pushes'
jq -e '.state.failures|length==3' "$CASE/private/context" >/dev/null
cp "$TEST_STATE/events" "$TEST_STATE/prior"
run_case 1
cmp "$TEST_STATE/prior" "$TEST_STATE/events"
# A repeated proven miss records another observation, not another refresh grant.
new_case
base=$(git -C "$CASE/work" rev-parse origin/main)
tree=$(git -C "$CASE/work" rev-parse "$base^{tree}")
next=$(printf 'moved base\n' | git -C "$CASE/work" commit-tree "$tree" -p "$base")
git -C "$CASE/work" push -q origin "$next:refs/heads/main"
mutate_context ".state.failures=[.state.head] | .state.observations=[{head:.state.head,base:\"$next\",exit:1}]"
run_case 1
no_writes
jq -e '(.state.failures|length)==1 and (.state.observations|length)==2' "$CASE/private/context" >/dev/null
# Fresh base assignments are checked before a cleanly mergeable refresh.
new_case
git -C "$CASE/work" checkout -q main
mkdir -p "$CASE/work/docs/adr"
printf 'record\n' >"$CASE/work/docs/adr/0042-other.md"
git -C "$CASE/work" add docs/adr/0042-other.md
git -C "$CASE/work" commit -qm record
git -C "$CASE/work" push -q origin main
git -C "$CASE/work" checkout -q feat/test
mutate_context '.assignments.numbered=[{path:"docs/adr/0042-own.md",value:"0042",directory:"docs/adr",separator:"-",suffix:".md"}]'
run_case 1
no_writes
new_case
printf '{"version":"3.0.0"}\n' >"$CASE/work/version.json"
git -C "$CASE/work" add version.json
git -C "$CASE/work" commit -qm version
git -C "$CASE/work" push -q origin feat/test
TEST_APPROVED=$(git -C "$CASE/work" rev-parse HEAD)
export TEST_APPROVED
mutate_context ".approved_head=\"$TEST_APPROVED\" | .state.head=\"$TEST_APPROVED\" | .assignments.versions=[{path:\"version.json\",value:\"3.0.0\"}]"
git -C "$CASE/work" checkout -q main
printf '{"version":"4.0.0"}\n' >"$CASE/work/version.json"
git -C "$CASE/work" add version.json
git -C "$CASE/work" commit -qm later-version
git -C "$CASE/work" push -q origin main
git -C "$CASE/work" checkout -q feat/test
run_case 1
no_writes
# The attested managed hook supplies verification exactly once; no command duplicate.
new_case
export TEST_MODE=hook-check
hook="$CASE/work/.git/hooks/pre-push"
cp "$CASE/verify" "$hook"
chmod +x "$hook"
blob=$(git hash-object "$hook")
mutate_context ".verification={mode:\"push-hook\",argv:[],hook_path:\"$hook\",hook_blob:\"$blob\"}"
run_case 0
[ "$(cat "$TEST_STATE/events")" = "$(printf 'refresh\npush\nverified\npublish\nmerge')" ] || fail 'single hook verification owner'
new_case
export TEST_MODE=hook-check
mutate_context '.verification={mode:"push-hook",argv:[],hook_path:"/nonexistent/pre-push",hook_blob:"1111111111111111111111111111111111111111"}'
run_case 1
no_writes
printf 'refresh-merge boundary cases: %s passed\n' "$case_number"
