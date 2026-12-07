#!/usr/bin/env bash
# Behaviour tests for the merge hand-off publication helper.
#
# `gh` is faked on PATH and driven by GH_MODE. `git` is not faked, except in the
# one case that bounds `git ls-remote`: the SHA the whole contract turns on is
# what `git ls-remote` returns, so the fixture builds a real repository with a
# real bare remote and the helper reads it for real.
set -euo pipefail

SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=SCRIPTDIR/../../../scripts/test-fixture-helpers.sh
. "$SCRIPT_DIR/../../../scripts/test-fixture-helpers.sh"

clear_git_env
SCRIPT="$SCRIPT_DIR/../../../skills/return-to-town/scripts/publish-handoff"
ORIGINAL_PATH=$PATH
REPO=acme/widgets
ISSUE=308
PR=42
BRANCH=feat/publish-handoff-308
MARKER='<!-- WORK:TRAJECTORY -->'
SENTINEL='<!-- TRAJECTORY:COMPLETE -->'
passed=0
failed=0
fixture_init publish-handoff-test

ok() {
	passed=$((passed + 1))
	printf '  ok   %s\n' "$1"
}

fail_case() {
	failed=$((failed + 1))
	printf '  FAIL %s: %s\n' "$1" "$2"
}

write_fake_gh() {
	local bin=$1
	mkdir -p "$bin"
	cat >"$bin/gh" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail

state=$FAKE_STATE
serve_comments() {
 local file=$1 page=1 total i header_mode=normal
 total=$(jq length "$file")
 if [ "$paginated" = yes ]; then
  for ((i=0;i<total;i++)); do printf 'read\n' >>"$state/comment-read-count"; done
  cat "$file"
  return
 fi
 case $endpoint in *'&page='*) page=${endpoint##*'&page='} ;; esac
 printf 'read\n' >>"$state/comment-read-count"
 if [ "$page" -eq 2 ] && [ -f "$state/fail-page-two" ]; then exit 1; fi
 if [ -f "$state/comment-link-mode" ]; then header_mode=$(cat "$state/comment-link-mode"); fi
 if [ "$include" = yes ]; then
  printf 'HTTP/2.0 200 OK\r\n'
  if [ "$page" -lt "$total" ]; then
   case $header_mode in
   missing-next) : ;;
   malformed-next) printf 'Link: <https://api.github.com/%s&page=%s>; rel=next\r\n' "${endpoint%&page=*}" "$((page+1))" ;;
   *) printf 'Link: <https://api.github.com/%s&page=%s>; rel="next"\r\n' "${endpoint%&page=*}" "$((page+1))" ;;
   esac
  fi
  printf '\r\n'
 fi
 jq --argjson page "$page" '.[$page-1] // []' "$file"
}
case $1 in
pr)
	shift
	[ "$1" = view ] || exit 97
	shift
	number=$1
	shift
	pr_repo=''
	while [ "$#" -gt 0 ]; do
		case $1 in
		--repo)
			pr_repo=$2
			shift 2
			;;
		*) shift ;;
		esac
	done
	printf '%s\n' "$pr_repo" >"$state/pr-repo"
	printf 'pr-view\n' >>"$state/events"
	case ${GH_MODE:-success} in
	pr-view-fail) exit 1 ;;
	# A partial object first, for a later site that parses a capture on the 124
	# path -- nothing here does, and the spec says so rather than claiming this
	# case observes the discard.
	hang-pr-view)
		printf '{"number": 4'
		exec sleep 30
		;;
	esac
	jq -n \
		--argjson number "${FAKE_PR_NUMBER:-$number}" \
		--arg state "${FAKE_PR_STATE:-OPEN}" \
		--arg branch "$FAKE_BRANCH" \
		--arg oid "$(cat "$state/head-ref-oid")" \
		--arg base "$(cat "$state/pr-base")" \
		--argjson cross "${FAKE_CROSS:-false}" \
		--argjson closes "${FAKE_CLOSES:-[]}" \
		--arg body "${FAKE_BODY:-}" \
		'{number: $number, state: $state, headRefName: $branch,
		  headRefOid: $oid, baseRefName: $base, isCrossRepository: $cross,
		  closingIssuesReferences: $closes, body: $body, author:{login:"author"}}'
	;;
issue)
	shift
	[ "$1" = comment ] || exit 96
	shift
	issue_number=$1
	shift
	body=''
	issue_repo=''
	while [ "$#" -gt 0 ]; do
		case $1 in
		--repo)
			issue_repo=$2
			shift 2
			;;
		--body-file)
			body=$2
			shift 2
			;;
		*) shift ;;
		esac
	done
	[ -n "$body" ] || exit 95
	printf '%s\n' "$issue_repo" >"$state/issue-repo"
	printf '%s\n' "$issue_number" >"$state/issue-number"
	# Real gh accepts a host-qualified --repo and still returns a plain
	# https://github.com/<owner>/<name>/... URL, so the fake must not echo the
	# host prefix back into the path. It also canonicalizes owner/name rather
	# than echoing the case it was given, which FAKE_CANONICAL_REPO reproduces.
	url_repo=${FAKE_CANONICAL_REPO:-${issue_repo#github.com/}}
	printf 'comment-invocation\n' >>"$state/events"
	case ${GH_MODE:-success} in
	comment-fail) exit 1 ;;
	esac
	printf 'post\n' >>"$state/events"
	cp "$body" "$state/comment-body"
	case ${GH_MODE:-success} in
	no-url) printf '\n' ;;
	two-urls) printf 'one\ntwo\n' ;;
	foreign-url) printf '%s\n' 'https://github.com/other/repo/issues/9#issuecomment-73' ;;
	nonnumeric-url) printf '%s\n' "https://github.com/$url_repo/issues/$issue_number#issuecomment-nope" ;;
	# The comment is recorded above and a plausible URL is emitted before the
	# hang, which is the real hazard: the write landed and its response did not
	# arrive. The case then proves the helper reported neither as settled.
	hang-comment)
		printf '%s\n' "https://github.com/$url_repo/issues/$issue_number#issuecomment-73"
		exec sleep 30
		;;
	*) printf '%s\n' "https://github.com/$url_repo/issues/$issue_number#issuecomment-73" ;;
	esac
	;;
