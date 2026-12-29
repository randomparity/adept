#!/usr/bin/env bash
# Behaviour tests for the one-shot forge-review publication helper.
set -euo pipefail

SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=SCRIPTDIR/../../../scripts/test-fixture-helpers.sh
. "$SCRIPT_DIR/../../../scripts/test-fixture-helpers.sh"

clear_git_env
SKILL_SOURCE="$SCRIPT_DIR/../../../skills/quest"
ORIGINAL_PATH=$PATH
SYSTEM_CAT=$(command -v cat)
SYSTEM_TAIL=$(command -v tail)
SYSTEM_ICONV=$(command -v iconv)
SYSTEM_UNAME=$(command -v uname)
passed=0
failed=0
fixture_init publish-forge-review-test
# Run every publication case from the installed skill alone.
mkdir -p "$SCRATCH/plugin/skills"
cp -R "$SKILL_SOURCE" "$SCRATCH/plugin/skills/quest"
cp -R "$SCRIPT_DIR/../../../skills/quest-log" "$SCRATCH/plugin/skills/quest-log"
SCRIPT="$SCRATCH/plugin/skills/quest/scripts/publish-forge-review"

ok() {
	passed=$((passed + 1))
	printf '  ok   %s\n' "$1"
}

fail() {
	failed=$((failed + 1))
	printf '  FAIL %s: %s\n' "$1" "$2"
}

write_fakes() {
	local bin=$1
	mkdir -p "$bin"
	cat >"$bin/gh" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail

state=$FAKE_STATE
printf 'invoked\n' >"$state/gh-invoked"
case $1 in
pr)
	shift
	if [ "$1" = view ]; then
		jq -n --arg head "${PUBLICATION_HEAD:-1111111111111111111111111111111111111111}" --argjson issue "${CLOSING_ISSUE:-101}" --arg name "${CLOSING_REPO_NAME:-widgets}" --arg body "${PR_BODY:-}" --arg none "${CLOSING_NONE:-0}" '{number:42,headRefOid:$head,body:$body,closingIssuesReferences:(if $none=="1" then [] else [{number:$issue,repository:{name:$name,owner:{login:"acme"}}}] end)}'
		exit 0
	fi
	[ "$1" = comment ] || exit 97
	shift
	body=''
	comment_repo=''
	while [ "$#" -gt 0 ]; do
		case $1 in
		--repo)
			comment_repo=$2
			shift 2
			;;
		--body-file)
			body=$2
			shift 2
			;;
		*) shift ;;
		esac
	done
	[ -n "$body" ] || exit 96
	printf '%s\n' "$comment_repo" >"$state/comment-repo"
	printf 'comment-invocation\n' >>"$state/events"
	case ${GH_MODE:-success} in
	comment-hang) printf '%s\n' $$ >"$state/hang-pid"; exec sleep 30 ;;
	comment-fail) exit 1 ;;
	esac
	printf 'post\n' >>"$state/events"
	cp "$body" "$state/comment-body"
	case ${GH_MODE:-success} in
	after-write) exit 1 ;;
	missing-url) printf '\n' ;;
	malformed-url) printf '%s\n' 'https://github.com/wrong/repo/pull/42#issuecomment-nope' ;;
	*) printf '%s\n' 'https://github.com/acme/widgets/pull/42#issuecomment-73' ;;
	esac
	;;
api)
	shift
	endpoint=''
	host=''
	while [ "$#" -gt 0 ]; do
		case $1 in
		--jq) shift 2 ;;
		--hostname)
			host=$2
			shift 2
			;;
		*)
			endpoint=$1
			shift
			;;
		esac
	done
	[ -n "$endpoint" ] || exit 94
	case $endpoint in
	*/labels/quest-claim%2F*)
		printf 'claim-read\n' >>"$state/events"
		printf '%s\n' "${GH_HOST:-}" >"$state/claim-host"
		case ${CLAIM_MODE:-held} in
		held) printf 'q101-12345678;producer;1\n' ;;
		foreign) printf 'foreign-token;producer;1\n' ;;
		malformed) printf 'bad;description\n' ;;
		absent) printf 'gh: Not Found (HTTP 404)\n' >&2; exit 1 ;;
		transport) printf 'gh: unavailable (HTTP 502)\n' >&2; exit 1 ;;
		esac
		exit 0 ;;
	esac
	printf '%s\n' "$endpoint" >"$state/api-path"
	printf '%s\n' "$host" >"$state/api-host"
	case ${GH_MODE:-success} in
	read-hang) printf '%s\n' $$ >"$state/hang-pid"; exec sleep 30 ;;
	read-fail) exit 1 ;;
	read-mismatch) jq -n --arg body mismatch '{body: $body}' ;;
	*) jq -n --rawfile body "$state/comment-body" \
		--arg url "${COMMENT_URL:-https://github.com/acme/widgets/pull/42#issuecomment-73}" \
		--arg issue "${COMMENT_ISSUE:-https://api.github.com/repos/acme/widgets/issues/42}" \
		'{body: $body, html_url: $url, issue_url: $issue}' ;;
	esac
	;;
*) exit 95 ;;
esac
EOF
	cat >"$bin/cat" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail

case ${COMPOSE_SOURCE_FAIL:-} in
summary)
	case "$*" in *summary.md) exit 1 ;; esac
	;;
payload)
	case "$*" in *payload.md) exit 1 ;; esac
	;;
esac
exec "$REAL_CAT" "$@"
EOF
	cat >"$bin/iconv" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail

printf 'content-iconv\n' >>"$FAKE_STATE/events"
exec "$REAL_ICONV" "$@"
EOF
	cat >"$bin/tail" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail

if [ "${TAIL_MODE:-success}" = fail ] && [ "${1:-}" != -c ]; then
	exit 1
fi
exec "$REAL_TAIL" "$@"
EOF
	cat >"$bin/uname" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail

printf 'preflight-uname\n' >>"$FAKE_STATE/events"
if [ -n "${FAKE_UNAME:-}" ]; then
	printf '%s\n' "$FAKE_UNAME"
	exit 0
fi
exec "$REAL_UNAME" "$@"
EOF
	cat >"$bin/dispose" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail

disposer=$1
shift
case $disposer in
trash)
	[ "$#" -eq 1 ] || exit 96
	[ "$1" != -- ] || exit 95
	printf 'trash-argv: %s\n' "$1" >>"$FAKE_STATE/events"
	;;
gio)
	[ "$#" -eq 2 ] && [ "$1" = trash ] || exit 94
	shift
	;;
*) exit 98 ;;
esac
path=$1
name=$(basename "$path")
printf 'disposer %s\n' "$disposer" >>"$FAKE_STATE/events"
if ! grep -q '^review-publication-verified:' "$FAKE_LEDGER"; then
	printf 'trash-before-verified\n' >>"$FAKE_STATE/events"
fi
printf 'trash %s\n' "$name" >>"$FAKE_STATE/events"
if [ "${FAIL_TRASH_ON:-}" = "$name" ] || [ "${FAIL_TRASH_ON:-}" = all ]; then
	exit 1
fi
case ${TRASH_NOOP_ON:-} in
"$name") exit 0 ;;
body) case $name in .publish-forge-review.*) exit 0 ;; esac ;;
esac
mv "$path" "$FAKE_STATE/trash/$name"
if [ "${REMOVE_THEN_FAIL_ON:-}" = "$name" ]; then
	exit 1
fi
EOF
	cat >"$bin/trash" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail

exec "$(dirname "$0")/dispose" trash "$@"
EOF
	cat >"$bin/gio" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail

exec "$(dirname "$0")/dispose" gio "$@"
EOF
	chmod +x "$bin/cat" "$bin/dispose" "$bin/gh" "$bin/gio" "$bin/iconv" \
		"$bin/tail" "$bin/trash" "$bin/uname"
}

new_case() {
	local repo mode=${1-required} reason=${2-}
	[ -n "$reason" ] || reason='review was not required after verified scope'
	repo=$(cd "$(mktemp -d "$SCRATCH/repo.XXXXXX")" && pwd -P)
	git -C "$repo" init -q
	git -C "$repo" config user.email test@example.com
	git -C "$repo" config user.name Test
	printf '.agent/\n' >"$repo/.gitignore"
	mkdir -p "$repo/.agent/sdd" "$repo/fakes" "$repo/state/trash"
	chmod 700 "$repo/.agent/sdd"
	git -C "$repo" check-ignore -q .agent/sdd/
	write_fakes "$repo/fakes"
	printf 'safe whole-branch review\n' >"$repo/.agent/sdd/review.md"
	printf 'verdict: approve\nexit: none\nfindings: 0\niterations: 1\nsecurity: not triggered\ndelivered-head-sha: %s\nreviewed-head-sha: %s\nforge-evidence: complete\ndelivery-evidence: complete\npublication: publish-forge-review-v1\nscope-token: q101-12345678\n' \
		1111111111111111111111111111111111111111 1111111111111111111111111111111111111111 >"$repo/.agent/sdd/summary.md"
	{
		if [ "$mode" = required ]; then
			printf 'Final review 0000000000000000000000000000000000000000..1111111111111111111111111111111111111111: retained for PR publication (review %s, ledger %s)\n' "$repo/.agent/sdd/review.md" "$repo/.agent/sdd/ledger"
		else
			printf 'Final review: not-required (reason %s, ledger %s)\n' "$reason" "$repo/.agent/sdd/ledger"
		fi
		printf 'forge-scope-token: q101-12345678\nbranch-review-complete: 1111111111111111111111111111111111111111\ndelivery-complete: acme/widgets#42 @ 1111111111111111111111111111111111111111\n'
	} >"$repo/.agent/sdd/ledger"
	chmod 600 "$repo/.agent/sdd/review.md" "$repo/.agent/sdd/summary.md" "$repo/.agent/sdd/ledger"
	REPO=$repo
	REVIEW="$repo/.agent/sdd/review.md"
	SUMMARY="$repo/.agent/sdd/summary.md"
	PAYLOAD=''
	RECONCILE_ARGS=()
	LEDGER="$repo/.agent/sdd/ledger"
	STATE="$repo/state"
	FAKES="$repo/fakes"
}

