# shellcheck shell=bash
# GitHub profile for tracker.sh. Sourced, never executed.
#
# It supplies the tracker knowledge the engine deliberately lacks: which command
# to run, how to read its output, and how to map its failures onto the shared
# exit taxonomy.
#
# Every value and function below is read by tracker.sh after it sources this
# file. Linted standalone, shellcheck cannot see that use.
#
# ripgrep applies the contents of RIPGREP_CONFIG_PATH as arguments ahead of the
# ones passed below, so a personal ripgreprc would otherwise choose what this
# profile reads out of `gh` output -- including whether an issue counts as
# blocked. Repeated here rather than left to tracker.sh because a sourced file
# that depends on its caller having done this is a footgun for the next engine.
unset RIPGREP_CONFIG_PATH

# shellcheck disable=SC2034

PROFILE_DECLARES="view:implemented
target_url:implemented
comment_list:implemented
label_history:implemented
search:implemented
create:implemented
label_edit:implemented
label_ensure:implemented
comment_add:implemented
state_set:implemented
link_parent:implemented
link_blocks:implemented
claim_acquire:implemented
claim_verify:implemented
claim_release:implemented
claim_recover:implemented
claim_list:implemented"

# Validates rather than echoes. A die inside $(github_target) would exit only
# the command substitution's subshell, letting an empty target reach gh and be
# misclassified as a transport failure.
# gh writes non-fatal material to stderr while exiting 0, so merging the streams
# turns a release-update notice into the payload. GH_OUT is the value; GH_ERR is
# read only to build a failure message.
#
# An unguarded `github_err_file=$(mktemp)` did not stop anything: it left the
# variable empty, and the `2>` below then failed on the empty path and reported
# a scratch file this host could not create as a gh call that failed -- a local
# fault wearing the tracker's taxonomy. It dies as transport instead, which is
# the class that says the call never reached the tracker and nothing was
# written. mktemp's own diagnostic is discarded rather than relayed, because
# stderr here is the single JSON error object callers parse and a bare line
# beside it breaks that parse; the object below carries the reason instead.
# github_out_file is guarded the same way and for the same reason -- reading
# gh's answer back out of a file rather than a command substitution is what
# lets the call run under a bound at all; references/network-bounds.md records
# why a captured command substitution bounds nothing.
#
# The removal is guarded for the reason every EXIT trap in this repository now
# is: under the engine's `set -e` a trap's non-zero return becomes the process's
# exit status, so an unremovable scratch file turned any clean operation into
# exit 1 -- EXIT_USAGE, which tells the caller it passed bad arguments. Unlike
# the gate scripts, this one cannot name the path it retained: tracker.sh's
# stderr is a single JSON error object that callers parse, and a plain line
# beside it would break the parse on a run that otherwise succeeded. The status
# the run earned is the thing worth protecting here, so the removal is allowed
# to fail quietly and nothing else changes.
github_err_file=''
github_out_file=''
GH_OUT=''
GH_ERR=''
# Set by github_run alongside GH_ERR: 1 when the last call was a bound breach,
# 0 otherwise. A timeout's GH_ERR splices in the raw gh argument list --
# titles, search text, label names, body-file paths, all caller-supplied --
# and github_classify below matches by substring, so an argument reading
# "could not resolve payment gateway" or "auth token rotation" once
# misclassified a timeout as not-found or auth instead of transport. That
# broke completion criterion 2 for every read routed through github_die, and
# for a write it defeated criterion 5's indeterminate-report guarantee by
# sending the call down profile_create's die-outright branch instead of its
# EXIT_PARTIAL one. GH_TIMED_OUT lets github_classify answer from the call's
# own outcome instead of pattern-matching text a timeout never chose.
GH_TIMED_OUT=0
# shellcheck disable=SC2329 # run by the EXIT trap, not called directly
github_cleanup() {
	rm -f -- "$github_err_file" "$github_out_file" || : # scan-fault: deliberate — cleanup; trap reports retention
}

# Seconds. 30 for a call that issues one request, 120 for one that may issue
# more; references/network-bounds.md carries the rule and ADR 0068 the record.
# `:=` rather than `=` so the behaviour suite can export an override before
# tracker.sh sources this profile, reaching the timeout path without waiting a
# field value out.
: "${github_bound_single:=30}"
: "${github_bound_multi:=120}"

# Run a command under a bound. Returns the command's own status, or 124 when
# the bound was exceeded. Trap-free: bounded_call itself takes no EXIT trap of
# its own, so it cannot collide with github_cleanup's. Transcribed from
# references/network-bounds.md; ADR 0068 carries the reasoning; the seven
# non-adaptable properties there hold here unchanged.
github_bounded_call() { # seconds out-file err-file command...
	# rc, not status: under zsh `status` is a read-only special parameter, and a
	# `local status=0` in a sourced body once killed a caller's whole session --
	# the zsh probe near the foot of tracker-test.sh carries that record, which
	# is why this file sources cleanly under zsh at all.
	local bound=$1 out=$2 err=$3 pid waited=0 grace=0 rc=0
	shift 3
	"$@" >"$out" 2>"$err" &
	pid=$!
	# Hundredths, so the counter stays integer arithmetic on a Bash 3.2 floor.
	# The first second polls every 10 ms, so a call that answers at once is not
	# held for a tenth; after it the poll is a tenth.
	while kill -0 "$pid" 2>/dev/null && [ "$waited" -lt "$((bound * 100))" ]; do
		if [ "$waited" -lt 100 ]; then
			sleep 0.01
			waited=$((waited + 1))
		else
			sleep 0.1
			waited=$((waited + 10))
		fi
	done
	if kill -0 "$pid" 2>/dev/null; then
		# TERM, then KILL only if TERM does not land. Never a bare KILL.
		kill -TERM "$pid" 2>/dev/null || :
		while kill -0 "$pid" 2>/dev/null && [ "$grace" -lt 20 ]; do
			sleep 0.1
			grace=$((grace + 1))
		done
		kill -KILL "$pid" 2>/dev/null || :
		wait "$pid" 2>/dev/null || :
		# The writer was killed mid-stream, so the capture is void. Emptying it
		# here makes that structural: a site that parses it anyway gets nothing,
		# not a truncated page that reads as a complete short one.
		: >"$out"
		return 124
	fi
	wait "$pid" || rc=$?
	return "$rc"
}