api)
	shift
	endpoint=''
	include=no paginated=no
	while [ "$#" -gt 0 ]; do
		case $1 in
		--jq) shift 2 ;;
		--hostname) shift 2 ;;
		--include) include=yes; shift ;;
		--paginate) paginated=yes; shift ;;
		--slurp) shift ;;
		*)
			endpoint=$1
			shift
			;;
		esac
	done
	case $endpoint in
	*/labels/quest-claim%2F*)
		printf 'claim-read\n' >>"$state/events"
		printf '%s\n' "${GH_HOST:-}" >"$state/claim-host"
		case ${CLAIM_MODE:-held} in
		held) printf 'q308-12345678;producer;1\n' ;;
		foreign) printf 'foreign-token;producer;1\n' ;;
		malformed) printf 'bad;description\n' ;;
		absent) printf 'gh: Not Found (HTTP 404)\n' >&2; exit 1 ;;
		transport) printf 'gh: unavailable (HTTP 502)\n' >&2; exit 1 ;;
		esac
		exit 0 ;;
	esac
	printf '%s\n' "$endpoint" >"$state/api-path"
	# Two endpoints share this arm and differ only in the segment after
	# `issues`, so dispatch on the path shape. A prefix match would answer the
	# readback with an issue object.
	case $endpoint in
	*/issues/308/comments*)
		serve_comments "$state/original-comments"
		exit 0 ;;
	*/issues/42/comments*)
		[ ! -f "$state/review-read-fail" ] || exit 1
		serve_comments "$state/review-comments"
		exit 0 ;;
	*/collaborators/*/permission)
		printf '{"permission":"read"}\n'
		exit 0 ;;
	*/issues/comments/*) ;;
	*/issues/*)
		printf 'issue-read\n' >>"$state/events"
		case ${FAKE_ISSUE_MODE:-present} in
		absent) exit 1 ;;
		hang) exec sleep 30 ;;
		esac
		want=${endpoint##*/}
		# The canonical issue URL, which the helper uses to build the comment-URL
		# prefix. Derived from the endpoint, then overridden by
		# FAKE_CANONICAL_REPO exactly as GitHub overrides the requested case.
		path_repo=${endpoint#/repos/}
		path_repo=${path_repo%%/issues/*}
		issue_url="https://github.com/${FAKE_CANONICAL_REPO:-$path_repo}/issues/$want"
		case ${FAKE_ISSUE_MODE:-present} in
		mismatch) jq -n --argjson n "$((want + 1))" --arg u "$issue_url" '{number: $n, html_url: $u}' ;;
		pull) jq -n --argjson n "$want" --arg u "$issue_url" '{number: $n, html_url: $u, pull_request: {url: "x"}}' ;;
		no-url) jq -n --argjson n "$want" '{number: $n}' ;;
		*) jq -n --argjson n "$want" --arg u "$issue_url" '{number: $n, html_url: $u}' ;;
		esac
		exit 0
		;;
	esac
	printf 'api\n' >>"$state/events"
	case ${GH_MODE:-success} in
	read-fail) exit 1 ;;
	hang-readback) exec sleep 30 ;;
	drop-sentinel) grep -vxF -- '<!-- TRAJECTORY:COMPLETE -->' "$state/comment-body" >"$state/served" ;;
	drop-marker) grep -vxF -- '<!-- WORK:TRAJECTORY -->' "$state/comment-body" >"$state/served" ;;
	drop-review-url) sed '/^review-comment-url:/d' "$state/comment-body" >"$state/served" ;;
	drop-handshake) grep -v '^MERGE-READY:' "$state/comment-body" >"$state/served" ;;
	add-cr) sed 's/$/\r/' "$state/comment-body" >"$state/served" ;;
	mangle-body) printf 'something else entirely\n' >"$state/served" ;;
	*) cp "$state/comment-body" "$state/served" ;;
	esac
	jq -n --rawfile body "$state/served" '{body: $body}'
	;;
*) exit 94 ;;
esac
EOF
	chmod +x "$bin/gh"
}

# One fixture per case, so no case can observe another's leftovers.
new_case() { # -- sets CASE, WORK, STATE, BIN, NOTES, HEAD_SHA
	local root
	fixture_scratch "$SCRATCH/case."
	root=$FIXTURE_SCRATCH
	CASE=$root
	WORK="$root/work"
	STATE="$root/state"
	BIN="$root/bin"
	NOTES="$root/notes.md"
	HELPER_PATH=''
	mkdir -p "$STATE"
	write_fake_gh "$BIN"
	git init --quiet --bare "$root/origin.git"
	git init --quiet "$WORK"
	printf 'seed\n' >"$WORK/file.txt"
	git -C "$WORK" add file.txt
	git -C "$WORK" -c user.email=t@example.invalid -c user.name=Test \
		commit --quiet -m 'seed'
	git -C "$WORK" remote add origin "$root/origin.git"
	git -C "$WORK" push --quiet origin "HEAD:refs/heads/$BRANCH"
	HEAD_SHA=$(git -C "$WORK" rev-parse HEAD)
	printf '%s\n' "$HEAD_SHA" >"$STATE/head-ref-oid"
	printf 'main\n' >"$STATE/pr-base"
	jq -n --arg sha "$HEAD_SHA" --arg token 'q308-12345678' '
	 [[{id:71,user:{login:"author"},html_url:"https://github.com/acme/widgets/pull/42#issuecomment-71",
	 body:("<!-- WORK:REVIEW -->\nverdict: approve\nexit: none\nfindings: 0\niterations: 1\nsecurity: not triggered\ndelivered-head-sha: "+$sha+"\nreviewed-head-sha: "+$sha+"\nforge-evidence: complete\ndelivery-evidence: complete\npublication: publish-forge-review-v1\nscope-token: "+$token+"\n\n## Forge whole-branch review\n    forge review: not required (Cast)\n<!-- REVIEW:COMPLETE -->\n")}]]' >"$STATE/review-comments"

	printf 'outcome: handed off - PR #%s green+mergeable, awaiting human merge\nguardrails: just verify passed\n' \
		"$PR" >"$NOTES"
}

run_helper() { # [args...] -- sets RUN_STATUS, RUN_OUT, RUN_ERR
	local closes
	local -a mode_args=() refresh_args=()
	if [ -n "${TEST_REFRESH_CONTEXT:-}" ]; then refresh_args=(--refresh-context "$TEST_REFRESH_CONTEXT"); fi
	if [ "${1-}" = --preflight ]; then
		mode_args=(--preflight)
		shift
	fi
	# Built here, not in a ${VAR:-default}: a literal `}` inside such a default
	# closes the expansion early and the JSON reaches jq as `[{"number": 308]}`,
	# which fakes a failure that has nothing to do with the helper.
	closes=${FAKE_CLOSES:-}
	if [ -z "$closes" ]; then
		closes=$(printf '[{"number": %s,"repository":{"name":"widgets","owner":{"login":"acme"}}}]' "$ISSUE")
	fi
	RUN_STATUS=0
	set +e
	(
		cd "${TEST_WORK_SUBDIR:-$WORK}" || exit 90
		# Exported deliberately, and only by the case that tests it: git's
		# local env vars outrank the working directory, which is the whole
		# point of case_stray_git_env_is_cleared.
		if [ -n "${STRAY_GIT_DIR:-}" ]; then
			export GIT_DIR="$STRAY_GIT_DIR"
		fi
		# Likewise: only the case that tests it exports CDPATH, because an
		# exported empty CDPATH is itself the hardening under test.
		if [ -n "${STRAY_CDPATH:-}" ]; then
			export CDPATH="$STRAY_CDPATH"
		fi
		PATH="$BIN:$ORIGINAL_PATH" \
			FAKE_STATE=$STATE FAKE_BRANCH=${FAKE_BRANCH:-$BRANCH} \
			FAKE_CROSS=${FAKE_CROSS:-false} \
			FAKE_CLOSES="$closes" \
			FAKE_BODY="${FAKE_BODY:-}" \
			FAKE_ISSUE_MODE="${FAKE_ISSUE_MODE:-present}" \
			FAKE_CANONICAL_REPO="${FAKE_CANONICAL_REPO:-}" \
			"${HELPER_PATH:-$SCRIPT}" ${mode_args[@]+"${mode_args[@]}"} ${refresh_args[@]+"${refresh_args[@]}"} --claim-token "${CLAIM_TOKEN-q308-12345678}" "$@"
	) >"$CASE/out" 2>"$CASE/err"
	RUN_STATUS=$?
	set -e
	RUN_OUT=$(cat "$CASE/out")
	RUN_ERR=$(cat "$CASE/err")
}

# The shipped bound is 30 seconds, which no test can wait for, so a case that has
# to reach it runs a copy of the script with that one assignment rewritten to 2.
# The root gets a stub public-safety gate, not a symlink: check-public-safety.sh
# is itself a shim execing $ROOT/skills/quest/scripts/check-public-safety computed
# from its own location, so a symlinked scripts/ resolves back here and finds no
# skills/quest -- case_cdpath_does_not_steer_resolution stubs it for that reason.
# The grep is the point: a renamed constant fails loudly here rather than silently
# restoring a 30-second wait nothing would ever hit.
short_bound_helper() { # -- sets HELPER_PATH
	local root copy
	root="$CASE/bounded-root"
	copy="$root/skills/return-to-town/scripts/publish-handoff"
	mkdir -p "$root/skills/return-to-town/scripts" "$root/scripts"
	cp -R "$SCRIPT_DIR/../../../skills/quest-log" "$root/skills/quest-log"
	cp "$SCRIPT_DIR/../../../skills/return-to-town/scripts/refresh-context.jq" "$root/skills/return-to-town/scripts/refresh-context.jq"
	printf '#!/usr/bin/env bash\nexit 0\n' >"$root/scripts/check-public-safety.sh"
	chmod +x "$root/scripts/check-public-safety.sh"
	sed 's/^NETWORK_BOUND_SECONDS=30$/NETWORK_BOUND_SECONDS=2/' "$SCRIPT" >"$copy"
	grep -qxF 'NETWORK_BOUND_SECONDS=2' "$copy" || return 1
	chmod +x "$copy"
	HELPER_PATH=$copy
}

# Only the ls-remote case installs this. Everything but ls-remote is the real git,
# whose path is baked in here because the shim shadows it on PATH.
write_fake_git() { # bin
	local bin=$1
	cat >"$bin/git" <<EOF
#!/usr/bin/env bash
set -euo pipefail
if [ "\${1:-}" = ls-remote ]; then
	exec sleep 30
fi
exec '$(command -v git)' "\$@"
EOF
	chmod +x "$bin/git"
}

expect_status() { # label expected
	if [ "$RUN_STATUS" -eq "$2" ]; then
		return 0
	fi
	fail_case "$1" "expected exit $2, got $RUN_STATUS (stderr: $RUN_ERR)"
	return 1
}

expect_stderr() { # label substring
	case $RUN_ERR in
	*"$2"*) return 0 ;;
	esac
	fail_case "$1" "stderr did not mention '$2' (stderr: $RUN_ERR)"
	return 1
}

# --- argument and notes validation -----------------------------------------

case_usage() {
	local label='no arguments is a fault, not a finding'
	new_case
	run_helper
	expect_status "$label" 2 || return 0
	expect_stderr "$label" 'usage: publish-handoff' || return 0
	ok "$label"
}

case_bad_repo() {
	local label='a repository that is not owner/name is rejected'
	new_case
	run_helper acme "$ISSUE" "$PR" "$NOTES"
	expect_status "$label" 1 || return 0
	expect_stderr "$label" 'repository is invalid' || return 0
	run_helper a/b/c "$ISSUE" "$PR" "$NOTES"
	expect_status "$label" 1 || return 0
	run_helper 'acme/wid gets' "$ISSUE" "$PR" "$NOTES"
	expect_status "$label" 1 || return 0
	ok "$label"
}

case_bad_numbers() {
	local label='a non-positive issue or pull request number is rejected'
	new_case
	run_helper "$REPO" 0 "$PR" "$NOTES"
	expect_status "$label" 1 || return 0
	expect_stderr "$label" 'issue number is invalid' || return 0
	run_helper "$REPO" "$ISSUE" 4x "$NOTES"
	expect_status "$label" 1 || return 0
	expect_stderr "$label" 'pull request number is invalid' || return 0
	ok "$label"
}

case_notes_unreadable() {
	local label='missing, empty, and non-regular notes are rejected'
	new_case
	run_helper "$REPO" "$ISSUE" "$PR" "$CASE/absent.md"
	expect_status "$label" 1 || return 0
	expect_stderr "$label" 'not a readable regular file' || return 0
	: >"$CASE/empty.md"
	run_helper "$REPO" "$ISSUE" "$PR" "$CASE/empty.md"
	expect_status "$label" 1 || return 0
	expect_stderr "$label" 'hand-off notes are empty' || return 0
	ln -s "$NOTES" "$CASE/link.md"
	run_helper "$REPO" "$ISSUE" "$PR" "$CASE/link.md"
	expect_status "$label" 1 || return 0
	ok "$label"
}

case_notes_bytes() {
	local label='notes carrying NUL, CR, or non-UTF-8 are rejected'
	new_case
	printf 'outcome: fine\0more\n' >"$CASE/nul.md"
	run_helper "$REPO" "$ISSUE" "$PR" "$CASE/nul.md"
	expect_status "$label" 1 || return 0
	expect_stderr "$label" 'NUL byte' || return 0
	printf 'outcome: fine\r\n' >"$CASE/cr.md"
	run_helper "$REPO" "$ISSUE" "$PR" "$CASE/cr.md"
	expect_status "$label" 1 || return 0
	expect_stderr "$label" 'carriage return' || return 0
	printf 'outcome: \377\376 bad\n' >"$CASE/latin.md"
	run_helper "$REPO" "$ISSUE" "$PR" "$CASE/latin.md"
	expect_status "$label" 1 || return 0
	expect_stderr "$label" 'not UTF-8 text' || return 0
	ok "$label"
}

case_notes_too_large() {
	local label='notes over the size cap are rejected before anything is posted'
	new_case
	awk 'BEGIN { for (i = 0; i < 900; i += 1) print "0123456789" }' >"$CASE/big.md"
	run_helper "$REPO" "$ISSUE" "$PR" "$CASE/big.md"
	expect_status "$label" 1 || return 0
	expect_stderr "$label" 'over the 8192-byte limit' || return 0
	[ ! -f "$STATE/events" ] || {
		fail_case "$label" 'the helper called gh before rejecting oversized notes'
		return 0
	}
	ok "$label"
}

case_notes_carry_markers() {
	local label='notes carrying either annotation marker are rejected'
	new_case
	printf 'outcome: fine\n%s\n' "$MARKER" >"$CASE/marker.md"
	run_helper "$REPO" "$ISSUE" "$PR" "$CASE/marker.md"
	expect_status "$label" 1 || return 0
	expect_stderr "$label" 'this script writes both markers' || return 0
	printf 'outcome: fine\n%s\n' "$SENTINEL" >"$CASE/sentinel.md"
	run_helper "$REPO" "$ISSUE" "$PR" "$CASE/sentinel.md"
	expect_status "$label" 1 || return 0
	expect_stderr "$label" 'this script writes both markers' || return 0
	ok "$label"
}

# Issue #308 defect 1: the handshake was wrapped in backticks, which no
# line-anchored pattern sees. The substring check is what closes it.
case_notes_carry_handshake() {
	local label='regression: a backticked handshake in the notes is rejected'
	new_case
	# shellcheck disable=SC2016 # the backticks are the defect under test, not a substitution
	printf 'outcome: fine\n`MERGE-READY: #%s @ %s`\n' "$PR" "$HEAD_SHA" >"$CASE/tick.md"
	run_helper "$REPO" "$ISSUE" "$PR" "$CASE/tick.md"
	expect_status "$label" 1 || return 0
	expect_stderr "$label" 'this script composes that line itself' || return 0
	printf 'outcome: fine\nMERGE-READY: #%s @ %s\n' "$PR" "$HEAD_SHA" >"$CASE/bare.md"
	run_helper "$REPO" "$ISSUE" "$PR" "$CASE/bare.md"
	expect_status "$label" 1 || return 0
	ok "$label"
}

case_notes_unsafe() {
	local label='a body failing public-safety is rejected before posting'
	new_case
	# Split literal, as scripts/check-public-safety-test.sh does throughout: a
	# denied pattern written whole would make this suite trip the very gate it
	# is checking the helper calls.
	printf 'outcome: fine\nworktree: /Us%s/example-user/src/adept\n' 'ers' \
		>"$CASE/unsafe.md"
	run_helper "$REPO" "$ISSUE" "$PR" "$CASE/unsafe.md"
	expect_status "$label" 1 || return 0
	expect_stderr "$label" 'public-safety validation' || return 0
	case $(cat "$STATE/events" 2>/dev/null || true) in
	*post*)
		fail_case "$label" 'the helper posted a body that failed public-safety'
		return 0
		;;
	esac
	ok "$label"
}

# A fork's head branch is never under the local origin's refs/heads/, so without
# this check the case surfaces later as "the branch moved" -- a permanent refusal
# wearing a transient message, whose stated remedy is to re-run forever.
case_fork_pr() {
	local label='a pull request whose head is in a fork is rejected, naming the fork'
	new_case
	FAKE_CROSS=true run_helper "$REPO" "$ISSUE" "$PR" "$NOTES"
	expect_status "$label" 1 || return 0
	expect_stderr "$label" 'lives in a fork' || return 0
	case $(cat "$STATE/events" 2>/dev/null || true) in
	*post*)
		fail_case "$label" 'the helper posted for a fork pull request'
		return 0
		;;
	esac
	ok "$label"
}

# The public-safety gate exits 0 clean, 1 on a finding, 2 when it could not run.
# Collapsing 2 into the finding branch would report a scanner that never ran as
# one that found a credential -- and re-running, the remedy given for every other
# exit 1, would never clear it.
case_public_safety_fault() {
	local label='a public-safety scan that could not run is a fault, not a finding'
	new_case
	printf '#!/usr/bin/env bash\nexit 2\n' >"$BIN/rg"
	chmod +x "$BIN/rg"
	run_helper "$REPO" "$ISSUE" "$PR" "$NOTES"
	expect_status "$label" 2 || return 0
	expect_stderr "$label" 'public-safety scan could not run' || return 0
	case $(cat "$STATE/events" 2>/dev/null || true) in
	*post*)
		fail_case "$label" 'the helper posted after a scan it could not run'
		return 0
		;;
	esac
	ok "$label"
}

# --- head resolution --------------------------------------------------------

case_pr_not_open() {
	local label='a pull request that is not OPEN is rejected'
	new_case
	FAKE_PR_STATE=CLOSED run_helper "$REPO" "$ISSUE" "$PR" "$NOTES"
	expect_status "$label" 1 || return 0
	expect_stderr "$label" 'is CLOSED, not OPEN' || return 0
	ok "$label"
}

case_pr_number_mismatch() {
	local label='a pull request reporting another number is rejected'
	new_case
	FAKE_PR_NUMBER=99 run_helper "$REPO" "$ISSUE" "$PR" "$NOTES"
	expect_status "$label" 1 || return 0
	expect_stderr "$label" 'reported number 99' || return 0
	ok "$label"
}

case_branch_absent() {
	local label='a head branch absent from origin is rejected'
	new_case
	git -C "$WORK" push --quiet origin ":refs/heads/$BRANCH"
	run_helper "$REPO" "$ISSUE" "$PR" "$NOTES"
	expect_status "$label" 1 || return 0
	expect_stderr "$label" 'has no refs/heads/' || return 0
	ok "$label"
}

# A branch name is passed to `git ls-remote` as a ref pattern, and git globs
# patterns. GitHub will not return a headRefName containing `*`, so this guard
# is defence on the parse of an external response rather than a reachable path
# -- but it is testable, because the fake controls the name.
case_multiple_refs() {
	local label='a head branch matching several refs is rejected'
	new_case
	git -C "$WORK" push --quiet origin 'HEAD:refs/heads/feat/other-308'
	FAKE_BRANCH='feat/*' run_helper "$REPO" "$ISSUE" "$PR" "$NOTES"
	expect_status "$label" 1 || return 0
	expect_stderr "$label" 'expected exactly one' || return 0
	ok "$label"
}

case_head_disagrees() {
	local label='a headRefOid disagreeing with the remote tip is rejected'
	new_case
	printf '%s\n' 0000000000000000000000000000000000000000 >"$STATE/head-ref-oid"
	run_helper "$REPO" "$ISSUE" "$PR" "$NOTES"
	expect_status "$label" 1 || return 0
	expect_stderr "$label" 'the branch moved' || return 0
	expect_stderr "$label" "$HEAD_SHA" || return 0
	ok "$label"
}

# --- preflight --------------------------------------------------------------

case_preflight() {
	local label='preflight validates and composes without posting'
	new_case
	run_helper --preflight "$REPO" "$ISSUE" "$PR" "$NOTES"
	expect_status "$label" 0 || return 0
	[ ! -e "$STATE/claim-host" ] || {
		fail_case "$label" 'preflight verified a claim'
		return 0
	}
	[ "$RUN_OUT" = preflight-ok ] || {
		fail_case "$label" "stdout was '$RUN_OUT', expected preflight-ok"
		return 0
	}
	case $(cat "$STATE/events" 2>/dev/null || true) in
	*post*)
		fail_case "$label" 'preflight posted a comment'
		return 0
		;;
	esac
	ok "$label"
}

# --- the published block ----------------------------------------------------

case_publishes_the_required_shape() {
	local label='the posted body carries both markers and a bare handshake line'
	local expected first last dump
	new_case
	run_helper "$REPO" "$ISSUE" "$PR" "$NOTES"
	expect_status "$label" 0 || return 0
	[ "$RUN_OUT" = "https://github.com/$REPO/issues/$ISSUE#issuecomment-73" ] || {
		fail_case "$label" "stdout was '$RUN_OUT', expected the verified comment URL"
		return 0
	}
	expected="MERGE-READY: #$PR @ $HEAD_SHA"
	grep -qxF -- "$expected" "$STATE/comment-body" || {
		fail_case "$label" "the posted body carries no whole line '$expected'"
		return 0
	}
	first=$(head -n 1 "$STATE/comment-body")
	[ "$first" = "$MARKER" ] || {
		fail_case "$label" "the posted body opens with '$first', not the marker"
		return 0
	}
	last=$(tail -n 1 "$STATE/comment-body")
	[ "$last" = "$SENTINEL" ] || {
		fail_case "$label" "the posted body ends with '$last', not the sentinel"
		return 0
	}
	if ! dump=$(LC_ALL=C od -An -v -t x1 "$STATE/comment-body"); then
		fail_case "$label" 'od could not read the posted body'
		return 0
	fi
	if grep -q ' 0d' <<<"$dump"; then
		fail_case "$label" 'the posted body contains a carriage return'
		return 0
	fi
	grep -qF -- 'outcome: handed off' "$STATE/comment-body" || {
		fail_case "$label" 'the posted body dropped the narrative'
		return 0
	}
	[ "$(cat "$STATE/issue-number")" = "$ISSUE" ] || {
		fail_case "$label" 'the comment was posted on the wrong issue'
		return 0
	}
	ok "$label"
}

case_notes_without_trailing_newline() {
	local label='notes with no trailing newline still yield a bare handshake line'
	new_case
	printf 'outcome: handed off' >"$CASE/nonl.md"
	run_helper "$REPO" "$ISSUE" "$PR" "$CASE/nonl.md"
	expect_status "$label" 0 || return 0
	grep -qxF -- "MERGE-READY: #$PR @ $HEAD_SHA" "$STATE/comment-body" || {
		fail_case "$label" 'the handshake was joined to the narrative'
		return 0
	}
	ok "$label"
}

# --- readback assertions ----------------------------------------------------

# Issue #308 defects 2 and 3: the sentinel was never emitted, twice, and nothing
# noticed. The readback is what notices.
case_stored_missing_sentinel() {
	local label='regression: a stored copy without the sentinel fails, naming it'
	new_case
	GH_MODE=drop-sentinel run_helper "$REPO" "$ISSUE" "$PR" "$NOTES"
	expect_status "$label" 1 || return 0
	expect_stderr "$label" 'missing the closing sentinel' || return 0
	expect_stderr "$label" "$SENTINEL" || return 0
	ok "$label"
}

case_stored_missing_marker() {
	local label='a stored copy without the opening marker fails, naming it'
	new_case
	GH_MODE=drop-marker run_helper "$REPO" "$ISSUE" "$PR" "$NOTES"
	expect_status "$label" 1 || return 0
	expect_stderr "$label" 'missing the opening marker' || return 0
	ok "$label"
}

case_stored_missing_handshake() {
	local label='a stored copy without the handshake fails, quoting the line'
	new_case
	GH_MODE=drop-handshake run_helper "$REPO" "$ISSUE" "$PR" "$NOTES"
	expect_status "$label" 1 || return 0
	expect_stderr "$label" "missing the handshake on its own line: MERGE-READY: #$PR @ $HEAD_SHA" ||
		return 0
	ok "$label"
}

case_stored_carries_cr() {
	local label='a stored copy carrying a carriage return fails, naming it'
	new_case
	GH_MODE=add-cr run_helper "$REPO" "$ISSUE" "$PR" "$NOTES"
	expect_status "$label" 1 || return 0
	expect_stderr "$label" 'carriage return' || return 0
	ok "$label"
}

case_stored_differs() {
	local label='a stored copy differing from the composed body fails'
	new_case
	GH_MODE=mangle-body run_helper "$REPO" "$ISSUE" "$PR" "$NOTES"
	expect_status "$label" 1 || return 0
	ok "$label"
}

# --- GitHub transport -------------------------------------------------------

case_comment_creation_fails() {
	local label='a failed comment creation is reported, not assumed posted'
	new_case
	GH_MODE=comment-fail run_helper "$REPO" "$ISSUE" "$PR" "$NOTES"
	expect_status "$label" 1 || return 0
	expect_stderr "$label" 'was not created' || return 0
	ok "$label"
}

case_readback_fails() {
	local label='a failed readback is reported rather than passing on trust'
	new_case
	GH_MODE=read-fail run_helper "$REPO" "$ISSUE" "$PR" "$NOTES"
	expect_status "$label" 1 || return 0
	expect_stderr "$label" 'could not be read back' || return 0
	ok "$label"
}

case_bad_comment_url() {
	local label='a comment URL naming another target or no id is rejected'
	new_case
	GH_MODE=foreign-url run_helper "$REPO" "$ISSUE" "$PR" "$NOTES"
	expect_status "$label" 1 || return 0
	expect_stderr "$label" 'does not name' || return 0
	GH_MODE=nonnumeric-url run_helper "$REPO" "$ISSUE" "$PR" "$NOTES"
	expect_status "$label" 1 || return 0
	expect_stderr "$label" 'no numeric comment id' || return 0
	GH_MODE=no-url run_helper "$REPO" "$ISSUE" "$PR" "$NOTES"
	expect_status "$label" 1 || return 0
	expect_stderr "$label" 'no usable comment URL' || return 0
	GH_MODE=two-urls run_helper "$REPO" "$ISSUE" "$PR" "$NOTES"
	expect_status "$label" 1 || return 0
	ok "$label"
}

case_pr_view_fails() {
	local label='a pull request that cannot be read is a fault, not a finding'
	new_case
	GH_MODE=pr-view-fail run_helper "$REPO" "$ISSUE" "$PR" "$NOTES"
	expect_status "$label" 2 || return 0
	expect_stderr "$label" 'could not be read' || return 0
	ok "$label"
}

# --- bounded network calls ---------------------------------------------------

case_timeout_discards_capture() {
	local label='a bounded writer loses its partial stdout capture on timeout'
	local root function_file writer out err rc=0
	fixture_scratch "$SCRATCH/discard."
	root=$FIXTURE_SCRATCH
	function_file="$root/bounded-call.sh"
	writer="$root/partial-writer.sh"
	out="$root/out"
	err="$root/err"
	# Exercise the shipped function, not the helper's outer stdout: the helper
	# refuses to parse on timeout before that stream could expose the capture.
	awk '/^bounded_call\(\)/ { copying=1 } copying { print } copying && /^}/ { exit }' \
		"$SCRIPT" >"$function_file"
	[ -s "$function_file" ] || {
		fail_case "$label" 'the bounded function could not be extracted'
		return 0
	}
	# shellcheck source=/dev/null
	. "$function_file"
	cat >"$writer" <<'WRITER'
#!/usr/bin/env bash
printf '%s' '{"partial":'
printf '%s\n' 'partial written' >&2
exec sleep 30
WRITER
	chmod +x "$writer"
	{ bounded_call 1 "$out" "$err" "$writer" || rc=$?; } 2>/dev/null
	[ "$rc" -eq 124 ] || {
		fail_case "$label" "expected bound exceeded (124), got $rc"
		return 0
	}
	grep -qxF 'partial written' "$err" || {
		fail_case "$label" 'the writer did not emit its partial payload before blocking'
		return 0
	}
	[ -f "$out" ] && [ ! -s "$out" ] || {
		fail_case "$label" 'the timed-out writer retained its partial stdout capture'
		return 0
	}
	ok "$label"
}

case_pr_view_times_out() {
	local label='a pull request read that exceeds the bound is a named fault'
	new_case
	short_bound_helper || {
		fail_case "$label" 'the bound constant could not be rewritten'
		return 0
	}
	GH_MODE=hang-pr-view run_helper "$REPO" "$ISSUE" "$PR" "$NOTES"
	expect_status "$label" 2 || return 0
	expect_stderr "$label" "reading pull request $REPO#$PR" || return 0
	expect_stderr "$label" 'network bound' || return 0
	expect_stderr "$label" 'nothing was posted' || return 0
	[ ! -e "$STATE/comment-body" ] || {
		fail_case "$label" 'a comment was posted despite the timed-out read'
		return 0
	}
	ok "$label"
}

case_issue_read_times_out() {
	local label='a destination read that exceeds the bound is a named fault'
	new_case
	short_bound_helper || {
		fail_case "$label" 'the bound constant could not be rewritten'
		return 0
	}
	FAKE_ISSUE_MODE=hang run_helper "$REPO" "$ISSUE" "$PR" "$NOTES"
	expect_status "$label" 2 || return 0
	expect_stderr "$label" "reading the hand-off destination $REPO#$ISSUE" || return 0
	expect_stderr "$label" 'network bound' || return 0
	ok "$label"
}

case_ls_remote_times_out() {
	local label='an origin read that exceeds the bound is a named fault'
	new_case
	short_bound_helper || {
		fail_case "$label" 'the bound constant could not be rewritten'
		return 0
	}
	write_fake_git "$BIN"
	run_helper "$REPO" "$ISSUE" "$PR" "$NOTES"
	expect_status "$label" 2 || return 0
	expect_stderr "$label" "reading refs/heads/$BRANCH from origin" || return 0
	expect_stderr "$label" 'network bound' || return 0
	# The "nothing was posted" guard lives in case_pr_view_times_out alone: all
	# three time out ahead of compose_body, so one case settles the pre-write path.
	ok "$label"
}

case_comment_write_times_out() {
	local label='a write that exceeds the bound reports an indeterminate comment'
	new_case
	short_bound_helper || {
		fail_case "$label" 'the bound constant could not be rewritten'
		return 0
	}
	GH_MODE=hang-comment run_helper "$REPO" "$ISSUE" "$PR" "$NOTES"
	expect_status "$label" 2 || return 0
	expect_stderr "$label" "creating the hand-off comment on $REPO#$ISSUE" || return 0
	expect_stderr "$label" 'network bound' || return 0
	expect_stderr "$label" 'may or may not have landed' || return 0
	# The fake recorded the write and emitted a URL before hanging. Both assertions
	# below are the contract: the helper must not claim nothing was posted, and it
	# must not print a verified URL it never verified.
	[ -e "$STATE/comment-body" ] || {
		fail_case "$label" 'the fixture did not record the write it is meant to model'
		return 0
	}
	[ -z "$RUN_OUT" ] || {
		fail_case "$label" "stdout carried '$RUN_OUT' for an unverified write"
		return 0
	}
	ok "$label"
}

case_readback_times_out() {
	local label='a readback that exceeds the bound names the comment it could not verify'
	new_case
	short_bound_helper || {
		fail_case "$label" 'the bound constant could not be rewritten'
		return 0
	}
	GH_MODE=hang-readback run_helper "$REPO" "$ISSUE" "$PR" "$NOTES"
	expect_status "$label" 2 || return 0
	expect_stderr "$label" 'reading back the stored hand-off comment' || return 0
	expect_stderr "$label" "https://github.com/$REPO/issues/$ISSUE#issuecomment-73" || return 0
	expect_stderr "$label" 'was not verified' || return 0
	[ -z "$RUN_OUT" ] || {
		fail_case "$label" "stdout carried '$RUN_OUT' for an unverified comment"
		return 0
	}
	ok "$label"
}

# The minimal PATH carries bash alone: `#!/usr/bin/env bash` resolves the
# interpreter through PATH too, so an empty one fails at exec with 127 and never
# reaches the check under test.
case_missing_command() {
	local label='a missing required command is a fault naming the command'
	local minimal
	new_case
	minimal="$CASE/minbin"
	mkdir -p "$minimal"
	ln -s "$(command -v bash)" "$minimal/bash"
	RUN_STATUS=0
	set +e
	(
		cd "$WORK" || exit 90
		PATH="$minimal" FAKE_STATE=$STATE FAKE_BRANCH=$BRANCH \
			"$SCRIPT" --claim-token q308-12345678 "$REPO" "$ISSUE" "$PR" "$NOTES"
	) >"$CASE/out" 2>"$CASE/err"
	RUN_STATUS=$?
	set -e
	RUN_ERR=$(cat "$CASE/err")
	expect_status "$label" 2 || return 0
	expect_stderr "$label" 'required command is unavailable' || return 0
	ok "$label"
}

case_missing_sleep() {
	local label='missing sleep is named before network calls' minimal tool
	new_case
	minimal="$CASE/no-sleep"
	mkdir "$minimal"
	for tool in bash gh jq git grep rg iconv od awk wc tail cat tr mktemp rm; do
		if [ "$tool" = gh ]; then
			ln -s "$BIN/gh" "$minimal/gh"
		else
			ln -s "$(command -v "$tool")" "$minimal/$tool"
		fi
	done
	RUN_STATUS=0
	(
		cd "$WORK" || exit 90
		PATH="$minimal" FAKE_STATE=$STATE FAKE_BRANCH=$BRANCH \
			"$SCRIPT" --claim-token q308-12345678 "$REPO" "$ISSUE" "$PR" "$NOTES"
	) >"$CASE/out" 2>"$CASE/err" || RUN_STATUS=$?
	RUN_ERR=$(cat "$CASE/err")
	expect_status "$label" 2 || return 0
	expect_stderr "$label" 'required command is unavailable: sleep' || return 0
	if [ -s "$CASE/out" ] || [ -s "$STATE/events" ]; then
		fail_case "$label" 'missing sleep reached a network call or emitted success output'
		return 0
	fi
	ok "$label"
}

# Issue #308 defect 4: a worker died mid-hand-off. The helper cannot resurrect
# it; what it guarantees is that the successor's remedy is simply to run again,
# because every run appends a fresh complete block and latest-complete-wins.
case_rerun_is_safe() {
	local label='regression: re-running after an unverified attempt posts a fresh complete block'
	new_case
	GH_MODE=read-fail run_helper "$REPO" "$ISSUE" "$PR" "$NOTES"
	expect_status "$label" 1 || return 0
	run_helper "$REPO" "$ISSUE" "$PR" "$NOTES"
	expect_status "$label" 0 || return 0
	grep -qxF -- "$MARKER" "$STATE/comment-body" || {
		fail_case "$label" 'the second attempt did not post a complete block'
		return 0
	}
	grep -qxF -- "$SENTINEL" "$STATE/comment-body" || {
		fail_case "$label" 'the second attempt did not post a complete block'
		return 0
	}
	grep -qxF -- "MERGE-READY: #$PR @ $HEAD_SHA" "$STATE/comment-body" || {
		fail_case "$label" 'the second attempt did not post the handshake'
		return 0
	}
	ok "$label"
}

# The transposition case, and the one the whole destination binding exists for.
# Every other check in resolve_destination passes here: the issue is real, open,
# not a pull request, and reports the number asked for. Only the pull request's
# own statement of what it closes disagrees.
case_issue_not_closed_by_pr() {
	local label='an ISSUE the pull request does not close is refused, naming both'
	new_case
	FAKE_CLOSES='[{"number": 999}]' run_helper "$REPO" "$ISSUE" "$PR" "$NOTES"
	expect_status "$label" 1 || return 0
	expect_stderr "$label" '999' || return 0
	expect_stderr "$label" "$ISSUE" || return 0
	case $(cat "$STATE/events" 2>/dev/null || true) in
	*post*)
		fail_case "$label" 'the helper posted to an issue the pull request does not close'
		return 0
		;;
	esac
	ok "$label"
}

case_pr_no_closing_issue() {
	local label='a pull request declaring no closing issue is refused as uncorroborated'
	new_case
	FAKE_CLOSES='[]' run_helper "$REPO" "$ISSUE" "$PR" "$NOTES"
	expect_status "$label" 1 || return 0
	expect_stderr "$label" 'Closes #' || return 0
	case $(cat "$STATE/events" 2>/dev/null || true) in
	*post*)
		fail_case "$label" 'the helper posted without corroborating the destination'
		return 0
		;;
	esac
	ok "$label"
}

case_pr_refs_trailer_binds() {
	local label='a pull request whose only binding is a Refs trailer for the issue is accepted'
	new_case
	FAKE_CLOSES='[]' FAKE_BODY=$'Summary\n\nRefs #'"$ISSUE" run_helper "$REPO" "$ISSUE" "$PR" "$NOTES"
	expect_status "$label" 0 || return 0
	case $(cat "$STATE/events" 2>/dev/null || true) in
	*post*) ;;
	*)
		fail_case "$label" 'the helper did not post for a Refs-bound pull request'
		return 0
		;;
	esac
	ok "$label"
}

case_pr_refs_other_issue_refused() {
	local label='a Refs trailer naming another issue does not corroborate the destination'
	new_case
	FAKE_CLOSES='[]' FAKE_BODY='Refs #999' run_helper "$REPO" "$ISSUE" "$PR" "$NOTES"
	expect_status "$label" 1 || return 0
	expect_stderr "$label" 'Refs #' || return 0
	case $(cat "$STATE/events" 2>/dev/null || true) in
	*post*)
		fail_case "$label" 'the helper posted for a Refs trailer naming another issue'
		return 0
		;;
	esac
	ok "$label"
}

case_issue_not_corroborated() {
	local label='an unreadable destination is a fault and a mismatched one is a finding'
	new_case
	FAKE_ISSUE_MODE=absent run_helper "$REPO" "$ISSUE" "$PR" "$NOTES"
	expect_status "$label" 2 || return 0
	expect_stderr "$label" 'could not be read' || return 0
	case $(cat "$STATE/events" 2>/dev/null || true) in
	*post*)
		fail_case "$label" 'the helper posted to an unreadable destination'
		return 0
		;;
	esac
	new_case
	FAKE_ISSUE_MODE=mismatch run_helper "$REPO" "$ISSUE" "$PR" "$NOTES"
	expect_status "$label" 1 || return 0
	expect_stderr "$label" 'not 308' || return 0
	case $(cat "$STATE/events" 2>/dev/null || true) in
	*post*)
		fail_case "$label" 'the helper posted to a mismatched destination'
		return 0
		;;
	esac
	ok "$label"
}

case_issue_is_pull_request() {
	local label='an ISSUE naming a pull request is refused before anything is posted'
	new_case
	FAKE_ISSUE_MODE=pull run_helper "$REPO" "$ISSUE" "$PR" "$NOTES"
	expect_status "$label" 1 || return 0
	expect_stderr "$label" 'is a pull request, not an issue' || return 0
	case $(cat "$STATE/events" 2>/dev/null || true) in
	*post*)
		fail_case "$label" 'the helper posted to a pull request'
		return 0
		;;
	esac
	ok "$label"
}

# Asserts the right answer rather than a refusal: the failure this guards is a
# silent wrong SHA, not an error. A second repository with a different commit on
# the same branch name is what GIT_DIR points at.
case_stray_git_env_is_cleared() {
	local label='the head SHA is read from the checkout own origin, not from GIT_DIR'
	local decoy decoy_sha posted
	new_case
	decoy="$CASE/decoy"
	git init --quiet "$decoy"
	printf 'decoy\n' >"$decoy/file.txt"
	git -C "$decoy" add file.txt
	git -C "$decoy" -c user.email=t@example.invalid -c user.name=Test \
		commit --quiet -m 'decoy'
	git init --quiet --bare "$CASE/decoy-origin.git"
	git -C "$decoy" remote add origin "$CASE/decoy-origin.git"
	git -C "$decoy" push --quiet origin "HEAD:refs/heads/$BRANCH"
	decoy_sha=$(git -C "$decoy" rev-parse HEAD)
	if [ "$decoy_sha" = "$HEAD_SHA" ]; then
		fail_case "$label" 'the decoy repository produced the same SHA, so the case proves nothing'
		return 0
	fi
	STRAY_GIT_DIR="$decoy/.git" run_helper "$REPO" "$ISSUE" "$PR" "$NOTES"
	expect_status "$label" 0 || return 0
	posted=$(grep '^MERGE-READY:' "$STATE/comment-body" 2>/dev/null || true)
	case $posted in
	*"$HEAD_SHA"*) ok "$label" ;;
	*"$decoy_sha"*)
		fail_case "$label" 'the handshake carried the SHA from the repository GIT_DIR named'
		;;
	*) fail_case "$label" "no usable handshake was posted (got: $posted)" ;;
	esac
}

# GitHub canonicalizes owner/name in every URL it returns, so the URL of a
# comment the helper just created does not carry the case the caller supplied.
# Deriving the expected prefix from the REPO argument turns that into an exit 1
# on a hand-off that was in fact published -- a success reported as a failure,
# whose documented remedy is to re-run and post another one.
case_repo_case_variant_is_canonicalized() {
	local label='a case-variant REPO still verifies against the canonical comment URL'
	local variant
	new_case
	variant=$(printf '%s' "$REPO" | tr '[:lower:]' '[:upper:]')
	FAKE_CANONICAL_REPO="$REPO" run_helper "$variant" "$ISSUE" "$PR" "$NOTES"
	expect_status "$label" 0 || return 0
	[ "$RUN_OUT" = "https://github.com/$REPO/issues/$ISSUE#issuecomment-73" ] || {
		fail_case "$label" "expected the canonical comment URL, got: $RUN_OUT"
		return 0
	}
	ok "$label"
}

# The prefix now comes from the destination response, so a response without one
# is a fault *before* the write rather than an exit 1 after it. An empty
# html_url leaves the prefix `#issuecomment-`, which a case pattern anchors at
# the start, so it matches no absolute URL -- the helper would still fail
# closed, but only once the comment had been created, which is the post-write
# refusal R13 exists to remove. Hence the assertion on the events log.
case_destination_url_missing() {
	local label='a destination response carrying no html_url is a fault'
	new_case
	FAKE_ISSUE_MODE=no-url run_helper "$REPO" "$ISSUE" "$PR" "$NOTES"
	expect_status "$label" 2 || return 0
	expect_stderr "$label" 'canonical URL' || return 0
	case $(cat "$STATE/events" 2>/dev/null || true) in
	*post*)
		fail_case "$label" 'the helper posted despite an unusable destination response'
		return 0
		;;
	esac
	ok "$label"
}

# REPO becomes a REST path segment twice, so it needs the segment-shape
# discipline ISSUE and the comment id already get. The charset check permits `.`
# and `/`, which is not enough: `../..` carries exactly one slash and two
# non-empty halves, so it passes every other test.
case_repo_path_segments() {
	local label='a repository whose segments are dot, dot-dot, or option-shaped is rejected'
	local candidate
	new_case
	for candidate in '../..' 'acme/..' './x' '-x/y' '.hidden/x'; do
		run_helper "$candidate" "$ISSUE" "$PR" "$NOTES"
		if [ "$RUN_STATUS" -ne 1 ]; then
			fail_case "$label" "expected exit 1 for repository '$candidate', got $RUN_STATUS"
			return 0
		fi
		case $RUN_ERR in
		*repository*) ;;
		*)
			fail_case "$label" "the refusal of '$candidate' did not name the repository: $RUN_ERR"
			return 0
			;;
		esac
	done
	case $(cat "$STATE/events" 2>/dev/null || true) in
	*post*)
		fail_case "$label" 'the helper posted despite an invalid repository'
		return 0
		;;
	esac
	ok "$label"
}

# A validation that silently did not run is the failure class this script states
# it exists to prevent. iconv, od, cat and tail all take the notes path as a
# bare operand, so a path beginning with `-` is consumed as an option and three
# of the byte checks return clean having read stdin instead of the file.
case_notes_option_shaped() {
	local label='notes at a path beginning with a dash are still read, not parsed as an option'
	new_case
	# In $WORK, because that is the helper's working directory, so the bare
	# `-s` argument below names this file and nothing else.
	printf 'outcome: \377\376 bad\n' >"$WORK/-s"
	run_helper "$REPO" "$ISSUE" "$PR" "-s" </dev/null
	expect_status "$label" 1 || return 0
	expect_stderr "$label" 'not UTF-8 text' || return 0
	ok "$label"
}

# `cd` consults CDPATH whenever its operand is relative and does not begin with
# ./ or ../, and echoes the directory it picked -- so the command substitution
# that resolves the script's own location captures a doubled value, and picks it
# from a directory the caller's environment named. The documented invocation is
# absolute and immune; a relative one is not, and the script would exit 1 (the
# status reserved for "a hand-off condition failed") on a fault it never named.
case_cdpath_does_not_steer_resolution() {
	local label='a relative invocation under an exported CDPATH still resolves the scripts own root'
	local plug decoy
	new_case
	plug="$WORK/plug"
	mkdir -p "$plug/skills/return-to-town/scripts" "$plug/scripts"
	cp "$SCRIPT" "$plug/skills/return-to-town/scripts/publish-handoff"
	cp -R "$SCRIPT_DIR/../../../skills/quest-log" "$plug/skills/quest-log"
	cp "$SCRIPT_DIR/../../../skills/return-to-town/scripts/refresh-context.jq" "$plug/skills/return-to-town/scripts/refresh-context.jq"
	chmod +x "$plug/skills/return-to-town/scripts/publish-handoff"
	printf '#!/usr/bin/env bash\nexit 0\n' >"$plug/scripts/check-public-safety.sh"
	chmod +x "$plug/scripts/check-public-safety.sh"
	# A decoy that satisfies the same relative operand, so CDPATH has a match to
	# make. Its public-safety gate refuses, which is what a hijacked root costs.
	decoy="$CASE/decoy-root"
	mkdir -p "$decoy/plug/skills/return-to-town/scripts" "$decoy/plug/scripts"
	printf '#!/usr/bin/env bash\nexit 1\n' >"$decoy/plug/scripts/check-public-safety.sh"
	chmod +x "$decoy/plug/scripts/check-public-safety.sh"
	HELPER_PATH='plug/skills/return-to-town/scripts/publish-handoff' \
		STRAY_CDPATH="$decoy" \
		run_helper "$REPO" "$ISSUE" "$PR" "$NOTES"
	expect_status "$label" 0 || return 0
	grep -qxF -- '<!-- TRAJECTORY:COMPLETE -->' "$STATE/comment-body" || {
		fail_case "$label" 'no complete block was posted'
		return 0
	}
	ok "$label"
}

case_claim_gate() {
	local label='canonical claim gate blocks handoff writes' claim expected
	for claim in absent foreign malformed transport; do
		new_case
		CLAIM_MODE=$claim run_helper "$REPO" "$ISSUE" "$PR" "$NOTES"
		case $claim in absent) expected=2 ;; transport) expected=4 ;; *) expected=6 ;; esac
		if [ "$RUN_STATUS" -ne "$expected" ] || [ ! -f "$NOTES" ] ||
			grep -q '^post$' "$STATE/events" || [ "$(cat "$STATE/claim-host")" != github.com ]; then
			fail_case "$label" "$claim status/write/host/retention failed ($RUN_STATUS)"
			return 0
		fi
		case $RUN_ERR in *'local checkout:'*) ;; *)
			fail_case "$label" 'missing checkout diagnostic'
			return 0
			;;
		esac
	done
	new_case
	CLAIM_TOKEN=q999-12345678 run_helper "$REPO" "$ISSUE" "$PR" "$NOTES"
	if [ "$RUN_STATUS" -eq 0 ] || [ -f "$STATE/events" ]; then
		fail_case "$label" 'wrong token issue reached remote read/write'
		return 0
	fi
	new_case
	FAKE_CLOSES='[{"number":308,"repository":{"name":"other","owner":{"login":"acme"}}}]' \
		run_helper "$REPO" "$ISSUE" "$PR" "$NOTES"
	if [ "$RUN_STATUS" -eq 0 ] || grep -q '^post$' "$STATE/events" || [ -e "$STATE/claim-host" ]; then
		fail_case "$label" 'same-number foreign repository reached claim or comment'
		return 0
	fi
	ok "$label"
}

case_invalid_claim_tokens() {
	local label='invalid claim tokens stop before remote reads' token
	for token in '' q0-12345678 q308-1234567g malformed; do
		new_case
		CLAIM_TOKEN=$token run_helper "$REPO" "$ISSUE" "$PR" "$NOTES"
		if [ "$RUN_STATUS" -eq 0 ] || [ -e "$STATE/events" ]; then
			fail_case "$label" 'invalid token reached GitHub'
			return 0
		fi
	done
	ok "$label"
}

case_full_page_continuation() {
	local name='full evidence pages require conclusive continuation' mode
	for mode in missing-next malformed-next read-fault terminal; do
		new_case
		jq --arg mode "$mode" '. as $p | [[range(1;101)|if .==71 then $p[0][0] else
		 {id:.,user:{login:"outsider"},html_url:("https://github.com/acme/widgets/pull/42#issuecomment-"+tostring),body:"discussion"} end]] +
		 (if $mode=="terminal" then [] else [[$p[0][0]|.id=101|.html_url="https://github.com/acme/widgets/pull/42#issuecomment-101"|
		 .body|=sub("q308-12345678";"q308-deadbeef")]] end)' "$STATE/review-comments" >"$STATE/changed"
		mv "$STATE/changed" "$STATE/review-comments"
		printf '%s\n' "$mode" >"$STATE/comment-link-mode"
		[ "$mode" != read-fault ] || touch "$STATE/fail-page-two"
		run_helper "$REPO" "$ISSUE" "$PR" "$NOTES"
		if [ "$mode" = terminal ]; then
			if [ "$RUN_STATUS" -ne 0 ]; then
				fail_case "$name" 'terminal full page refused'
				return
			fi
		else
			if [ "$RUN_STATUS" -eq 0 ] || [ -f "$STATE/comment-body" ]; then
				fail_case "$name" "$mode selected older evidence"
				return
			fi
		fi
		if [ "$(wc -l <"$STATE/comment-read-count")" -ne 2 ]; then
			fail_case "$name" "$mode did not resolve page two"
			return
		fi
	done
	ok "$name"
}
case_full_page_continuation
[ "$failed" -eq 0 ] || exit 1

case_comment_page_cap() {
	local name='evidence stops before requesting a sixth page'
	new_case
	jq -n '[range(6) as $p|[range(100) as $i|{id:($p*100+$i+1),user:{login:"outsider"},html_url:("https://github.com/acme/widgets/pull/42#issuecomment-"+($p*100+$i+1|tostring)),body:"discussion"}]]' >"$STATE/review-comments"
	run_helper "$REPO" "$ISSUE" "$PR" "$NOTES"
	if [ "$RUN_STATUS" -eq 0 ] || [ "$(wc -l <"$STATE/comment-read-count")" -ne 5 ]; then
		fail_case "$name" 'reader exceeded the five-page evidence budget'
	fi
}
case_comment_page_cap
[ "$failed" -eq 0 ] || exit 1

case_outer_evidence_edges() {
	local name='forge payload and readback binding are required'
	new_case
	jq '.[0][0].body |= sub("\n    [^\n]+\n";"\n")' "$STATE/review-comments" >"$STATE/changed"
	mv "$STATE/changed" "$STATE/review-comments"
	run_helper "$REPO" "$ISSUE" "$PR" "$NOTES"
	if [ "$RUN_STATUS" -eq 0 ] || [ -f "$STATE/comment-body" ]; then
		fail_case "$name" 'missing forge payload accepted'
	fi
	new_case
	GH_MODE=drop-review-url run_helper "$REPO" "$ISSUE" "$PR" "$NOTES"
	if [ "$RUN_STATUS" -ne 1 ] || [[ $RUN_ERR != *revalidate* ]]; then
		fail_case "$name" 'unbound stored body was described as usable'
	fi
}
case_outer_evidence_edges
[ "$failed" -eq 0 ] || exit 1

case_refresh_evidence() {
	local name='refresh context proves base-only coverage and original authority'
	local fault original captured current physical private tree clean label
	for fault in good local-head base subdir lineage hook-tree replace-tree duplicate-token duplicate-url authority original privacy; do
		new_case
		original=$HEAD_SHA
		git -C "$WORK" checkout --quiet -b captured-base
		printf 'base addition\n' >"$WORK/base-addition"
		git -C "$WORK" add base-addition
		git -C "$WORK" -c user.email=t@example.invalid -c user.name=Test commit --quiet -m base
		captured=$(git -C "$WORK" rev-parse HEAD)
		git -C "$WORK" checkout --quiet -b "$BRANCH" "$original"
		git -C "$WORK" -c user.email=t@example.invalid -c user.name=Test merge --quiet --no-ff --no-edit captured-base
		if [ "$fault" = lineage ]; then
			printf 'authored note fix\n' >"$WORK/note"
			git -C "$WORK" add note
			git -C "$WORK" -c user.email=t@example.invalid -c user.name=Test commit --quiet -m note
		fi
		if [ "$fault" = hook-tree ] || [ "$fault" = replace-tree ]; then
			clean=$(git -C "$WORK" rev-parse HEAD)
			printf 'authored merge tree\n' >"$WORK/generated"
			git -C "$WORK" add generated
			tree=$(git -C "$WORK" write-tree)
			current=$(printf 'hook tree\n' | git -C "$WORK" -c user.email=t@example.invalid -c user.name=Test commit-tree "$tree" -p "$original" -p "$captured")
			git -C "$WORK" update-ref HEAD "$current"
			if [ "$fault" = replace-tree ]; then
				git -C "$WORK" replace "$current" "$clean"
				git -C "$WORK" restore --source "$clean" --staged --worktree -- generated
			fi
		fi
		current=$(git -C "$WORK" rev-parse HEAD)
		git -C "$WORK" push --quiet origin "HEAD:refs/heads/$BRANCH"
		printf '%s\n' "$current" >"$STATE/head-ref-oid"
		mkdir "$CASE/private"
		chmod 700 "$CASE/private"
		private=$(CDPATH='' cd -P -- "$CASE/private" && pwd)
		physical=$(CDPATH='' cd -P -- "$WORK" && pwd)
		jq -n --arg work "$physical" --arg branch "$BRANCH" --arg from "$original" --arg base "$captured" --arg to "$current" '
		 {format:"refresh-merge-v1",repo:"acme/widgets",issue:308,pr:42,branch:$branch,base:"main",worktree:$work,approved_head:$from,
		 authority:{role:"campaign-root",merge_grant:"explicit",ownership:"reclaimed ended worker",scope_check:"current",assignment_check:"complete"},
		 assignments:{numbered:[],versions:[]},merge_method:"merge",regenerate:[],generated_paths:[],
		 verification:{mode:"command",argv:["true"],hook_path:"",hook_blob:""},deadline_seconds:120,
		 state:{phase:"pushed",head:$to,failures:[$from],observations:[{head:$from,base:$base,exit:1}],lineage:[{from:$from,base:$base,to:$to}],handshake_url:""}}' >"$private/context"
		chmod 600 "$private/context"
		jq -n --arg sha "$original" '[[{id:72,user:{login:"author"},body:("<!-- WORK:TRAJECTORY -->\nscope-token: q308-12345678\nreview-comment-url: https://github.com/acme/widgets/pull/42#issuecomment-71\nMERGE-READY: #42 @ "+$sha+"\n<!-- TRAJECTORY:COMPLETE -->")}]]' >"$STATE/original-comments"
		if [ "$fault" = duplicate-token ] || [ "$fault" = duplicate-url ]; then
			label=scope-token
			[ "$fault" != duplicate-url ] || label=review-comment-url
			jq --arg field_name "$label" '.[0][0].body += ("\n"+$field_name+":\n")' "$STATE/original-comments" >"$STATE/duplicate"
			cat "$STATE/duplicate" >"$STATE/original-comments"
		fi
		case $fault in
		local-head)
			printf 'new local work\n' >"$WORK/local-note"
			git -C "$WORK" add local-note
			git -C "$WORK" -c user.email=t@example.invalid -c user.name=Test commit --quiet -m local
			;;
		base) printf 'release\n' >"$STATE/pr-base" ;;
		subdir) mkdir "$WORK/subdir" ;;
		authority)
			jq '.authority.merge_grant=""' "$private/context" >"$private/changed"
			cat "$private/changed" >"$private/context"
			;;
		original) printf '[]\n' >"$STATE/original-comments" ;;
		privacy) chmod 644 "$private/context" ;;
		esac
		if [ "$fault" = subdir ]; then
			TEST_WORK_SUBDIR="$WORK/subdir" TEST_REFRESH_CONTEXT="$private/context" run_helper "$REPO" "$ISSUE" "$PR" "$NOTES"
		else
			TEST_REFRESH_CONTEXT="$private/context" run_helper "$REPO" "$ISSUE" "$PR" "$NOTES"
		fi
		if [ "$fault" = good ] || [ "$fault" = subdir ]; then
			if [ "$RUN_STATUS" -ne 0 ] || ! grep -qxF "review-refresh: $original $captured $current" "$STATE/comment-body"; then
				fail_case "$name" "valid base refresh refused: $RUN_ERR"
				return
			fi
		else
			if [ "$RUN_STATUS" -eq 0 ] || [ -f "$STATE/comment-body" ]; then
				fail_case "$name" "unverified $fault accepted"
				return
			fi
		fi
	done
	ok "$name"
}
case_refresh_evidence
[ "$failed" -eq 0 ] || exit 1

case_review_evidence() {
	local name='public phase evidence and exact head required' edit
	for edit in '[]' 'map([.])' \
		'. + [.[0] | .[0].id=72 | .[0].html_url="https://github.com/acme/widgets/pull/42#issuecomment-72" | .[0].body |= sub("scope-token: q308-12345678";"scope-token: q308-12345678\nscope-token:")]' '.[0][0].body |= sub("q308-12345678";"q308-deadbeef")' \
		'.[0][0].body |= sub("reviewed-head-sha: [0-9a-f]+";"reviewed-head-sha: 1111111111111111111111111111111111111111")' \
		'.[0][0].user.login="outsider"' \
		'.[0][0].body |= sub("forge-evidence: complete";"forge-evidence: missing")' \
		'.[0][0].body |= sub("verdict: approve";"verdict: approve\nverdict: approve")' \
		'.[0][0].id="malformed"' \
		'.[0][0].id=71.5 | .[0][0].html_url="https://github.com/acme/widgets/pull/42#issuecomment-71.5"'; do
		new_case
		jq "$edit" "$STATE/review-comments" >"$STATE/changed"
		mv "$STATE/changed" "$STATE/review-comments"
		run_helper "$REPO" "$ISSUE" "$PR" "$NOTES"
		if [ "$RUN_STATUS" -eq 0 ] || [ -f "$STATE/comment-body" ]; then
			fail_case "$name" "invalid evidence accepted: $edit"
			return
		fi
	done
	new_case
	jq '. as $pages | [[range(1;101)|{id:.,user:{login:"outsider"},html_url:("https://github.com/acme/widgets/pull/42#issuecomment-"+tostring),body:"discussion"}],[$pages[0][0]|.id=171|.html_url="https://github.com/acme/widgets/pull/42#issuecomment-171"]]' \
		"$STATE/review-comments" >"$STATE/changed"
	mv "$STATE/changed" "$STATE/review-comments"
	run_helper "$REPO" "$ISSUE" "$PR" "$NOTES"
	if [ "$RUN_STATUS" -ne 0 ]; then
		fail_case "$name" 'valid paginated evidence refused'
		return
	fi
	new_case
	touch "$STATE/review-read-fail"
	run_helper "$REPO" "$ISSUE" "$PR" "$NOTES"
	if [ "$RUN_STATUS" -eq 0 ] || [ -f "$STATE/comment-body" ]; then
		fail_case "$name" 'read fault accepted'
		return
	fi
	ok "$name"
}
case_review_evidence
[ "$failed" -eq 0 ] || exit 1

case_invalid_claim_tokens
case_claim_gate
case_usage
case_bad_repo
case_bad_numbers
case_notes_unreadable
case_notes_bytes
case_notes_too_large
case_notes_carry_markers
case_notes_carry_handshake
case_notes_unsafe
case_fork_pr
case_public_safety_fault
case_pr_not_open
case_pr_number_mismatch
case_branch_absent
case_multiple_refs
case_head_disagrees
case_preflight
case_publishes_the_required_shape
case_notes_without_trailing_newline
case_stored_missing_sentinel
case_stored_missing_marker
case_stored_missing_handshake
case_stored_carries_cr
case_stored_differs
case_comment_creation_fails
case_readback_fails
case_bad_comment_url
case_pr_view_fails
case_timeout_discards_capture
case_pr_view_times_out
case_issue_read_times_out
case_ls_remote_times_out
case_comment_write_times_out
case_readback_times_out
case_missing_command
case_missing_sleep
case_rerun_is_safe
case_issue_not_closed_by_pr
case_pr_no_closing_issue
case_pr_refs_trailer_binds
case_pr_refs_other_issue_refused
case_issue_not_corroborated
case_issue_is_pull_request
case_stray_git_env_is_cleared
case_repo_case_variant_is_canonicalized
case_destination_url_missing
case_repo_path_segments
case_notes_option_shaped
case_cdpath_does_not_steer_resolution

printf 'publish-handoff-test: %s passed, %s failed\n' "$passed" "$failed"
[ "$failed" -eq 0 ]