run_helper() {
	local mode=$1 source=$2
	shift 2
	local -a payload_args=()
	if [ -n "${PAYLOAD:-}" ]; then
		payload_args=("$PAYLOAD")
	fi
	STATUS=0
	OUTPUT=$(cd "$REPO" && PATH="$FAKES:$ORIGINAL_PATH" \
		FAKE_STATE="$STATE" FAKE_LEDGER="$LEDGER" REAL_CAT="$SYSTEM_CAT" \
		REAL_ICONV="$SYSTEM_ICONV" REAL_TAIL="$SYSTEM_TAIL" REAL_UNAME="$SYSTEM_UNAME" \
		"$@" "$SCRIPT" ${RECONCILE_ARGS[@]+"${RECONCILE_ARGS[@]}"} --claim-token "${CLAIM_TOKEN-q101-12345678}" acme/widgets 42 "$mode" "$source" "$LEDGER" "$SUMMARY" \
		${payload_args[@]+"${payload_args[@]}"} \
		2>"$REPO/error") || STATUS=$?
}

run_preflight() {
	local mode=$1 source=$2
	shift 2
	local -a payload_args=()
	if [ -n "${PAYLOAD:-}" ]; then
		payload_args=("$PAYLOAD")
	fi
	STATUS=0
	OUTPUT=$(PATH="$FAKES:$ORIGINAL_PATH" \
		FAKE_STATE="$STATE" FAKE_LEDGER="$LEDGER" REAL_CAT="$SYSTEM_CAT" \
		REAL_ICONV="$SYSTEM_ICONV" REAL_TAIL="$SYSTEM_TAIL" REAL_UNAME="$SYSTEM_UNAME" \
		"$@" "$SCRIPT" --preflight --claim-token "${CLAIM_TOKEN-q101-12345678}" acme/widgets 42 "$mode" "$source" "$LEDGER" "$SUMMARY" \
		${payload_args[@]+"${payload_args[@]}"} \
		2>"$REPO/error") || STATUS=$?
}

post_count() {
	if [ -f "$STATE/events" ]; then
		grep -c '^post$' "$STATE/events" || :
	else
		printf '0\n'
	fi
}

comment_invocation_count() {
	if [ -f "$STATE/events" ]; then
		grep -c '^comment-invocation$' "$STATE/events" || :
	else
		printf '0\n'
	fi
}

body_file() {
	local candidate
	for candidate in "$REPO/.agent/sdd"/.publish-forge-review.*; do
		[ -f "$candidate" ] && {
			printf '%s\n' "$candidate"
			return
		}
	done
	return 1
}

assert_retained() {
	local name=$1
	body_file >/dev/null || {
		fail "$name" 'body was not retained'
		return 1
	}
	if [ ! -f "$REVIEW" ] || [ ! -f "$SUMMARY" ]; then
		fail "$name" 'review or summary was not retained'
		return 1
	fi
}

assert_no_post() {
	local name=$1
	if [ "$(post_count)" != 0 ]; then
		fail "$name" 'posted a comment'
		return 1
	fi
}

case_required_safe_review() {
	local name='PFR-1 required review is verified before disposal' expected verified_line
	new_case
	expected="$REPO/expected"
	{
		printf '%s\n' '<!-- WORK:REVIEW -->'
		cat "$SUMMARY"
		printf '\n## Forge whole-branch review\n'
		sed 's/^/    /' "$REVIEW"
		printf '%s\n' '<!-- REVIEW:COMPLETE -->'
	} >"$expected"
	run_helper required "$REVIEW" env GH_MODE=success
	if [ "$STATUS" -ne 0 ]; then
		fail "$name" "exited $STATUS"
		return
	fi
	if [ "$OUTPUT" != 'https://github.com/acme/widgets/pull/42#issuecomment-73' ]; then
		fail "$name" 'stdout was not the verified comment URL'
		return
	fi
	if [ "$(post_count)" != 1 ] ||
		[ "$(cat "$STATE/api-path")" != '/repos/acme/widgets/issues/comments/73' ]; then
		fail "$name" 'did not post and read the exact comment identity once'
		return
	fi
	if ! cmp -s "$expected" "$STATE/comment-body"; then
		fail "$name" 'checked, posted, and read-back bodies differed'
		return
	fi
	verified_line='review-publication-verified: https://github.com/acme/widgets/pull/42'
	verified_line="$verified_line#issuecomment-73"
	if ! grep -qxF "$verified_line" "$LEDGER" ||
		grep -q '^trash-before-verified$' "$STATE/events"; then
		fail "$name" 'disposal was not authorized by the verified ledger line'
		return
	fi
	if [ -e "$REVIEW" ] || [ -e "$SUMMARY" ] || body_file >/dev/null; then
		fail "$name" 'an artifact remained after successful disposal'
		return
	fi
	if [ "$(grep -c '^trash ' "$STATE/events")" != 3 ] ||
		! grep -q '^review-publication-disposed:' "$LEDGER"; then
		fail "$name" 'did not close the disposal lifecycle'
		return
	fi
	ok "$name"
}

case_public_safety_stops_publication() {
	local name='PFR-2 unsafe content and scan faults retain evidence' private_root='/Users'
	new_case
	printf '%s\n' "$private_root/alice/private" >"$REVIEW"
	run_helper required "$REVIEW" env GH_MODE=success
	if [ "$STATUS" -eq 0 ] || ! assert_no_post "$name" || ! assert_retained "$name"; then
		return
	fi
	if ! grep -q 'unsafe content' "$REPO/error"; then
		fail "$name" 'unsafe content was not distinguished from a scanner fault'
		return
	fi
	new_case
	mkdir -p "$REPO/scan-fault"
	printf '%s\n' '#!/usr/bin/env bash' 'exit 2' >"$REPO/scan-fault/rg"
	chmod +x "$REPO/scan-fault/rg"
	run_helper required "$REVIEW" env GH_MODE=success PATH="$REPO/scan-fault:$FAKES:$ORIGINAL_PATH"
	if [ "$STATUS" -eq 0 ] || ! assert_no_post "$name" || ! assert_retained "$name"; then
		return
	fi
	if ! grep -q 'scan could not complete (exit 2)' "$REPO/error"; then
		fail "$name" 'scanner fault was reported as unsafe content'
		return
	fi
	ok "$name"
}

case_missing_scan_dependencies() {
	local name='PFR missing dependencies fail before composition' missing tool
	for missing in rg jq sleep; do
		new_case
		mkdir "$REPO/bin"
		for tool in bash gh jq rg mktemp awk git iconv od grep sed dirname tail uname cat chmod stat wc rm sleep; do
			[ "$tool" != "$missing" ] || continue
			ln -s "$(command -v "$tool")" "$REPO/bin/$tool"
		done
		cp "$LEDGER" "$REPO/ledger-before"
		run_preflight required "$REVIEW" /usr/bin/env PATH="$FAKES:$REPO/bin"
		if ! grep -q "required command is unavailable: $missing" "$REPO/error"; then
			fail "$name" 'missing tool was not named'
			return
		fi
		if [ "$STATUS" -ne 1 ] || [ -n "$OUTPUT" ] || [ -e "$STATE/gh-invoked" ] ||
			[ ! -f "$REVIEW" ] || [ ! -f "$SUMMARY" ] ||
			! cmp -s "$LEDGER" "$REPO/ledger-before" || body_file >/dev/null; then
			fail "$name" 'missing dependency did not stop before composition with sources retained'
			return
		fi
		assert_no_post "$name" || return
	done
	ok "$name"
}