github_run() { # bound gh-args...
	local bound=$1 rc=0
	shift
	# Validated before it reaches $((bound * 100)): bash evaluates an arithmetic
	# operand as an expression, so a value carrying a command substitution
	# would run it. Digits alone are not enough for that destination -- bash
	# reads 010 as octal 8, and 08 is an arithmetic error that set -e's
	# suspension inside bounded_call's while condition does not abort, so the
	# poll is abandoned and the child it started survives its bound. Every
	# production call reaches this through github_bound_single/_multi above,
	# so the guard is unreachable there; it stays for a future call site or
	# test override that is not, the same reasoning
	# cleared-dependencies.sh:118-134 carries for cleared_dependency_run, the
	# closest structural analog to this wrapper.
	case $bound in
	'' | *[!0-9]* | 0?* | 0)
		die "$EXIT_USAGE" usage \
			"tracker command bound is not a positive whole number of seconds without a leading zero: $bound"
		;;
	esac
	((${#bound} <= 7)) ||
		die "$EXIT_USAGE" usage "tracker command bound is implausibly large: $bound"
	[[ -n $github_err_file && -n $github_out_file ]] || {
		github_err_file=$(mktemp 2>/dev/null) ||
			die "$EXIT_TRANSPORT" transport \
				'could not create a scratch file for the tracker command'
		github_out_file=$(mktemp 2>/dev/null) || {
			rm -f -- "$github_err_file" || : # scan-fault: deliberate — dying anyway; the die below reports the fault
			github_err_file=''
			die "$EXIT_TRANSPORT" transport \
				'could not create a scratch file for the tracker command'
		}
		trap github_cleanup EXIT
	}
	# Braced so the redirect is in place when bash reaps the killed background
	# job: bash prints its own "Terminated: 15" notice on this shell's stderr
	# at that point, and github.sh:58-66 above records that tracker.sh's
	# stderr is a single JSON error object callers parse -- a bare line beside
	# it breaks that parse on a run that otherwise timed out cleanly.
	# references/network-bounds.md:62-69 carries the same requirement.
	{ github_bounded_call "$bound" "$github_out_file" "$github_err_file" gh "$@" || rc=$?; } 2>/dev/null
	if ((rc == 124)); then
		# The capture is already void (github_bounded_call emptied it). The
		# authored diagnostic below replaces whatever fragment gh had written
		# to stderr before it was signalled, but it splices in "$@" -- the gh
		# arguments a caller built from a title, search text, a label, or a
		# body-file path -- so it is not safe for github_classify's substring
		# match to read: an ordinary "could not resolve X" or "auth token Y"
		# argument would misclassify the timeout as not-found or auth. Setting
		# GH_TIMED_OUT here, not text in GH_ERR, is what keeps this call's
		# outcome transport.
		GH_OUT=''
		GH_ERR="gh $* exceeded its ${bound}s network bound and did not answer"
		GH_TIMED_OUT=1
	else
		GH_OUT=$(<"$github_out_file")
		GH_ERR=$(<"$github_err_file")
		GH_TIMED_OUT=0
	fi
	return "$rc"
}

# For the paths whose only failure handling is "classify and die". The write
# paths that must report partial instead call github_run directly.
github_run_checked() { # bound gh-args...
	github_run "$@" || github_die "$GH_ERR"
}

github_require_target() {
	[[ -n ${TRACKER_TARGET:-} ]] ||
		die "$EXIT_USAGE" usage 'operation needs --target OWNER/NAME'
}

# Every issue selector becomes a gh argument, and label-history and link-parent
# splice it into a REST path segment. Callers compose these from issue
# references read out of issue bodies and comments, which any account can write.
# One guard rather than a check per call site, so the contract suite can assert
# its use by reading the profile's own declarations: an operation added later
# that takes a selector and forgets it fails the suite.
github_require_id() { # id name
	[[ $1 =~ ^[0-9]+$ ]] ||
		die "$EXIT_USAGE" usage "$2 must be an issue number: $1"
}

# gh does not expose a machine-readable failure class, so classification is by
# message. An unmatched failure is transport, the class whose contract is "the
# caller decides whether to retry" — never the engine.
# Emits "<exit-code> <class>" so the JSON error object's class always agrees
# with the exit code. Passing a hardcoded class alongside a computed code is how
# a 401 comes to report itself as a transport failure.
github_classify() {
	local output=$1 lowered
	# A timeout's own outcome, not its message text, decides this: GH_TIMED_OUT
	# is set by github_run alongside the GH_ERR it is about to classify, and a
	# timeout's message splices in caller-supplied gh arguments the substring
	# match below cannot tell from a genuine "not found" or "authentication"
	# failure. Checked before the match, not folded into a case arm, so a
	# future arm added below cannot reintroduce the same collision.
	if [[ $GH_TIMED_OUT == 1 ]]; then
		printf '%s %s' "$EXIT_TRANSPORT" transport
		return
	fi
	# gh emits "Not Found (HTTP 404)" from the REST paths and "Could not resolve
	# to an issue" from the GraphQL ones. Matching case-sensitively caught only
	# the second, so a permanently-missing object reported as retryable.
	lowered=$(printf '%s' "$output" | LC_ALL=C tr '[:upper:]' '[:lower:]')
	case $lowered in
	*'could not resolve'* | *'not found'* | *'no such'* | *'http 404'*)
		printf '%s %s' "$EXIT_NOT_FOUND" not-found
		;;
	*'authentication'* | *'http 401'* | *'http 403'* | *'gh auth login'*)
		printf '%s %s' "$EXIT_AUTH" auth
		;;
	*) printf '%s %s' "$EXIT_TRANSPORT" transport ;;
	esac
}