case_compose_source_failure_stops_publication() {
	local name='PFR-8 compose-time source failure retains private evidence' body_mode
	new_case
	run_helper required "$REVIEW" env GH_MODE=success COMPOSE_SOURCE_FAIL=summary
	if [ "$STATUS" -eq 0 ] || ! assert_no_post "$name" || ! assert_retained "$name" ||
		grep -q 'review-publication-verified\|review-publication-disposed' "$LEDGER"; then
		fail "$name" 'summary copy failure reached publication or disposed evidence'
		return
	fi
	new_case
	PAYLOAD="$REPO/.agent/sdd/payload.md"
	printf 'deferral: docs/debt/0001-example.md\n' >"$PAYLOAD"
	chmod 600 "$PAYLOAD"
	run_helper required "$REVIEW" env GH_MODE=success COMPOSE_SOURCE_FAIL=payload
	if [ "$STATUS" -eq 0 ] || ! assert_no_post "$name" || ! assert_retained "$name" ||
		grep -q 'review-publication-verified\|review-publication-disposed' "$LEDGER"; then
		fail "$name" 'payload copy failure reached publication or disposed evidence'
		return
	fi
	if body_mode=$(stat -f %Lp "$(body_file)" 2>/dev/null); then :; else
		body_mode=$(stat -c %a "$(body_file)")
	fi
	if [ "$body_mode" != 600 ]; then
		fail "$name" "retained body mode was $body_mode, wanted 600"
		return
	fi
	ok "$name"
}

case_publication_modes() {
	local name='PFR-3 both modes and required-review validation'
	new_case not-required
	run_helper not-required 'review was not required after verified scope' env GH_MODE=success
	if [ "$STATUS" -ne 0 ] || [ -e "$SUMMARY" ] ||
		grep -qF 'safe whole-branch review' "$STATE/comment-body" ||
		! grep -qF 'review was not required after verified scope' "$STATE/comment-body"; then
		fail "$name" 'not-required mode did not publish the summary-only result'
		return
	fi
	new_case
	run_helper required "$REPO/no-such-review" env GH_MODE=success
	if [ "$STATUS" -eq 0 ] || ! assert_no_post "$name"; then
		return
	fi
	: >"$REVIEW"
	run_helper required "$REVIEW" env GH_MODE=success
	if [ "$STATUS" -eq 0 ] || ! assert_no_post "$name"; then
		return
	fi
	ok "$name"
}

case_comment_failures_never_retry() {
	local name='PFR-4 comment failure and ambiguity never retry'
	local mode
	new_case
	run_helper required "$REVIEW" env GH_MODE=comment-fail
	if [ "$STATUS" -eq 0 ] || [ "$(comment_invocation_count)" != 1 ] ||
		[ "$(post_count)" != 0 ] || [ -e "$STATE/comment-body" ] ||
		! assert_retained "$name"; then
		fail "$name" 'pre-write comment failure did not retain evidence without writing'
		return
	fi
	for mode in missing-url malformed-url after-write; do
		new_case
		run_helper required "$REVIEW" env GH_MODE="$mode"
		if [ "$STATUS" -eq 0 ] || [ "$(post_count)" != 1 ] || ! assert_retained "$name"; then
			return
		fi
	done
	ok "$name"
}

case_readback_rejects_unverified_comments() {
	local name='PFR-5 failed or mismatched readback retains all evidence'
	local mode
	for mode in read-fail read-mismatch; do
		new_case
		run_helper required "$REVIEW" env GH_MODE="$mode"
		if [ "$STATUS" -eq 0 ] || ! assert_retained "$name" ||
			grep -q 'review-publication-verified\|review-publication-disposed' "$LEDGER"; then
			fail "$name" 'claimed verified publication after a bad readback'
			return
		fi
		# Every readback that does not verify names the comment it could not vouch
		# for -- one that never answered and one that answered with the wrong body
		# alike. The comment is on the pull request either way, and withholding its
		# URL is what makes a re-run post a second one looking for the first.
		if ! grep -qF 'posted but unverified comment: https://github.com/acme/widgets/pull/42#issuecomment-73' \
			"$REPO/error"; then
			fail "$name" "did not name the posted comment after a $mode readback"
			return
		fi
	done
	ok "$name"
}

case_comment_bound_reports_indeterminacy() {
	local name='PFR-22 an exceeded comment bound reports indeterminacy' hang_pid
	new_case
	run_helper required "$REVIEW" env GH_MODE=comment-hang PUBLISH_FORGE_REVIEW_BOUND_MULTI=2 PUBLISH_FORGE_REVIEW_BOUND_SINGLE=1
	if [ "$STATUS" -ne 1 ]; then
		fail "$name" "exited $STATUS, wanted 1"
		return
	fi
	if ! grep -q 'exceeded its 2s bound' "$REPO/error" ||
		! grep -q 'may or may not have been created' "$REPO/error"; then
		fail "$name" 'did not report the exceeded write bound as indeterminate'
		return
	fi
	if [ "$(comment_invocation_count)" != 1 ] || [ "$(post_count)" != 0 ]; then
		fail "$name" 'retried the comment or recorded a completed write'
		return
	fi
	assert_retained "$name" || return
	if grep -q '^review-publication-verified:' "$LEDGER"; then
		fail "$name" 'claimed a verified publication after an exceeded bound'
		return
	fi
	hang_pid=$(cat "$STATE/hang-pid") || hang_pid=''
	if [ -z "$hang_pid" ]; then
		fail "$name" 'the fake recorded no bounded-child pid'
		return
	fi
	if kill -0 "$hang_pid" 2>/dev/null; then
		fail "$name" 'left the bounded child running'
		return
	fi
	ok "$name"
}

case_readback_bound_stops_verification() {
	local name='PFR-23 an exceeded readback bound is reported, never verified'
	new_case
	run_helper required "$REVIEW" env GH_MODE=read-hang PUBLISH_FORGE_REVIEW_BOUND_MULTI=2 PUBLISH_FORGE_REVIEW_BOUND_SINGLE=1
	if [ "$STATUS" -ne 1 ]; then
		fail "$name" "exited $STATUS, wanted 1"
		return
	fi
	if ! grep -q 'readback exceeded its 1s bound' "$REPO/error"; then
		fail "$name" 'did not report the exceeded readback bound'
		return
	fi
	if ! grep -qF 'posted but unverified comment: https://github.com/acme/widgets/pull/42#issuecomment-73' \
		"$REPO/error"; then
		fail "$name" 'did not name the posted comment it could not verify'
		return
	fi
	if [ "$(post_count)" != 1 ]; then
		fail "$name" 'did not leave the single posted comment recorded'
		return
	fi
	assert_retained "$name" || return
	if grep -q '^review-publication-verified:' "$LEDGER"; then
		fail "$name" 'claimed a verified publication after an exceeded bound'
		return
	fi
	ok "$name"
}

case_ledger_and_disposal_failures_retain_paths() {
	local name='PFR-6 invalid ledger and disposal failures retain exact evidence' disposed_line
	new_case
	rm "$LEDGER"
	mkdir "$LEDGER"
	chmod 700 "$LEDGER"
	run_helper required "$REVIEW" env GH_MODE=success
	if [ "$STATUS" -eq 0 ] || [ ! -f "$REVIEW" ] || [ ! -f "$SUMMARY" ] ||
		! assert_no_post "$name" || ! grep -q 'publication ledger is invalid' "$REPO/error"; then
		fail "$name" 'invalid ledger reached publication'
		return
	fi
	new_case
	run_helper required "$REVIEW" env GH_MODE=success TAIL_MODE=fail
	if [ "$STATUS" -eq 0 ] || ! assert_retained "$name" ||
		! grep -q '^review-publication-verified:' "$LEDGER" ||
		grep -q '^review-publication-disposed:' "$LEDGER" ||
		! grep -qF 'https://github.com/acme/widgets/pull/42#issuecomment-73' "$REPO/error"; then
		fail "$name" 'ledger readback failure did not retain verified publication evidence'
		return
	fi
	new_case
	run_helper required "$REVIEW" env GH_MODE=success FAIL_TRASH_ON=summary.md
	disposed_line=$(grep '^review-publication-disposed: ' "$LEDGER") || disposed_line=''
	if [ "$STATUS" -ne 0 ] ||
		[ "$OUTPUT" != 'https://github.com/acme/widgets/pull/42#issuecomment-73' ] ||
		[ -e "$REVIEW" ] || [ ! -f "$SUMMARY" ] || body_file >/dev/null ||
		! grep -q '^review-publication-verified:' "$LEDGER" ||
		! grep -qxF "review-publication-undisposed: $SUMMARY" "$LEDGER" ||
		! grep -qF "$SUMMARY" "$REPO/error"; then
		fail "$name" 'partial disposal did not report a completed publication'
		return
	fi
	case $disposed_line in
	*"$SUMMARY"*)
		fail "$name" 'disposed record named a path that was retained'
		return
		;;
	"review-publication-disposed: $REVIEW "*.publish-forge-review.*) ;;
	*)
		fail "$name" 'partial disposal did not record the paths it disposed'
		return
		;;
	esac
	ok "$name"
}

case_total_disposal_failure_completes_publication() {
	local name='PFR-20 total disposal failure completes the publication' body undisposed
	new_case
	run_helper required "$REVIEW" env GH_MODE=success FAIL_TRASH_ON=all
	body=$(body_file) || body=''
	undisposed=$(grep -c '^review-publication-undisposed: ' "$LEDGER") || undisposed=0
	if [ "$STATUS" -ne 0 ] ||
		[ "$OUTPUT" != 'https://github.com/acme/widgets/pull/42#issuecomment-73' ] ||
		[ ! -f "$REVIEW" ] || [ ! -f "$SUMMARY" ] || [ -z "$body" ] ||
		! grep -q '^review-publication-verified:' "$LEDGER" ||
		grep -q '^review-publication-disposed:' "$LEDGER" ||
		[ "$undisposed" != 1 ]; then
		fail "$name" 'total disposal failure did not complete the publication'
		return
	fi
	if ! grep -qxF "review-publication-undisposed: $REVIEW $SUMMARY $body" "$LEDGER"; then
		fail "$name" 'undisposed record did not own every path in order'
		return
	fi
	if ! grep -qF "$REVIEW" "$REPO/error" || ! grep -qF "$SUMMARY" "$REPO/error" ||
		! grep -qF "$body" "$REPO/error" ||
		grep -q 'successful publication left its body behind' "$REPO/error"; then
		fail "$name" 'warning did not name every retained path without a false leak report'
		return
	fi
	ok "$name"
}

case_partition_follows_the_filesystem() {
	local name='PFR-21 partition follows the filesystem not the disposer status' body disposed_line
	new_case
	run_helper required "$REVIEW" env GH_MODE=success REMOVE_THEN_FAIL_ON=summary.md
	disposed_line=$(grep '^review-publication-disposed: ' "$LEDGER") || disposed_line=''
	if [ "$STATUS" -ne 0 ] || [ -e "$SUMMARY" ] || [ -e "$REVIEW" ] || body_file >/dev/null ||
		grep -q '^review-publication-undisposed:' "$LEDGER"; then
		fail "$name" 'a removed path that failed its disposer was not recorded as disposed'
		return
	fi
	case $disposed_line in
	*"$SUMMARY"*) ;;
	*)
		fail "$name" 'disposed record omitted a path the disposer removed'
		return
		;;
	esac
	new_case
	run_helper required "$REVIEW" env GH_MODE=success TRASH_NOOP_ON=body
	body=$(body_file) || body=''
	if [ "$STATUS" -ne 0 ] || [ -z "$body" ] || [ -e "$REVIEW" ] || [ -e "$SUMMARY" ] ||
		! grep -qxF "review-publication-disposed: $REVIEW $SUMMARY" "$LEDGER" ||
		! grep -qxF "review-publication-undisposed: $body" "$LEDGER" ||
		grep -q 'successful publication left its body behind' "$REPO/error"; then
		fail "$name" 'a surviving path whose disposer reported success was not retained'
		return
	fi
	ok "$name"
}

case_markers_stay_payload_and_summary_markers_fail() {
	local name='PFR-7 markers are payload while summary markers are rejected'
	local marker
	new_case
	printf '%s\n' '<!-- WORK:REVIEW -->' '<!-- REVIEW:COMPLETE -->' 'verdict: approve' >"$REVIEW"
	run_helper required "$REVIEW" env GH_MODE=success
	if [ "$STATUS" -ne 0 ] || [ "$(grep -c '^<!-- WORK:REVIEW -->$' "$STATE/comment-body")" != 1 ] ||
		[ "$(grep -c '^<!-- REVIEW:COMPLETE -->$' "$STATE/comment-body")" != 1 ] ||
		! grep -qxF '    <!-- WORK:REVIEW -->' "$STATE/comment-body" ||
		! grep -qxF '    <!-- REVIEW:COMPLETE -->' "$STATE/comment-body" ||
		! grep -qxF '    verdict: approve' "$STATE/comment-body"; then
		fail "$name" 'marker-like review content escaped its indented payload'
		return
	fi
	for marker in '<!-- WORK:REVIEW -->' '<!-- REVIEW:COMPLETE -->'; do
		new_case
		printf '%s\n' "$marker" >"$SUMMARY"
		run_helper required "$REVIEW" env GH_MODE=success
		if [ "$STATUS" -eq 0 ] || ! assert_no_post "$name" || [ -e "$(body_file 2>/dev/null || :)" ]; then
			fail "$name" 'summary marker reached GitHub or created a body'
			return
		fi
	done
	for marker in '<!-- WORK:REVIEW -->' '<!-- REVIEW:COMPLETE -->'; do
		new_case
		printf '%s\r\n' "$marker" >"$SUMMARY"
		run_helper required "$REVIEW" env GH_MODE=success
		if [ "$STATUS" -eq 0 ] || ! assert_no_post "$name" || [ -e "$(body_file 2>/dev/null || :)" ] ||
			[ ! -f "$REVIEW" ] || [ ! -f "$SUMMARY" ]; then
			fail "$name" 'CRLF summary marker reached GitHub or disposed evidence'
			return
		fi
	done
	ok "$name"
}

case_review_without_final_newline_keeps_outer_sentinel_parseable() {
	local name='PFR-9 review without final newline keeps sentinel outer'
	new_case
	printf '%s' 'safe review without final newline' >"$REVIEW"
	run_helper required "$REVIEW" env GH_MODE=success
	if [ "$STATUS" -ne 0 ] ||
		[ "$(grep -c '^<!-- WORK:REVIEW -->$' "$STATE/comment-body")" != 1 ] ||
		[ "$(grep -c '^<!-- REVIEW:COMPLETE -->$' "$STATE/comment-body")" != 1 ] ||
		! grep -qxF '    safe review without final newline' "$STATE/comment-body"; then
		fail "$name" 'review payload joined the outer completion sentinel'
		return
	fi
	ok "$name"
}

case_platform_disposers_are_deterministic() {
	local name='PFR-10 deterministic Darwin and Linux disposers'
	new_case
	run_helper required "$REVIEW" env GH_MODE=success FAKE_UNAME=Darwin
	if [ "$STATUS" -ne 0 ] || [ "$(grep -c '^disposer trash$' "$STATE/events")" != 3 ] ||
		grep -q '^disposer gio$' "$STATE/events" ||
		! grep -qxF "trash-argv: $REVIEW" "$STATE/events" ||
		! grep -qxF "trash-argv: $SUMMARY" "$STATE/events" ||
		[ "$(grep -c '^trash-argv: ' "$STATE/events")" != 3 ]; then
		fail "$name" 'Darwin did not use the fake trash disposer'
		return
	fi
	new_case
	run_helper required "$REVIEW" env GH_MODE=success FAKE_UNAME=Linux
	if [ "$STATUS" -ne 0 ] || [ "$(grep -c '^disposer gio$' "$STATE/events")" != 3 ] ||
		grep -q '^disposer trash$' "$STATE/events"; then
		fail "$name" 'Linux did not use the fake gio disposer'
		return
	fi
	ok "$name"
}

case_preflight_precedes_content_validation() {
	local name='PFR-11 preflight precedes content validation'
	new_case
	run_helper required "$REVIEW" env GH_MODE=success FAKE_UNAME=Darwin
	if [ "$STATUS" -ne 0 ] || [ "$(sed -n '1p' "$STATE/events")" != preflight-uname ]; then
		fail "$name" 'content validation ran before preflight'
		return
	fi
	ok "$name"
}

case_host_is_pinned_before_publication() {
	local name='PFR-12 GitHub destination is pinned before publication'
	new_case
	run_helper required "$REVIEW" env GH_MODE=success FAKE_UNAME=Darwin GH_HOST=evil.example
	if [ "$STATUS" -ne 0 ] || [ "$(cat "$STATE/comment-repo")" != github.com/acme/widgets ] ||
		[ "$(cat "$STATE/api-host")" != github.com ]; then
		fail "$name" 'publication used an implicit or hostile GitHub host'
		return
	fi
	ok "$name"
}