# Single exit path for a failed gh call, so code and class cannot disagree.
github_die() {
	local output=$1 code class
	read -r code class <<<"$(github_classify "$output")"
	die "$code" "$class" "$output"
}

profile_target_url() {
	github_require_target
	local out url
	github_run_checked "$github_bound_single" repo view "$TRACKER_TARGET" --json url --jq .url
	out=$GH_OUT
	url=${out%/}
	printf '%s\n' "$url"
}

profile_view() {
	github_require_target
	(($# >= 1)) || die "$EXIT_USAGE" usage 'view needs an issue id'
	local id=$1 out
	github_require_id "$id" 'issue id'
	github_run_checked "$github_bound_single" issue view "$id" --repo "$TRACKER_TARGET" \
		--json number,title,body,labels,parent,state,url,updatedAt
	out=$GH_OUT
	# Validate the source shape before normalizing. The jq below indexes
	# .parent.number and .labels[].name; a payload carrying "parent":"bad" or
	# "labels":["bad"] would crash it and surface as a transport error rather
	# than the malformed-payload error a caller can act on.
	jq -e '
		type == "object"
		and (.number | type == "number")
		and (.title | type == "string")
		and (.body | type == "string")
		and (.labels | type == "array")
		and all(.labels[]; type == "object" and (.name | type == "string"))
		and (.url | type == "string")
		and ((.parent == null) or
			((.parent | type == "object") and (.parent.number | type == "number")))
	' >/dev/null 2>&1 <<<"$out" ||
		die "$EXIT_TRANSPORT" transport \
			'read-back returned malformed or incomplete JSON'
	jq '{
		id: (.number | tostring),
		ref: ("#" + (.number | tostring)),
		url: .url,
		title: .title,
		body: .body,
		labels: [.labels[].name],
		state: (.state | ascii_downcase),
		done: ((.state | ascii_downcase) == "closed"),
		parent: (if .parent == null then null else (.parent.number | tostring) end),
		updated: (.updatedAt // null)
	}' <<<"$out"
}

profile_comment_list() {
	github_require_target
	(($# >= 1)) || die "$EXIT_USAGE" usage 'comment-list needs an issue id'
	local id=$1 out
	github_require_id "$id" 'issue id'
	github_run_checked "$github_bound_single" issue view "$id" --repo "$TRACKER_TARGET" --json comments
	out=$GH_OUT
	jq -e '(.comments | type == "array")
		and all(.comments[]; type == "object" and (.body | type == "string"))' \
		>/dev/null 2>&1 <<<"$out" ||
		die "$EXIT_TRANSPORT" transport \
			'read-back returned malformed or incomplete JSON'
	jq '[.comments[].body]' <<<"$out"
}

# Enumerated, not the ranges [A-Za-z0-9._:/-] and [A-Za-z0-9._:/ -]: a bash
# bracket expression takes its ranges from the locale's collation, so under a
# territory UTF-8 locale -- the ordinary interactive setting -- [A-Za-z] admits
# accented letters, and `statusé` reached the jq splice below through a guard
# whose comment says it restricts the label to the characters GitHub labels use.
# tracker.sh's profile-name check spells its set out for the same reason.
# Pinning the collation instead would mean an `LC_ALL=C` subshell around the
# match, since a variable assignment cannot prefix the `[[` builtin. Do not
# "simplify" these back to ranges; tests/fixtures/quest-log/tracker-test.sh
# fails if you do.
# The two differ by exactly one character: the space, which a label may contain
# but cannot begin with.
github_label_first='ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789._:/-'
github_label_rest='ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789._:/ -'
readonly github_label_first github_label_rest

# GitHub exposes a label timeline. A tracker without one declares label_history
# degraded to "unknown" rather than guessing, which the tracking conventions
# already define a behavior for.
profile_label_history() {
	github_require_target
	(($# >= 2)) || die "$EXIT_USAGE" usage 'label-history needs an issue id and a label'
	local id=$1 label=$2 out
	github_require_id "$id" 'issue id'
	# The label is spliced into a jq program below, so restrict it to the
	# character set GitHub labels actually use rather than escaping ad hoc.
	[[ $label =~ ^[$github_label_first][$github_label_rest]*$ ]] ||
		die "$EXIT_USAGE" usage "label cannot be queried safely: $label"
	# --slurp aggregates pages before filtering. Without it gh applies --jq to
	# each page separately and a paginated timeline yields one line per page.
	# github_bound_multi, not _single: --paginate can issue more than one
	# request, so the bound covers the whole call and its effective
	# per-page allowance shrinks as the timeline grows.
	github_run_checked "$github_bound_multi" api "repos/$TRACKER_TARGET/issues/$id/timeline" --paginate --slurp \
		--jq "[.[][] | select(.event==\"labeled\" and .label.name==\"$label\")] | last | .created_at // \"unknown\""
	out=$GH_OUT
	[[ -n $out && $out != null ]] || out=unknown
	printf '%s\n' "$out"
}

# Named predicates, not an opaque query string: a query string is
# tracker-native, so accepting one would leave a per-tracker branch in every
# calling skill.
profile_search() {
	github_require_target
	local state=open text='' label='' parent='' updated_before='' query out
	while (($#)); do
		case $1 in
		--state)
			(($# >= 2)) || die "$EXIT_USAGE" usage '--state needs a value'
			state=$2
			shift 2
			;;
		--text)
			(($# >= 2)) || die "$EXIT_USAGE" usage '--text needs a value'
			text=$2
			shift 2
			;;
		--label)
			(($# >= 2)) || die "$EXIT_USAGE" usage '--label needs a value'
			label=$2
			shift 2
			;;
		--parent)
			(($# >= 2)) || die "$EXIT_USAGE" usage '--parent needs a value'
			parent=$2
			shift 2
			;;
		--updated-before)
			(($# >= 2)) || die "$EXIT_USAGE" usage '--updated-before needs a value'
			updated_before=$2
			shift 2
			;;
		*) die "$EXIT_USAGE" usage "unknown search predicate: $1" ;;
		esac
	done
	# Every value is quoted, not just --text: GitHub ORs multiple repo:
	# qualifiers, so one unquoted predicate carrying "repo:other/private"
	# widens the search past --target and returns issues from another repo.
	local value
	for value in "$state" "$label" "$parent" "$updated_before" "$text"; do
		[[ $value != *'"'* ]] ||
			die "$EXIT_USAGE" usage 'search values cannot contain a double quote'
	done
	case $state in
	open | closed | any) ;;
	*) die "$EXIT_USAGE" usage "state must be open, closed or any: $state" ;;
	esac
	query="repo:$TRACKER_TARGET"
	[[ $state == any ]] || query="$query state:$state"
	[[ -z $label ]] || query="$query label:\"$label\""
	[[ -z $parent ]] || query="$query parent-issue:\"$parent\""
	[[ -z $updated_before ]] || query="$query updated:<\"$updated_before\""
	[[ -z $text ]] || query="$query \"$text\""
	github_run_checked "$github_bound_single" search issues "$query" --json number \
		--jq '[.[].number | tostring]'
	out=$GH_OUT
	printf '%s\n' "$out"
}

# One gh invocation, never retried. A failed create may still have landed, so it
# exits partial carrying whatever URL was observed rather than claiming the
# write did not happen: a retry here produces duplicate live issues, and a live
# tenant has no undo.
profile_create() {
	github_require_target
	local title='' body_file='' parent='' rc=0 out url
	local -a labels=()
	while (($#)); do
		case $1 in
		--title)
			(($# >= 2)) || die "$EXIT_USAGE" usage '--title needs a value'
			title=$2
			shift 2
			;;
		--body-file)
			(($# >= 2)) || die "$EXIT_USAGE" usage '--body-file needs a value'
			body_file=$2
			shift 2
			;;
		--label)
			(($# >= 2)) || die "$EXIT_USAGE" usage '--label needs a value'
			labels+=("$2")
			shift 2
			;;
		--parent)
			(($# >= 2)) || die "$EXIT_USAGE" usage '--parent needs a value'
			# Not a positional, but the same value class: an issue selector
			# reaching gh, and this repo's caller documents it as a number.
			github_require_id "$2" 'parent id'
			parent=$2
			shift 2
			;;
		*) die "$EXIT_USAGE" usage "unknown create argument: $1" ;;
		esac
	done
	[[ -n $title && -n $body_file ]] ||
		die "$EXIT_USAGE" usage 'create needs --title and --body-file'
	[[ -f $body_file && -s $body_file ]] ||
		die "$EXIT_USAGE" usage "body file must be a populated regular file: $body_file"

	local -a args=(issue create --repo "$TRACKER_TARGET" --title "$title"
		--body-file "$body_file")
	if ((${#labels[@]})); then
		local label
		for label in "${labels[@]}"; do args+=(--label "$label"); done
	fi
	[[ -z $parent ]] || args+=(--parent "$parent")

	github_run "$github_bound_single" "${args[@]}" || rc=$?
	out=$GH_OUT
	url=$(printf '%s\n' "$out" |
		rg -o 'https://[^/[:space:]]+/[^/[:space:]]+/[^/[:space:]]+/issues/[0-9]+' |
		tail -n 1 || true) # scan-fault: deliberate — in-memory input, ADR 0032 decision 4
	if ((rc != 0)); then
		# A failure that cannot have written is not partial. Reporting an
		# auth or not-found error as "the write may have landed" tells an
		# operator an issue exists when none does.
		local code class
		read -r code class <<<"$(github_classify "$GH_ERR")"
		if [[ $class == auth || $class == not-found ]] && [[ -z $url ]]; then
			die "$code" "$class" "$GH_ERR"
		fi
		jq -Rrn --arg m "$GH_ERR" --arg u "$url" \
			'{error: "partial", message: $m, partial: {url: $u}}' >&2
		exit "$EXIT_PARTIAL"
	fi
	if [[ -z $url ]]; then
		# The write landed; only the identity is unknown. Partial, never a
		# failure -- an operator told "creation failed" re-runs it.
		jq -Rrn --arg m 'created issue URL could not be resolved' \
			'{error: "partial", message: $m, partial: {}}' >&2
		exit "$EXIT_PARTIAL"
	fi
	jq -n --arg u "$url" '{id: ($u | split("/") | last), url: $u}'
}

# Adds and removes travel together. Splitting them breaks the canonical-state
# record's single-active-status invariant in both possible orders: add-then-
# remove leaves two status labels if the second call fails, remove-then-add
# leaves none.
profile_label_edit() {
	github_require_target
	(($# >= 1)) || die "$EXIT_USAGE" usage 'label-edit needs an issue id'
	local id=$1 rc=0 out
	github_require_id "$id" 'issue id'
	shift
	local -a args=(issue edit "$id" --repo "$TRACKER_TARGET")
	local -a requested_adds=() requested_removes=()
	while (($#)); do
		case $1 in
		--add)
			(($# >= 2)) || die "$EXIT_USAGE" usage '--add needs a value'
			args+=(--add-label "$2")
			requested_adds+=("$2")
			shift 2
			;;
		--remove)
			(($# >= 2)) || die "$EXIT_USAGE" usage '--remove needs a value'
			args+=(--remove-label "$2")
			requested_removes+=("$2")
			shift 2
			;;
		*) die "$EXIT_USAGE" usage "unknown label-edit argument: $1" ;;
		esac
	done
	github_run "$github_bound_single" "${args[@]}" || rc=$?
	out=$GH_OUT
	if ((rc != 0)); then
		# partial names what was requested, so a caller can repair rather than
		# guess which half of the delta landed.
		jq -Rrn --arg m "$GH_ERR" \
			--argjson adds "$(printf '%s\n' "${requested_adds[@]+"${requested_adds[@]}"}" |
				jq -Rn '[inputs | select(. != "")]')" \
			--argjson removes "$(printf '%s\n' "${requested_removes[@]+"${requested_removes[@]}"}" |
				jq -Rn '[inputs | select(. != "")]')" \
			'{error: "partial", message: $m,
			  partial: {requested_adds: $adds, requested_removes: $removes}}' >&2
		exit "$EXIT_PARTIAL"
	fi
	printf '{}\n'
}

profile_label_ensure() {
	github_require_target
	(($# >= 3)) || die "$EXIT_USAGE" usage 'label-ensure needs a name, colour and description'
	local name=$1 color=$2 description=$3 rc=0 out
	github_run "$github_bound_single" label create "$name" --repo "$TRACKER_TARGET" --color "$color" \
		--description "$description" || rc=$?
	out=$GH_OUT
	((rc == 0)) && {
		printf '{}\n'
		return 0
	}
	# A bound breach here is indeterminate the same way every other write in
	# this file is: the label may already have landed. github_die below would
	# classify it correctly (GH_TIMED_OUT forces transport), but this is a
	# write, and transport is a failure class, not the indeterminate report
	# network-bounds.md's "Writes" section requires -- so it is routed to
	# EXIT_PARTIAL before that classification runs, matching
	# profile_comment_add and profile_state_set.
	((rc != 124)) || die "$EXIT_PARTIAL" partial "$GH_ERR"
	# An already-existing label is the ordinary case, not a failure. gh reports
	# it on stderr, so this reads GH_ERR; masking a no-scope failure as success
	# is what this distinction exists to prevent.
	case $GH_ERR in
	*'already exists'*)
		printf '{}\n'
		return 0
		;;
	esac
	github_die "$GH_ERR"
}

profile_comment_add() {
	github_require_target
	(($# >= 2)) || die "$EXIT_USAGE" usage 'comment-add needs an issue id and a body file'
	local id=$1 body_file=$2 rc=0 out
	github_require_id "$id" 'issue id'
	[[ -f $body_file && -s $body_file ]] ||
		die "$EXIT_USAGE" usage "body file must be a populated regular file: $body_file"
	github_run "$github_bound_single" issue comment "$id" --repo "$TRACKER_TARGET" \
		--body-file "$body_file" || rc=$?
	out=$GH_OUT
	((rc == 0)) || die "$EXIT_PARTIAL" partial "$GH_ERR"
	printf '{}\n'
}

profile_state_set() {
	github_require_target
	(($# >= 2)) || die "$EXIT_USAGE" usage 'state-set needs an issue id and a state'
	local id=$1 state=$2 rc=0 out verb
	github_require_id "$id" 'issue id'
	case $state in
	open) verb=reopen ;;
	closed) verb=close ;;
	*) die "$EXIT_USAGE" usage "state must be open or closed: $state" ;;
	esac
	github_run "$github_bound_single" issue "$verb" "$id" --repo "$TRACKER_TARGET" || rc=$?
	out=$GH_OUT
	((rc == 0)) || die "$EXIT_PARTIAL" partial "$GH_ERR"
	printf '{}\n'
}

# The sub-issues endpoint takes the child's *database* id as an integer, not its
# issue number, and -f would send it as a string. Everywhere else in this
# contract `id` is the issue number, so the id has to be resolved here.
profile_link_parent() {
	github_require_target
	(($# >= 2)) || die "$EXIT_USAGE" usage 'link-parent needs a child and a parent id'
	local child=$1 parent=$2 rc=0 out child_db_id
	github_require_id "$child" 'child id'
	github_require_id "$parent" 'parent id'
	github_run_checked "$github_bound_single" api "repos/$TRACKER_TARGET/issues/$child" --jq .id
	child_db_id=$GH_OUT
	[[ $child_db_id =~ ^[0-9]+$ ]] ||
		die "$EXIT_TRANSPORT" transport \
			"could not resolve a database id for issue $child"
	# The sub_issues call is a write -- it creates the parent/child link on
	# GitHub -- so it takes the direct github_run idiom every other write in
	# this file uses, not github_run_checked's read-style die-on-any-failure.
	# A bound breach here is indeterminate, not a plain failure, and is now
	# reachable for the first time; reported through EXIT_PARTIAL per
	# completion criterion 5, before the classified die below that answers
	# only a genuine, non-timeout failure.
	github_run "$github_bound_single" api "repos/$TRACKER_TARGET/issues/$parent/sub_issues" \
		-F "sub_issue_id=$child_db_id" || rc=$?
	out=$GH_OUT
	((rc != 124)) || die "$EXIT_PARTIAL" partial "$GH_ERR"
	((rc == 0)) || github_die "$GH_ERR"
	printf '{}\n'
}

# GitHub has no typed dependency edge, so a body line is the record. That is
# exactly why this is profile detail rather than a convention every skill has to
# know: a tracker with native links implements the same operation differently.
profile_link_blocks() {
	github_require_target
	(($# >= 2)) || die "$EXIT_USAGE" usage 'link-blocks needs a blocker and a blocked id'
	local blocker=$1 blocked=$2 body rc=0 out='' tmp
	# The blocker is also spliced into the regular expression below.
	github_require_id "$blocker" 'blocker id'
	github_require_id "$blocked" 'blocked id'
	github_run_checked "$github_bound_single" issue view "$blocked" --repo "$TRACKER_TARGET" --json body \
		--jq .body
	body=$GH_OUT
	# \r? because GitHub stores web-authored bodies with CRLF and rg's $ does not
	# match before \r -- without it the guard never fires and every call appends
	# another line. create-verified-issue.sh already does this for its sections.
	# Already linked: return without writing. Skipping the write makes the
	# operation idempotent in the common case and keeps it out of the
	# read-modify-write race entirely.
	if printf '%s\n' "$body" |
		rg -q --no-config "^Blocked by #$blocker( — [^[:space:]].*)?\r?\$"; then
		printf '{}\n'
		return 0
	fi
	body="$body
Blocked by #$blocker"
	# Guarded for the reason github_run's is, and dying before the edit rather
	# than after it: an unguarded assignment exits on mktemp's own status, which
	# is EXIT_USAGE here and would tell the caller its ids were malformed. The
	# write has not happened yet, so transport -- the call never reached the
	# tracker -- is the truthful class, and partial would wrongly claim it might
	# have landed.
	tmp=$(mktemp 2>/dev/null) ||
		die "$EXIT_TRANSPORT" transport \
			'could not create a scratch file for the dependency edit'
	printf '%s\n' "$body" >"$tmp"
	github_run "$github_bound_single" issue edit "$blocked" --repo "$TRACKER_TARGET" --body-file "$tmp" ||
		rc=$?
	out=$GH_OUT
	rm -f -- "$tmp"
	((rc == 0)) || die "$EXIT_PARTIAL" partial "$GH_ERR"
	printf '{}\n'
}

# --- quest claims ------------------------------------------------------------
# The claim label grammar. Charsets are enumerated, not ranged, for the same
# locale-collation reason as github_label_first above.
github_claim_chars='ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-'
readonly github_claim_chars

github_claim_validate_token() { # token
	[[ $1 =~ ^[$github_claim_chars]+$ && ${#1} -le 32 ]] ||
		die "$EXIT_USAGE" usage "claim token must be 1-32 chars of [A-Za-z0-9-]: $1"
}

github_claim_validate_producer() { # login
	[[ $1 =~ ^[$github_claim_chars]+$ && ${#1} -le 39 ]] ||
		die "$EXIT_USAGE" usage "claim producer must be a GitHub login: $1"
}

# Reads the claim label for an issue into CLAIM_STATE (absent|held|malformed)
# and, when held, CLAIM_TOKEN/CLAIM_PRODUCER/CLAIM_AT. Returns 2 when the
# store could not be read at all, leaving the error class to the caller:
# acquire reports partial (its create may have landed), the others die
# classified. Variables rather than stdout keep the caller's payload free.
CLAIM_STATE=''
CLAIM_TOKEN=''
CLAIM_PRODUCER=''
CLAIM_AT=''
github_claim_read() { # issue
	local issue=$1 rc=0 desc f1 f2 f3 rest
	CLAIM_STATE=''
	CLAIM_TOKEN=''
	CLAIM_PRODUCER=''
	CLAIM_AT=''
	github_run "$github_bound_single" api "repos/$TRACKER_TARGET/labels/quest-claim%2F$issue" \
		--jq '.description // ""' || rc=$?
	if ((rc != 0)); then
		local code class
		read -r code class <<<"$(github_classify "$GH_ERR")"
		if [[ $class == not-found ]]; then
			CLAIM_STATE=absent
			return 0
		fi
		return 2
	fi
	desc=$GH_OUT
	f1='' f2='' f3='' rest=''
	IFS=';' read -r f1 f2 f3 rest <<<"$desc"
	# The epoch is bounded as well as digit-checked: eleven digits caps the
	# value far below int64 overflow in later age arithmetic, and an epoch
	# more than a day in the future is a hand-crafted claim meant to defeat
	# the --older-than guard, not clock skew (skew is bounded at 300 s).
	if [[ -n $rest || -z $f1 || -z $f2 || -z $f3 ]] ||
		[[ ! $f1 =~ ^[$github_claim_chars]+$ || ${#f1} -gt 32 ]] ||
		[[ ! $f2 =~ ^[$github_claim_chars]+$ || ${#f2} -gt 39 ]] ||
		[[ ! $f3 =~ ^[0123456789]{1,11}$ ]] ||
		((f3 > $(date -u +%s) + 86400)); then
		CLAIM_STATE=malformed
		return 0
	fi
	CLAIM_STATE=held
	CLAIM_TOKEN=$f1
	CLAIM_PRODUCER=$f2
	CLAIM_AT=$f3
}

# Emits the conflict payload on stderr and exits EXIT_CONFLICT. Reads the
# state github_claim_read left behind.
github_claim_conflict() { # issue
	local issue=$1
	if [[ $CLAIM_STATE == absent ]]; then
		jq -n --arg i "$issue" \
			'{error: "conflict", holder: null,
			  message: ("expected claim on issue " + $i + " is absent")}' >&2
	elif [[ $CLAIM_STATE == malformed ]]; then
		jq -n --arg i "$issue" \
			'{error: "conflict",
			  holder: {token: null, producer: null, at: null, malformed: true},
			  message: ("foreign claim on issue " + $i + " has an unparseable description")}' >&2
	else
		jq -n --arg i "$issue" --arg t "$CLAIM_TOKEN" \
			--arg p "$CLAIM_PRODUCER" --arg a "$CLAIM_AT" \
			'{error: "conflict",
			  holder: {token: $t, producer: $p, at: $a, malformed: false},
			  message: ("live foreign claim on issue " + $i)}' >&2
	fi
	exit "$EXIT_CONFLICT"
}

# Parses the shared --token/--producer flags. Sets TOKEN and PRODUCER.
github_claim_parse_owner() { # args...
	TOKEN=''
	PRODUCER=''
	while (($#)); do
		case $1 in
		--token)
			(($# >= 2)) || die "$EXIT_USAGE" usage '--token needs a value'
			TOKEN=$2
			shift 2
			;;
		--producer)
			(($# >= 2)) || die "$EXIT_USAGE" usage '--producer needs a value'
			PRODUCER=$2
			shift 2
			;;
		*) die "$EXIT_USAGE" usage "unknown claim argument: $1" ;;
		esac
	done
	github_claim_validate_token "$TOKEN"
	github_claim_validate_producer "$PRODUCER"
}

profile_claim_acquire() {
	github_require_target
	(($# >= 1)) || die "$EXIT_USAGE" usage 'claim-acquire needs an issue id'
	local issue=$1 rc=0 epoch desc create_err
	github_require_id "$issue" 'issue id'
	shift
	local TOKEN PRODUCER
	github_claim_parse_owner "$@"
	epoch=$(date -u +%s)
	desc="$TOKEN;$PRODUCER;$epoch"
	github_run "$github_bound_single" label create "quest-claim/$issue" --repo "$TRACKER_TARGET" \
		--color 6b7280 --description "$desc" || rc=$?
	if ((rc == 0)); then
		jq -n --arg i "$issue" --arg t "$TOKEN" --arg p "$PRODUCER" --arg a "$epoch" \
			'{claimed: true, issue: $i, token: $t, producer: $p, at: $a}'
		return 0
	fi
	# Every create failure resolves by read-back, never by message text: the
	# store's state is the only trustworthy discriminator between losing the
	# race, winning but losing the response, and a create that genuinely
	# failed. The create's own error is preserved across the read-back --
	# GH_ERR *and* GH_TIMED_OUT belong to whichever gh ran last, and
	# github_claim_read below makes its own github_run call, which resets
	# both. Without create_timed_out, a create that genuinely timed out
	# followed by a read-back that answers (rather than itself timing out)
	# would reach the absent-case classify below with GH_TIMED_OUT reset to
	# 0 -- the same message-text misclassification the rest of this file was
	# just fixed against, just via a stale flag instead of a missing one.
	create_err=$GH_ERR
	local create_timed_out=$GH_TIMED_OUT
	local read_status=0
	github_claim_read "$issue" || read_status=$?
	if ((read_status != 0)); then
		jq -Rrn --arg m "$GH_ERR" \
			'{error: "partial", message: $m, partial: {stage: "read-back"}}' >&2
		exit "$EXIT_PARTIAL"
	fi
	case $CLAIM_STATE in
	held)
		if [[ $CLAIM_TOKEN == "$TOKEN" ]]; then
			jq -n --arg i "$issue" --arg t "$TOKEN" \
				--arg p "$CLAIM_PRODUCER" --arg a "$CLAIM_AT" \
				'{claimed: true, recovered: "self", issue: $i,
				  token: $t, producer: $p, at: $a}'
			return 0
		fi
		github_claim_conflict "$issue"
		;;
	malformed)
		github_claim_conflict "$issue"
		;;
	absent)
		# Restore the create's own timed-out state before classifying its
		# error: github_claim_read's own github_run call has already
		# overwritten GH_TIMED_OUT with the read-back's outcome.
		GH_TIMED_OUT=$create_timed_out
		github_die "$create_err"
		;;
	esac
}

profile_claim_verify() {
	github_require_target
	(($# >= 1)) || die "$EXIT_USAGE" usage 'claim-verify needs an issue id'
	local issue=$1 now age
	github_require_id "$issue" 'issue id'
	shift
	local TOKEN=''
	while (($#)); do
		case $1 in
		--token)
			(($# >= 2)) || die "$EXIT_USAGE" usage '--token needs a value'
			TOKEN=$2
			shift 2
			;;
		--producer)
			(($# >= 2)) || die "$EXIT_USAGE" usage '--producer needs a value'
			[[ $2 != --* ]] || die "$EXIT_USAGE" usage '--producer needs a value'
			github_claim_validate_producer "$2"
			shift 2
			;;
		*) die "$EXIT_USAGE" usage "unknown claim-verify argument: $1" ;;
		esac
	done
	github_claim_validate_token "$TOKEN"
	github_claim_read "$issue" || github_die "$GH_ERR"
	case $CLAIM_STATE in
	absent)
		die "$EXIT_NOT_FOUND" not-found "no claim on issue $issue"
		;;
	malformed)
		github_claim_conflict "$issue"
		;;
	held)
		if [[ $CLAIM_TOKEN == "$TOKEN" ]]; then
			now=$(date -u +%s)
			age=$((now - CLAIM_AT))
			jq -n --argjson age "$age" '{held: true, age_seconds: $age}'
			return 0
		fi
		github_claim_conflict "$issue"
		;;
	esac
}

profile_claim_release() {
	github_require_target
	(($# >= 1)) || die "$EXIT_USAGE" usage 'claim-release needs an issue id'
	local issue=$1 rc=0
	github_require_id "$issue" 'issue id'
	shift
	local TOKEN=''
	while (($#)); do
		case $1 in
		--token)
			(($# >= 2)) || die "$EXIT_USAGE" usage '--token needs a value'
			TOKEN=$2
			shift 2
			;;
		*) die "$EXIT_USAGE" usage "unknown claim-release argument: $1" ;;
		esac
	done
	github_claim_validate_token "$TOKEN"
	github_claim_read "$issue" || github_die "$GH_ERR"
	case $CLAIM_STATE in
	absent)
		printf '{}\n'
		return 0
		;;
	malformed)
		github_claim_conflict "$issue"
		;;
	held)
		[[ $CLAIM_TOKEN == "$TOKEN" ]] || github_claim_conflict "$issue"
		github_run "$github_bound_single" label delete "quest-claim/$issue" --repo "$TRACKER_TARGET" \
			--yes || rc=$?
		# A bound breach is indeterminate, same as any other write: the delete
		# may have landed. Reported through EXIT_PARTIAL rather than the
		# classified die below, per network-bounds.md's "Writes" section and
		# completion criterion 5 -- a retry still reads absent and returns {}
		# if the delete did land, so this loses no idempotency, only the
		# wrong exit class for the ambiguous case.
		((rc != 124)) || die "$EXIT_PARTIAL" partial "$GH_ERR"
		# A delete that landed with a lost response classifies transport; the
		# re-run reads absent and returns {}.
		((rc == 0)) || github_die "$GH_ERR"
		printf '{}\n'
		;;
	esac
}

profile_claim_recover() {
	github_require_target
	(($# >= 1)) || die "$EXIT_USAGE" usage 'claim-recover needs an issue id'
	local issue=$1 older_than='' force=0 expect_token='' expect_seen=0 rc=0 now age epoch desc
	github_require_id "$issue" 'issue id'
	shift
	local TOKEN PRODUCER
	while (($#)); do
		case $1 in
		--token)
			(($# >= 2)) || die "$EXIT_USAGE" usage '--token needs a value'
			TOKEN=$2
			shift 2
			;;
		--producer)
			(($# >= 2)) || die "$EXIT_USAGE" usage '--producer needs a value'
			PRODUCER=$2
			shift 2
			;;
		--older-than)
			(($# >= 2)) || die "$EXIT_USAGE" usage '--older-than needs a value'
			older_than=$2
			shift 2
			;;
		--expect-token)
			(($# >= 2)) || die "$EXIT_USAGE" usage '--expect-token needs a value'
			expect_token=$2
			expect_seen=1
			shift 2
			;;
		--force)
			force=1
			shift
			;;
		*) die "$EXIT_USAGE" usage "unknown claim-recover argument: $1" ;;
		esac
	done
	github_claim_validate_token "$TOKEN"
	github_claim_validate_producer "$PRODUCER"
	[[ -n $older_than || $force == 1 ]] ||
		die "$EXIT_USAGE" usage 'claim-recover needs --older-than or --force'
	if [[ -n $older_than && ! $older_than =~ ^[0123456789]+$ ]]; then
		die "$EXIT_USAGE" usage "--older-than must be seconds: $older_than"
	fi
	if ((force == 1)); then
		[[ -n $expect_token ]] ||
			die "$EXIT_USAGE" usage '--force needs --expect-token <holder-token>'
		github_claim_validate_token "$expect_token"
	else
		((expect_seen == 0)) || die "$EXIT_USAGE" usage '--expect-token requires --force'
	fi
	github_claim_read "$issue" || github_die "$GH_ERR"
	# This checks the direct read, not an atomic compare-delete: GitHub's
	# unconditional DELETE can still race a holder change after this guard.
	if ((force == 1)); then
		[[ $CLAIM_STATE == held && $CLAIM_TOKEN == "$expect_token" ]] ||
			github_claim_conflict "$issue"
	fi
	case $CLAIM_STATE in
	held)
		if ((force == 0)); then
			now=$(date -u +%s)
			age=$((now - CLAIM_AT))
			((age >= older_than)) || github_claim_conflict "$issue"
		fi
		github_run "$github_bound_single" label delete "quest-claim/$issue" --repo "$TRACKER_TARGET" \
			--yes || rc=$?
		# A bound breach here is indeterminate, not a plain delete failure: the
		# delete may have landed, and unlike claim_release this function still
		# has a create ahead of it, so reading "untouched" from a merely
		# unanswered call would be worse than the pure-delete case. Reported
		# through EXIT_PARTIAL per completion criterion 5, before the die
		# below that answers only a genuine, non-timeout failure.
		((rc != 124)) || die "$EXIT_PARTIAL" partial "$GH_ERR"
		# Delete failed: the old claim stands untouched, and a retry matches
		# the same guard.
		((rc == 0)) || github_die "$GH_ERR"
		;;
	malformed) github_claim_conflict "$issue" ;;
	absent) : ;;
	esac
	epoch=$(date -u +%s)
	desc="$TOKEN;$PRODUCER;$epoch"
	rc=0
	github_run "$github_bound_single" label create "quest-claim/$issue" --repo "$TRACKER_TARGET" \
		--color 6b7280 --description "$desc" || rc=$?
	if ((rc != 0)); then
		# Between delete and create the store may be absent; the caller
		# re-runs claim-acquire, which takes the absent path.
		jq -Rrn --arg m "$GH_ERR" \
			'{error: "partial", message: $m, partial: {stage: "create"}}' >&2
		exit "$EXIT_PARTIAL"
	fi
	jq -n --arg i "$issue" --arg t "$TOKEN" --arg p "$PRODUCER" --arg a "$epoch" \
		'{claimed: true, recovered: "stale-or-forced", issue: $i,
		  token: $t, producer: $p, at: $a}'
}

profile_claim_list() {
	github_require_target
	local out
	# github_bound_multi, not _single: --paginate can issue more than one
	# request as the claim-label set grows, so the bound covers the whole call.
	github_run_checked "$github_bound_multi" api "repos/$TRACKER_TARGET/labels?per_page=100" \
		--paginate \
		--jq '.[] | select(.name | test("^quest-claim/[0-9]+$")) | {name, description}'
	out=$GH_OUT
	# Per-page output is a stream of {name, description} objects; slurp and
	# map to the entry schema. A description failing any grammar check marks
	# the whole entry malformed -- no partial parsing, so a bad field never
	# rides beside good ones.
	jq -s '
		def grammar:
			(. // "") | split(";") as $f
			| ($f | length) == 3
				and ($f[0] | test("^[A-Za-z0-9-]{1,32}$"))
				and ($f[1] | test("^[A-Za-z0-9-]{1,39}$"))
				and ($f[2] | test("^[0-9]{1,11}$"))
				and ($f[2] | tonumber) <= (now + 86400);
		[ .[]
			| .name as $n
			| if (.description | grammar) then
				(.description | split(";")) as $f
				| {issue: ($n | ltrimstr("quest-claim/")),
				   token: $f[0], producer: $f[1], at: $f[2],
				   malformed: false}
			else
				{issue: ($n | ltrimstr("quest-claim/")),
				 token: null, producer: null, at: null,
				 malformed: true}
			end ]
	' <<<"$out"
}