case_private_artifacts_and_size_limit() {
	local name='PFR-13 private artifacts and local size limit' large_reason
	new_case
	chmod 644 "$REVIEW"
	run_helper required "$REVIEW" env GH_MODE=success FAKE_UNAME=Darwin
	if [ "$STATUS" -eq 0 ] || ! assert_no_post "$name" ||
		! grep -q 'required review is not private' "$REPO/error"; then
		fail "$name" 'non-private review reached publication'
		return
	fi
	new_case
	chmod 644 "$SUMMARY"
	run_helper required "$REVIEW" env GH_MODE=success FAKE_UNAME=Darwin
	if [ "$STATUS" -eq 0 ] || ! assert_no_post "$name" ||
		! grep -q 'summary is not private' "$REPO/error"; then
		fail "$name" 'non-private summary reached publication'
		return
	fi
	new_case
	chmod 644 "$LEDGER"
	run_helper required "$REVIEW" env GH_MODE=success FAKE_UNAME=Darwin
	if [ "$STATUS" -eq 0 ] || ! assert_no_post "$name" ||
		! grep -q 'publication ledger is not private' "$REPO/error"; then
		fail "$name" 'non-private ledger reached publication'
		return
	fi
	new_case
	summary_bytes=$(wc -c <"$SUMMARY")
	awk -v start="$summary_bytes" 'BEGIN { for (i = start; i < 4096; i += 1) printf "\n" }' >>"$SUMMARY"
	chmod 600 "$SUMMARY"
	run_helper required "$REVIEW" env GH_MODE=success FAKE_UNAME=Darwin
	if [ "$STATUS" -ne 0 ]; then
		fail "$name" 'maximum-size summary was rejected'
		return
	fi
	new_case
	awk 'BEGIN { for (i = 0; i < 4097; i += 1) printf "a" }' >"$SUMMARY"
	chmod 600 "$SUMMARY"
	run_helper required "$REVIEW" env GH_MODE=success FAKE_UNAME=Darwin
	if [ "$STATUS" -eq 0 ] || ! assert_no_post "$name" ||
		! grep -q 'summary exceeds local size limit' "$REPO/error"; then
		fail "$name" 'oversize summary reached publication'
		return
	fi
	new_case
	large_reason=$(awk 'BEGIN { for (i = 0; i < 32768; i += 1) printf "a" }')
	run_helper not-required "$large_reason" env GH_MODE=success FAKE_UNAME=Darwin
	if [ "$STATUS" -eq 0 ] || ! assert_no_post "$name" ||
		! grep -q 'not-required reason exceeds local size limit' "$REPO/error"; then
		fail "$name" 'oversize not-required reason reached GitHub'
		return
	fi
	ok "$name"
}

case_preflight_accepts_publishable_large_review() {
	local name='PFR-14 preflight and publication share the body-size boundary' before
	new_case
	awk 'BEGIN { for (i = 0; i < 5548; i += 1) printf "a" }' >"$REVIEW"
	chmod 600 "$REVIEW"
	before="$REPO/ledger-before"
	cp "$LEDGER" "$before"
	run_preflight required "$REVIEW" env GH_MODE=success
	if [ "$STATUS" -ne 0 ] || [ "$OUTPUT" != preflight-ok ] ||
		[ "$(comment_invocation_count)" != 0 ] || ! cmp -s "$before" "$LEDGER" ||
		[ ! -f "$REVIEW" ] || [ ! -f "$SUMMARY" ] || body_file >/dev/null; then
		fail "$name" 'preflight posted, mutated its inputs, retained its body, or rejected the review'
		return
	fi
	new_case
	awk 'BEGIN { for (i = 0; i < 5548; i += 1) printf "a" }' >"$REVIEW"
	chmod 600 "$REVIEW"
	run_helper required "$REVIEW" env GH_MODE=success
	if [ "$STATUS" -ne 0 ] || [ "$(post_count)" != 1 ] ||
		! grep -q '^review-publication-verified:' "$LEDGER" ||
		! grep -q '^review-publication-disposed:' "$LEDGER"; then
		fail "$name" 'normal publication did not accept and close the same large review'
		return
	fi
	new_case
	awk 'BEGIN { for (i = 0; i < 32768; i += 1) printf "a" }' >"$REVIEW"
	chmod 600 "$REVIEW"
	run_preflight required "$REVIEW" env GH_MODE=success
	if [ "$STATUS" -eq 0 ] || [ "$(comment_invocation_count)" != 0 ] ||
		[ ! -f "$REVIEW" ] || [ ! -f "$SUMMARY" ] ||
		! grep -q 'publication body exceeds local size limit' "$REPO/error"; then
		fail "$name" 'oversized composed body did not fail preflight with retained inputs'
		return
	fi
	ok "$name"
}

case_payload_slot_composes_and_disposes() {
	local name='PFR-15 payload slot composes into both modes and disposes' expected
	new_case
	PAYLOAD="$REPO/.agent/sdd/payload.md"
	printf 'deferral: docs/debt/0001-example.md\n' >"$PAYLOAD"
	chmod 600 "$PAYLOAD"
	expected="$REPO/expected"
	{
		printf '%s\n' '<!-- WORK:REVIEW -->'
		cat "$SUMMARY"
		printf '\n## Forge whole-branch review\n'
		sed 's/^/    /' "$REVIEW"
		printf '\n## Review exit payloads\n'
		cat "$PAYLOAD"
		printf '%s\n' '<!-- REVIEW:COMPLETE -->'
	} >"$expected"
	run_helper required "$REVIEW" env GH_MODE=success
	if [ "$STATUS" -ne 0 ]; then
		fail "$name" "exited $STATUS"
		return
	fi
	if ! cmp -s "$expected" "$STATE/comment-body"; then
		fail "$name" 'payload section was not composed verbatim before the sentinel'
		return
	fi
	case $(grep '^review-publication-disposed: ' "$LEDGER") in
	"review-publication-disposed: $REVIEW $SUMMARY "*.publish-forge-review.*" $PAYLOAD") ;;
	*)
		fail "$name" 'disposal did not own all four inputs'
		return
		;;
	esac
	[ "$(grep -c '^trash ' "$STATE/events")" = 4 ] || {
		fail "$name" 'disposal did not trash four inputs'
		return
	}
	new_case not-required
	PAYLOAD="$REPO/.agent/sdd/payload.md"
	printf 'note: claim list confirmed\n' >"$PAYLOAD"
	chmod 600 "$PAYLOAD"
	run_helper not-required 'review was not required after verified scope' env GH_MODE=success
	if [ "$STATUS" -ne 0 ]; then
		fail "$name" 'not-required mode exited nonzero'
		return
	fi
	grep -qxF '## Review exit payloads' "$STATE/comment-body" || {
		fail "$name" 'not-required mode did not compose the payload section'
		return
	}
	grep -qxF 'note: claim list confirmed' "$STATE/comment-body" || {
		fail "$name" 'not-required mode did not compose the payload note'
		return
	}
	[ "$(grep -c '^trash ' "$STATE/events")" = 3 ] || {
		fail "$name" 'not-required mode did not dispose three inputs'
		return
	}
	ok "$name"
}

case_empty_payload_argument_is_absent() {
	local name='PFR-16 empty payload argument composes no section' expected status
	new_case
	expected="$REPO/expected"
	{
		printf '%s\n' '<!-- WORK:REVIEW -->'
		cat "$SUMMARY"
		printf '\n## Forge whole-branch review\n'
		sed 's/^/    /' "$REVIEW"
		printf '%s\n' '<!-- REVIEW:COMPLETE -->'
	} >"$expected"
	status=0
	OUTPUT=$(PATH="$FAKES:$ORIGINAL_PATH" \
		FAKE_STATE="$STATE" FAKE_LEDGER="$LEDGER" REAL_CAT="$SYSTEM_CAT" \
		REAL_ICONV="$SYSTEM_ICONV" REAL_TAIL="$SYSTEM_TAIL" REAL_UNAME="$SYSTEM_UNAME" \
		"$SCRIPT" --claim-token "${CLAIM_TOKEN-q101-12345678}" acme/widgets 42 required "$REVIEW" "$LEDGER" "$SUMMARY" '' \
		2>"$REPO/error") || status=$?
	if [ "$status" -ne 0 ]; then
		fail "$name" 'empty payload argument failed the helper'
		return
	fi
	if cmp -s "$expected" "$STATE/comment-body"; then :; else
		fail "$name" 'empty payload argument changed the composition'
		return
	fi
	grep -qF 'Review exit payloads' "$STATE/comment-body" && {
		fail "$name" 'empty payload argument composed a payload section'
		return
	}
	ok "$name"
}

case_payload_validation_stops_publication() {
	local name='PFR-17 invalid payloads never reach publication' marker
	new_case
	PAYLOAD="$REPO/.agent/sdd/payload.md"
	printf 'deferred finding\n' >"$PAYLOAD"
	chmod 644 "$PAYLOAD"
	run_helper required "$REVIEW" env GH_MODE=success
	if [ "$STATUS" -eq 0 ] || ! assert_no_post "$name" ||
		[ ! -f "$REVIEW" ] || [ ! -f "$SUMMARY" ]; then
		fail "$name" 'non-private payload reached publication'
		return
	fi
	grep -q 'payload is not private' "$REPO/error" || {
		fail "$name" 'did not report the non-private payload'
		return
	}
	[ -f "$PAYLOAD" ] || {
		fail "$name" 'validation failure disposed the payload'
		return
	}
	if body_file >/dev/null 2>&1; then
		fail "$name" 'a publication body existed before composition'
		return
	fi
	new_case
	PAYLOAD="$REPO/.agent/sdd/payload.md"
	awk 'BEGIN { for (i = 0; i < 4097; i += 1) printf "a" }' >"$PAYLOAD"
	chmod 600 "$PAYLOAD"
	run_helper required "$REVIEW" env GH_MODE=success
	if [ "$STATUS" -eq 0 ] || ! assert_no_post "$name"; then
		fail "$name" 'oversize payload reached publication'
		return
	fi
	grep -q 'payload exceeds local size limit' "$REPO/error" || {
		fail "$name" 'did not report the oversize payload'
		return
	}
	new_case
	PAYLOAD="$REPO/.agent/sdd/payload.md"
	: >"$PAYLOAD"
	chmod 600 "$PAYLOAD"
	run_helper required "$REVIEW" env GH_MODE=success
	if [ "$STATUS" -eq 0 ] || ! assert_no_post "$name"; then
		fail "$name" 'empty payload file reached publication'
		return
	fi
	grep -q 'payload is invalid' "$REPO/error" || {
		fail "$name" 'did not report the empty payload file'
		return
	}
	for marker in '<!-- WORK:REVIEW -->' '<!-- REVIEW:COMPLETE -->'; do
		new_case
		PAYLOAD="$REPO/.agent/sdd/payload.md"
		printf '%s\n' 'deferral: docs/debt/0001-example.md' "$marker" >"$PAYLOAD"
		chmod 600 "$PAYLOAD"
		run_helper required "$REVIEW" env GH_MODE=success
		if [ "$STATUS" -eq 0 ] || ! assert_no_post "$name"; then
			fail "$name" 'payload marker reached publication'
			return
		fi
		grep -q 'payload contains an outer annotation marker' "$REPO/error" || {
			fail "$name" 'did not report the payload marker'
			return
		}
	done
	new_case
	PAYLOAD="$REPO/.agent/sdd/payload.md"
	printf 'deferral: docs/debt/0001-example.md\r\n' >"$PAYLOAD"
	chmod 600 "$PAYLOAD"
	run_helper required "$REVIEW" env GH_MODE=success
	if [ "$STATUS" -eq 0 ] || ! assert_no_post "$name"; then
		fail "$name" 'CRLF payload reached publication'
		return
	fi
	grep -q 'payload contains carriage return' "$REPO/error" || {
		fail "$name" 'did not report the CRLF payload'
		return
	}
	new_case
	PAYLOAD="$REPO/.agent/sdd/payload.md"
	printf 'deferral: a\000b\n' >"$PAYLOAD"
	chmod 600 "$PAYLOAD"
	run_helper required "$REVIEW" env GH_MODE=success
	if [ "$STATUS" -eq 0 ] || ! assert_no_post "$name"; then
		fail "$name" 'NUL-bearing payload reached publication'
		return
	fi
	grep -q 'payload contains NUL' "$REPO/error" || {
		fail "$name" 'did not report the NUL-bearing payload'
		return
	}
	ok "$name"
}

case_payload_without_final_newline_keeps_sentinel_outer() {
	local name='PFR-18 payload without final newline keeps sentinel outer'
	new_case
	PAYLOAD="$REPO/.agent/sdd/payload.md"
	printf '%s' 'deferral without trailing newline' >"$PAYLOAD"
	chmod 600 "$PAYLOAD"
	run_helper required "$REVIEW" env GH_MODE=success
	if [ "$STATUS" -ne 0 ] ||
		[ "$(grep -c '^<!-- WORK:REVIEW -->$' "$STATE/comment-body")" != 1 ] ||
		[ "$(grep -c '^<!-- REVIEW:COMPLETE -->$' "$STATE/comment-body")" != 1 ]; then
		fail "$name" 'payload joined the outer completion sentinel'
		return
	fi
	grep -qxF 'deferral without trailing newline' "$STATE/comment-body" || {
		fail "$name" 'payload content did not reach the comment body'
		return
	}
	ok "$name"
}

case_argument_arity_is_bounded() {
	local name='PFR-19 argument count stays bounded at six or seven' status
	new_case
	status=0
	OUTPUT=$(PATH="$FAKES:$ORIGINAL_PATH" \
		FAKE_STATE="$STATE" FAKE_LEDGER="$LEDGER" REAL_CAT="$SYSTEM_CAT" \
		REAL_ICONV="$SYSTEM_ICONV" REAL_TAIL="$SYSTEM_TAIL" REAL_UNAME="$SYSTEM_UNAME" \
		"$SCRIPT" --claim-token "${CLAIM_TOKEN-q101-12345678}" acme/widgets 42 required "$REVIEW" "$LEDGER" \
		2>"$REPO/error") || status=$?
	if [ "$status" -eq 0 ] || [ -n "$OUTPUT" ]; then
		fail "$name" 'five arguments did not fail at usage'
		return
	fi
	grep -q 'usage: publish-forge-review' "$REPO/error" || {
		fail "$name" 'five arguments failed without a usage message'
		return
	}
	status=0
	OUTPUT=$(PATH="$FAKES:$ORIGINAL_PATH" \
		FAKE_STATE="$STATE" FAKE_LEDGER="$LEDGER" REAL_CAT="$SYSTEM_CAT" \
		REAL_ICONV="$SYSTEM_ICONV" REAL_TAIL="$SYSTEM_TAIL" REAL_UNAME="$SYSTEM_UNAME" \
		"$SCRIPT" --claim-token "${CLAIM_TOKEN-q101-12345678}" acme/widgets 42 required "$REVIEW" "$LEDGER" "$SUMMARY" extra more \
		2>"$REPO/error") || status=$?
	if [ "$status" -eq 0 ] || [ -n "$OUTPUT" ]; then
		fail "$name" 'eight arguments did not fail at usage'
		return
	fi
	grep -q 'usage: publish-forge-review' "$REPO/error" || {
		fail "$name" 'eight arguments failed without a usage message'
		return
	}
	ok "$name"
}

case_foreign_claim_stops_publication() {
	local name='foreign claim refuses publication before side effects'
	new_case
	run_helper required "$REVIEW" env CLAIM_MODE=foreign
	if [ "$STATUS" -ne 6 ] || [ "$(post_count)" -ne 0 ]; then
		fail "$name" "expected exit6/no comment, got $STATUS/$(post_count)"
		return 0
	fi
	[ -f "$REVIEW" ] && [ -f "$SUMMARY" ] || {
		fail "$name" 'lost-claim refusal disposed source inputs'
		return 0
	}
	ok "$name"
}

case_claim_states_and_destinations() {
	local name='claim exits and destination binding prevent all publication side effects' claim expected before setting closing_none
	for claim in absent foreign malformed transport; do
		new_case
		before=$(cat "$LEDGER")
		run_helper required "$REVIEW" env CLAIM_MODE="$claim" GH_HOST=enterprise.example
		case $claim in absent) expected=2 ;; transport) expected=4 ;; *) expected=6 ;; esac
		if [ "$STATUS" -ne "$expected" ] || [ "$(post_count)" -ne 0 ] ||
			[ ! -f "$REVIEW" ] || [ ! -f "$SUMMARY" ] || [ "$(cat "$LEDGER")" != "$before" ] ||
			[ "$(cat "$STATE/claim-host")" != github.com ]; then
			fail "$name" "$claim: gate/status/host/retention contract failed ($STATUS)"
			return 0
		fi
		grep -q 'local checkout:' "$REPO/error" || {
			fail "$name" 'missing checkout diagnostic'
			return 0
		}
	done
	for setting in CLOSING_ISSUE=999 CLOSING_REPO_NAME=other 'PR_BODY=Refs #102'; do
		new_case
		closing_none=0
		case $setting in PR_BODY=*) closing_none=1 ;; esac
		run_helper required "$REVIEW" env CLOSING_NONE="$closing_none" "$setting"
		if [ "$STATUS" -eq 0 ] || [ "$(post_count)" -ne 0 ] || [ -e "$STATE/claim-host" ]; then
			fail "$name" 'wrong issue/repository reached claim gate or comment'
			return 0
		fi
	done
	new_case
	run_helper required "$REVIEW" env CLOSING_NONE=1 'PR_BODY=Refs #101'
	if [ "$STATUS" -ne 0 ] || [ "$(post_count)" -ne 1 ]; then
		fail "$name" 'Refs-bound PR was refused'
		return 0
	fi
	ok "$name"
}

case_invalid_claim_tokens() {
	local name='invalid claim tokens fail before network access' token
	for token in '' q0-12345678 q101-1234567g malformed; do
		new_case
		CLAIM_TOKEN=$token run_helper required "$REVIEW" env
		if [ "$STATUS" -eq 0 ] || [ -e "$STATE/gh-invoked" ]; then
			fail "$name" 'invalid token reached GitHub'
			return 0
		fi
	done
	ok "$name"
}

case_reconcile_verified_publication() {
	local name='PFR-24 reconcile absent and present records without another comment'
	local fault mode source body line count
	for fault in absent present; do
		for mode in required not-required; do
			new_case "$mode" 'cast required no whole-branch review'
			source=$REVIEW
			[ "$mode" = required ] || source='cast required no whole-branch review'
			PAYLOAD="$REPO/.agent/sdd/payload.md"
			printf 'outstanding notes: none\n' >"$PAYLOAD"
			chmod 600 "$PAYLOAD"
			if [ "$fault" = absent ]; then
				cat >"$REPO/append-fault" <<'EOF'
printf() {
	case "$*" in *review-publication-verified:*) return 1 ;; esac
	builtin printf "$@"
}
EOF
				run_helper "$mode" "$source" env BASH_ENV="$REPO/append-fault"
			else
				run_helper "$mode" "$source" env TAIL_MODE=fail
			fi
			body=$(body_file) || body=''
			line='review-publication-verified: https://github.com/acme/widgets/pull/42#issuecomment-73'
			count=$(grep -cxF "$line" "$LEDGER") || count=0
			if [ "$STATUS" -eq 0 ] || [ "$(post_count)" != 1 ] || [ -z "$body" ] ||
				{ [ "$fault" = absent ] && [ "$count" != 0 ]; } ||
				{ [ "$fault" = present ] && [ "$count" != 1 ]; }; then
				fail "$name" 'did not reproduce the intended post-verification ledger failure'
				return
			fi
			RECONCILE_ARGS=(--reconcile https://github.com/acme/widgets/pull/42#issuecomment-73 "$body")
			run_helper "$mode" "$source" env
			count=$(grep -cxF "$line" "$LEDGER") || count=0
			if [ "$STATUS" -ne 0 ] || [ "$(comment_invocation_count)" != 1 ] ||
				[ "$OUTPUT" != 'https://github.com/acme/widgets/pull/42#issuecomment-73' ] ||
				[ "$count" != 1 ] || [ -e "$SUMMARY" ] || [ -e "$body" ] || [ -e "$PAYLOAD" ]; then
				fail "$name" 'reconciliation failed, reposted, duplicated verification or retained owned inputs'
				return
			fi
			line="review-publication-disposed: $SUMMARY $body $PAYLOAD"
			[ "$mode" != required ] || line="review-publication-disposed: $REVIEW $SUMMARY $body $PAYLOAD"
			if ! grep -qxF "$line" "$LEDGER"; then
				fail "$name" 'closing record lost original body identity or owned order'
				return
			fi
		done
	done
	ok "$name"
}

case_reconcile_rejects_mismatched_evidence() {
	local name='PFR-25 reconcile rejects wrong remote or private evidence' fault body before
	for fault in body url issue read source permissions outside duplicate; do
		new_case
		run_helper required "$REVIEW" env TAIL_MODE=fail
		body=$(body_file)
		RECONCILE_ARGS=(--reconcile https://github.com/acme/widgets/pull/42#issuecomment-73 "$body")
		case $fault in
		source) printf 'substituted review\n' >"$REVIEW" ;;
		permissions) chmod 644 "$body" ;;
		outside)
			cp "$body" "$REPO/other-body"
			chmod 600 "$REPO/other-body"
			RECONCILE_ARGS[2]="$REPO/other-body"
			;;
		duplicate) printf '%s\n' 'review-publication-verified: https://github.com/acme/widgets/pull/42#issuecomment-73' >>"$LEDGER" ;;
		esac
		before=$(cat "$LEDGER")
		case $fault in
		body) run_helper required "$REVIEW" env GH_MODE=read-mismatch ;;
		url) run_helper required "$REVIEW" env COMMENT_URL=https://github.com/acme/widgets/pull/42#issuecomment-74 ;;
		issue) run_helper required "$REVIEW" env COMMENT_ISSUE=https://api.github.com/repos/acme/widgets/issues/43 ;;
		read) run_helper required "$REVIEW" env GH_MODE=read-fail ;;
		*) run_helper required "$REVIEW" env ;;
		esac
		if [ "$STATUS" -eq 0 ] || [ "$(comment_invocation_count)" != 1 ] ||
			[ "$(cat "$LEDGER")" != "$before" ] || [ ! -f "$body" ] ||
			[ ! -f "$REVIEW" ] || [ ! -f "$SUMMARY" ]; then
			fail "$name" "accepted or mutated evidence for $fault"
			return
		fi
	done
	ok "$name"
}

printf 'publish-forge-review\n\n'

case_portable_body_bytes() {
	local name='review body accepts ordinary text and refuses embedded NUL'
	new_case
	{
		printf '<!-- WORK:REVIEW -->\n'
		cat "$SUMMARY"
		printf '\n## Forge whole-branch review\n    safe whole-branch review\n<!-- REVIEW:COMPLETE -->\n'
	} >"$REPO/valid-body"
	if ! jq -e -Rs -L "$SCRIPT_DIR/../../../skills/quest-log/assets" \
		'include "review-evidence"; quest_body' "$REPO/valid-body" >"$REPO/parsed"; then
		fail "$name" 'valid body refused'
		return
	fi
	{
		printf '<!-- WORK:REVIEW -->\n'
		cat "$SUMMARY"
		printf '\n## Forge whole-branch review\n    safe\000 whole-branch review\n<!-- REVIEW:COMPLETE -->\n'
	} >"$REPO/nul-body"
	if jq -e -Rs -L "$SCRIPT_DIR/../../../skills/quest-log/assets" \
		'include "review-evidence"; quest_body' "$REPO/nul-body" >"$REPO/parsed"; then
		fail "$name" 'embedded NUL accepted'
		return
	fi
	ok "$name"
}
case_portable_body_bytes
[ "$failed" -eq 0 ] || exit 1

case_malformed_ledger_rows() {
	local name='reserved phase rows and complete ledger tails fail closed' field form action
	for field in forge-scope-token branch-review-complete delivery-complete; do
		for form in empty truncated malformed; do
			for action in preflight publish; do
				new_case
				case $form in
				empty) printf '%s:\n' "$field" >>"$LEDGER" ;;
				truncated) printf '%s: incomplete' "$field" >>"$LEDGER" ;;
				malformed) printf '%s:bad\n' "$field" >>"$LEDGER" ;;
				esac
				if [ "$action" = preflight ]; then
					run_preflight required "$REVIEW" env
				else run_helper required "$REVIEW" env; fi
				if [ "$STATUS" -eq 0 ] || ! assert_no_post "$name"; then
					fail "$name" "$field $form $action accepted"
					return
				fi
			done
		done
	done
	for action in preflight publish; do
		new_case
		printf 'delivery-complete: acme/widgets#42 @ 1111111111111111111111111111111111111111\000\n' >>"$LEDGER"
		if [ "$action" = preflight ]; then
			run_preflight required "$REVIEW" env
		else run_helper required "$REVIEW" env; fi
		if [ "$STATUS" -eq 0 ] || ! assert_no_post "$name"; then
			fail "$name" "NUL $action accepted"
			return
		fi
	done
	new_case
	printf 'Final review: required-failed (reason later interrupted forge)\n' >>"$LEDGER"
	run_preflight required "$REVIEW" env
	if [ "$STATUS" -eq 0 ]; then
		fail "$name" 'later forge result left old scope usable'
		return
	fi
	ok "$name"
}
case_malformed_ledger_rows
[ "$failed" -eq 0 ] || exit 1

case_terminal_and_body_evidence() {
	local name='terminal forge outcome and composed body are checked' kind
	for kind in failed malformed; do
		new_case
		if [ "$kind" = failed ]; then
			awk '/^forge-scope-token:/ {print "Final review 0000000000000000000000000000000000000000..1111111111111111111111111111111111111111: required-failed (reason stopped)"} {print}' <"$LEDGER" >"$REPO/changed"
		else
			sed 's/: retained for PR publication/: injected: retained for PR publication/' "$LEDGER" >"$REPO/changed"
		fi
		cat "$REPO/changed" >"$LEDGER"
		run_preflight required "$REVIEW" env
		if [ "$STATUS" -eq 0 ]; then fail "$name" "$kind terminal evidence accepted"; fi
	done
	new_case
	printf '   \n\n' >"$REVIEW"
	run_preflight required "$REVIEW" env
	if [ "$STATUS" -eq 0 ]; then fail "$name" 'whitespace-only forge payload accepted'; fi
}
case_terminal_and_body_evidence
[ "$failed" -eq 0 ] || exit 1

# Run one forge-result line through both entry points, both sides of the scope boundary.
check_forge_line() {
	local name=$1 expected=$2 mode=$3 text=$4 action position source
	for action in preflight publish; do
		for position in before after; do
			new_case "$mode"
			source=$REVIEW
			[ "$mode" = required ] || source='review was not required after verified scope'
			if [ "$position" = before ]; then
				TEXT=$text awk '/^forge-scope-token:/ {print ENVIRON["TEXT"]} {print}' \
					"$LEDGER" >"$REPO/changed"
				cat "$REPO/changed" >"$LEDGER"
			else
				printf '%s\n' "$text" >>"$LEDGER"
			fi
			if [ "$action" = preflight ]; then
				run_preflight "$mode" "$source" env
			else run_helper "$mode" "$source" env GH_MODE=success; fi
			if [ "$expected" = intact ]; then
				if [ "$STATUS" -ne 0 ]; then
					fail "$name" "$mode $action refused ($position scope): $text"
					return 1
				fi
			elif [ "$STATUS" -eq 0 ] || ! assert_no_post "$name" ||
				! grep -qF 'verified forge result missing from current scope segment' "$REPO/error"; then
				fail "$name" "$mode $action did not refuse ($position scope): $text"
				return 1
			fi
		done
	done
}

case_reviewer_notes() {
	local name='reviewer notes leave forge evidence intact' mode text
	for mode in required not-required; do
		for text in \
			'Final reviewer: deep tier selected (opus)' \
			'Final reviewer model selection: strongest available, default effort' \
			'Final reviewer (review lead) selected, ledger checked' \
			'Final reviewer'; do
			check_forge_line "$name" intact "$mode" "$text" || return 0
		done
	done
	ok "$name"
}
case_reviewer_notes

case_result_shaped_lines() {
	local name='result-shaped and malformed forge lines clear older evidence' mode text
	local range=0000000000000000000000000000000000000000..1111111111111111111111111111111111111111
	for mode in required not-required; do
		for text in \
			'Final review; not-required' \
			'Final review: required-failed (reason stopped)' \
			"Final review $range: needs-attention (review review.md)" \
			"Final review $range: closed" \
			"Final review$range: required-failed (reason stopped)" \
			"Final review-$range: required-failed (reason stopped)" \
			"Final reviewx$range: required-failed (reason stopped)" \
			"Final reviewer$range: required-failed (reason stopped)" \
			"Final reviewer $range: required-failed (reason stopped)" \
			'Final reviewer deadbee..feedbee: required-failed (reason stopped)' \
			'Final reviewer: required-failed (reason stopped)' \
			'Final reviewer: not-required (reason stopped)' \
			'Final reviewer: retained for PR publication' \
			'Final reviewer closed the session' \
			'Final reviewers: deep tier selected' \
			$'Final review: required-failed (reason stopped)\nFinal reviewer: deep tier selected'; do
			check_forge_line "$name" refused "$mode" "$text" || return 0
		done
	done
	ok "$name"
}
case_result_shaped_lines
[ "$failed" -eq 0 ] || exit 1

case_scope_boundaries() {
	local name='private attestations belong to one scope segment' kind first
	for kind in phases forge; do
		new_case
		sed 's/^forge-scope-token:.*/forge-scope-token: q101-deadbeef/' "$LEDGER" >"$REPO/old"
		cat "$REPO/old" >"$LEDGER"
		first=$(sed -n '1p' "$LEDGER")
		[ "$kind" != phases ] || printf '%s\n' "$first" >>"$LEDGER"
		printf 'forge-scope-token: q101-12345678\n' >>"$LEDGER"
		if [ "$kind" = forge ]; then
			printf 'branch-review-complete: %s\ndelivery-complete: acme/widgets#42 @ %s\n' \
				1111111111111111111111111111111111111111 1111111111111111111111111111111111111111 >>"$LEDGER"
		fi
		run_preflight required "$REVIEW" env
		if [ "$STATUS" -eq 0 ]; then fail "$name" "inherited previous-scope $kind"; fi
		if [ "$kind" = phases ]; then
			printf 'branch-review-complete: %s\ndelivery-complete: acme/widgets#42 @ %s\n' \
				1111111111111111111111111111111111111111 1111111111111111111111111111111111111111 >>"$LEDGER"
			run_preflight required "$REVIEW" env
			if [ "$STATUS" -ne 0 ]; then fail "$name" 'fresh scope evidence refused'; fi
			cp "$LEDGER" "$REPO/unchanged"
			run_preflight required "$REVIEW" env
			if [ "$STATUS" -ne 0 ] || ! cmp -s "$LEDGER" "$REPO/unchanged"; then
				fail "$name" 'resume changed or refused scope boundary'
			fi
		fi
	done
}
case_scope_boundaries
[ "$failed" -eq 0 ] || exit 1

case_phase_evidence() {
	local name='phase evidence binds scope, review, forge and delivery' field
	new_case
	printf 'scope-token:\n' >>"$SUMMARY"
	run_preflight required "$REVIEW" env
	if [ "$STATUS" -eq 0 ]; then
		fail "$name" 'malformed duplicate summary line accepted'
		return
	fi
	for field in 'Final review' forge-scope-token branch-review-complete delivery-complete; do
		new_case
		sed "/^$field/d" "$LEDGER" >"$REPO/changed"
		cat "$REPO/changed" >"$LEDGER"
		run_helper required "$REVIEW" env
		if [ "$STATUS" -eq 0 ] || ! assert_no_post "$name"; then
			fail "$name" "missing $field accepted"
			return
		fi
	done
	for field in scope-token reviewed-head-sha delivered-head-sha; do
		new_case
		sed "s/^$field:.*/$field: stale/" "$SUMMARY" >"$REPO/changed"
		cat "$REPO/changed" >"$SUMMARY"
		run_preflight required "$REVIEW" env
		if [ "$STATUS" -eq 0 ]; then
			fail "$name" "stale $field accepted"
			return
		fi
	done
	new_case
	printf 'reviewed-head-sha: 1111111111111111111111111111111111111111\n' >>"$SUMMARY"
	run_preflight required "$REVIEW" env
	if [ "$STATUS" -eq 0 ]; then
		fail "$name" 'duplicate summary field accepted'
		return
	fi
	new_case
	run_helper required "$REVIEW" env PUBLICATION_HEAD=2222222222222222222222222222222222222222
	if [ "$STATUS" -eq 0 ] || ! assert_no_post "$name"; then
		fail "$name" 'changed live head accepted'
		return
	fi
	new_case
	run_preflight not-required 'unverified reason' env
	if [ "$STATUS" -eq 0 ]; then
		fail "$name" 'unverified not-required reason accepted'
		return
	fi
	ok "$name"
}
case_phase_evidence
[ "$failed" -eq 0 ] || exit 1

case_trivial_bugfix_cast() {
	local name='trivial-bugfix Cast result reaches verified publication' reason result
	reason='Cast for trivial-bugfix with explicit acceptance criteria and no plan'
	new_case not-required "$reason"
	result="Final review: not-required (reason $reason, ledger $LEDGER)"
	# Fixture-authored records exercise composition, not actual forge execution.
	run_helper not-required "$reason" env GH_MODE=success
	if [ "$STATUS" -ne 0 ] ||
		[ "$OUTPUT" != https://github.com/acme/widgets/pull/42#issuecomment-73 ] ||
		! grep -qxF "$result" "$LEDGER" ||
		! grep -qxF "    forge review: not required ($reason)" "$STATE/comment-body" ||
		! grep -qxF "review-publication-verified: $OUTPUT" "$LEDGER"; then
		fail "$name" 'Cast result was not preserved through verified publication'
		return
	fi
	ok "$name"
}

case_missing_cast_ledger() {
	local name='unavailable ledger returns to the owning build step' mode kind source
	local failures_before=$failed
	for mode in required not-required; do
		for kind in missing-file missing-parent file-parent; do
			new_case "$mode"
			source=$REVIEW
			[ "$mode" = required ] || source='review was not required after verified scope'
			case $kind in
			missing-file) rm "$LEDGER" ;;
			missing-parent) LEDGER="$REPO/missing/progress.md" ;;
			file-parent) LEDGER="$SUMMARY/progress.md" ;;
			esac
			run_helper "$mode" "$source" env GH_MODE=success
			if [ "$STATUS" -eq 0 ] || ! assert_no_post "$name" ||
				[ -e "$STATE/gh-invoked" ] ||
				! grep -qF 'quest §5' "$REPO/error" ||
				! grep -qF "\$forge for a new handoff" "$REPO/error" ||
				! grep -qF 'park an existing handoff' "$REPO/error" ||
				! grep -qF 'check path/access' "$REPO/error" ||
				! grep -qF 'do not improvise ledger records' "$REPO/error"; then
				fail "$name" "$mode/$kind did not fail locally with phase-aware direction"
			fi
		done
	done
	[ "$failed" -eq "$failures_before" ] || return
	ok "$name"
}

case_trivial_bugfix_cast
case_missing_cast_ledger
case_reconcile_verified_publication
case_reconcile_rejects_mismatched_evidence
case_foreign_claim_stops_publication
case_claim_states_and_destinations
case_invalid_claim_tokens
case_required_safe_review
case_public_safety_stops_publication
case_missing_scan_dependencies
case_compose_source_failure_stops_publication
case_publication_modes
case_comment_failures_never_retry
case_readback_rejects_unverified_comments
case_comment_bound_reports_indeterminacy
case_readback_bound_stops_verification
case_ledger_and_disposal_failures_retain_paths
case_total_disposal_failure_completes_publication
case_partition_follows_the_filesystem
case_markers_stay_payload_and_summary_markers_fail
case_review_without_final_newline_keeps_outer_sentinel_parseable
case_platform_disposers_are_deterministic
case_preflight_precedes_content_validation
case_host_is_pinned_before_publication
case_private_artifacts_and_size_limit
case_preflight_accepts_publishable_large_review
case_payload_slot_composes_and_disposes
case_empty_payload_argument_is_absent
case_payload_validation_stops_publication
case_payload_without_final_newline_keeps_sentinel_outer
case_argument_arity_is_bounded

printf '\n%d passed, %d failed\n' "$passed" "$failed"
[ "$failed" -eq 0 ]
