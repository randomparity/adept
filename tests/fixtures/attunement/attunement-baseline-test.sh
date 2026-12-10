#!/usr/bin/env bash
# shellcheck disable=SC2016 # Fixture commands expand variables only in the isolated child.
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/../../.." && pwd -P)
# shellcheck source=SCRIPTDIR/../../../scripts/test-fixture-helpers.sh
. "$ROOT/scripts/test-fixture-helpers.sh"
fixture_init attunement-baseline
clear_git_env
helper=$ROOT/skills/attunement/scripts/observe-baseline
export TRACE="$SCRATCH/trace"
parent="$SCRATCH/worker roots"
mkdir "$parent" "$SCRATCH/source"
parent=$(cd "$parent" && pwd -P)
cd "$SCRATCH/source"
git init -q
echo original >tracked
cat >project-env <<'ACTIVATE'
set -e
test -f .installed
export BASELINE_FIXTURE_PROFILE=development
echo activate >>"$TRACE"
ACTIVATE
git add tracked project-env
git -c user.name=Fixture -c user.email=fixture@example.invalid commit --allow-empty -qm base
sha=$(git rev-parse HEAD)
git -c user.name=Fixture -c user.email=fixture@example.invalid commit --allow-empty -qm newer
original=$(git rev-parse HEAD)
echo private >caller-file
setup='[ ! -e caller-file ] && echo setup > .setup && echo setup >> "$TRACE"'
prereq='test -f .setup && echo prerequisites >> "$TRACE"'
guard='git rev-parse HEAD >> "$TRACE"; pwd -P >> "$TRACE"; echo guard >> "$TRACE"'
observe() {
	: >"$TRACE"
	"$helper" "$sha" "$parent" "${COST:-1}" "$1" "$2" "$3" "$4" >"$SCRATCH/result" 3>"$SCRATCH/guard.log"
	[[ $(git rev-parse HEAD) == "$original" && $(cat caller-file) == private ]] ||
		fail 'source checkout changed'
	[[ $(git worktree list --porcelain | awk '/^worktree /{n++} END{print n}') == 1 ]] ||
		fail 'worktree registration leaked'
	[[ -z $(ls -A "$parent") ]] || fail 'private worktree directory leaked'
}
field() {
	local key=$1 value=$2
	grep -Fxq "$key: $value" "$SCRATCH/result" || {
		cat "$SCRATCH/result" >&2
		fail "missing $key: $value"
	}
}
phase_write='echo "$PHASE" >&4; echo "$PHASE" >&5'
observe green "PHASE=setup; $phase_write" "PHASE=prerequisites; $phase_write" \
	"PHASE=guardrail; $phase_write" 4>"$SCRATCH/fd4" 5>"$SCRATCH/fd5"
field classification both-green
for output in "$SCRATCH/fd4" "$SCRATCH/fd5"; do
	[[ $(cat "$output") == "$(printf 'setup\nprerequisites\nguardrail')" ]] ||
		fail 'caller descriptor lost between phases'
done

timer_fault() {
	local injection=$1 diagnostic=$2 rc=0
	printf '%s\n' "$injection" >"$SCRATCH/timer-fault"
	BASH_ENV="$SCRATCH/timer-fault" "$helper" "$sha" "$parent" 1 green : : : \
		>"$SCRATCH/result" 2>"$SCRATCH/error" 3>"$SCRATCH/guard.log" || rc=$?
	[[ $rc == 2 ]] || fail "timer fault returned $rc"
	grep -Fq "$diagnostic" "$SCRATCH/error" || fail "missing timer diagnostic: $diagnostic"
	[[ ! -s $SCRATCH/guard.log ]] || fail 'timer fault left unexpected guardrail output'
	[[ $(git worktree list --porcelain | awk '/^worktree /{n++} END{print n}') == 1 ]] ||
		fail 'timer fault leaked worktree registration'
}
timer_fault 'mkfifo() { return 1; }' 'cannot create deadline FIFO'
[[ ! -s $SCRATCH/result && -z $(ls -A "$parent") ]] || fail 'FIFO creation failure leaked state'
timer_fault 'read() {
	if [[ $# == 3 && $1 == -r && $2 == -t ]]; then return 2; fi
	builtin read "$@"
}' 'deadline timer failed'
[[ ! -s $SCRATCH/result && -z $(ls -A "$parent") ]] || fail 'timer read failure leaked state'
timer_fault 'unlink() { return 1; }' 'cannot remove deadline FIFO'
retained=("$parent"/.attunement-baseline.*/deadline)
[[ ${#retained[@]} == 1 && -p ${retained[0]} ]] || fail 'missing retained FIFO'
unlink "${retained[0]}"
rmdir "${retained[0]%/*}"
[[ -z $(ls -A "$parent") ]] || fail 'unexpected retained timer state'

# Force the old PID cancellation to fail and record any timer that runs to term.
cat >"$SCRATCH/failed-cancel" <<'STUB'
kill() {
	if [[ $# == 1 && $1 =~ ^[0-9]+$ ]]; then return 1; fi
	builtin kill "$@"
}
read() {
	if [[ $# == 3 && $1 == -r && $2 == -t && $3 == 1800 ]]; then
		# EOF makes the FIFO readable. A retained writer exhausts this shortened deadline.
		if ! python3 -c 'import select, sys; sys.exit(not select.select([0], [], [], 8)[0])'; then
			echo expired >>"$TRACE"
			return 142
		fi
	fi
	builtin read "$@"
}
sleep() {
	if [[ $1 == 1800 ]]; then
		/bin/sleep 2
		echo expired >>"$TRACE"
	else
		command sleep "$@"
	fi
}
STUB
BASH_ENV="$SCRATCH/failed-cancel" observe green : 'exit 4' "$guard"
field local 'not-run (prerequisites failed)'
field classification unknown
[[ ! -s $SCRATCH/guard.log ]] || fail 'guardrail ran after prerequisite failure'
[[ ! -s $TRACE ]] || fail 'completed phase waited for the timer deadline'

unset BASELINE_FIXTURE_PROFILE
install='test ! -e .installed && touch .installed && echo setup >> "$TRACE"'
activate='. ./project-env'
check_profile='test "${BASELINE_FIXTURE_PROFILE:-}" = development'
observe green "$install" "$activate
$check_profile" "$activate
$check_profile"
field classification both-green
[[ $(cat "$TRACE") == "$(printf 'setup\nactivate\nactivate')" ]] ||
	fail 'expected one setup and separate prerequisite and guardrail activations'

# Splice the shipped substitution into the actual caller argument. Only the
# installed plugin root is supplied by the fixture, as it is by the harness.
fixture_root="$SCRATCH/owner's fixture root"
mkdir -p "$fixture_root/skills/attunement/scripts"
fixture_detector="$fixture_root/skills/attunement/scripts/detect-host-architecture"
printf '%s\n' 'observe green "$1" "$2" "$3' >"$SCRATCH/invoke-capture"
awk '
  $0 == "```bash name=baseline-host-capture" { read_code = 1; next }
  read_code && $0 == "$(" { expression = 1 }
  expression { gsub(/<plugin root>/, "${fixture_root}"); print }
  expression && $0 == ")" { found = 1; exit }
  read_code && $0 == "```" { exit }
  END { if (!found) exit 1 }
' "$ROOT/skills/attunement/SKILL.md" >>"$SCRATCH/invoke-capture"
printf '%s\n' '$4"' >>"$SCRATCH/invoke-capture"
export PROBE_TRACE PROBE_MODE
fixture_setup=$install
fixture_prerequisites=:
cat >"$fixture_detector" <<'PROBE'
#!/usr/bin/env bash
set -eu
printf '%s\n' "$PPID" >"$PROBE_TRACE/capture-pid"
printf '%s\n' "$$" >"$PROBE_TRACE/pid"
printf 'ok\tarm64\n'
case $PROBE_MODE in
slow*) exec sleep 30 ;;
fail) exit 1 ;;
esac
printf 'HOST_FS\tstable worktree=ext4 temp=tmpfs\n'
printf '%s\n' "$BASELINE_FIXTURE_PROFILE" >"$PROBE_TRACE/activation"
PROBE
chmod +x "$fixture_detector"
for PROBE_MODE in slow-red slow-green fail complete job-control; do
	PROBE_TRACE=$(mktemp -d "$SCRATCH/capture.XXXXXX")
	private_log="$PROBE_TRACE/run.log"
	guard_end='while [[ ! -s $PROBE_TRACE/pid ]]; do sleep 0.05; done
wait
printf "guardrail reached\n"; exit 7'
	guard_start=$activate
	if [[ $PROBE_MODE == slow-green ]]; then
		guard_end=${guard_end%'; exit 7'}
	elif [[ $PROBE_MODE == fail ]]; then
		guard_end='while [[ ! -s $PROBE_TRACE/pid ]]; do sleep 0.05; done
capture_pid=$(cat "$PROBE_TRACE/capture-pid")
while kill -0 "$capture_pid" 2>/dev/null; do sleep 0.05; done
printf "guardrail reached\n"; exit 7'
	elif [[ $PROBE_MODE == job-control ]]; then
		guard_start="$activate
set -m"
		guard_end='printf "guardrail reached\n"; exit 7'
	elif [[ $PROBE_MODE == complete ]]; then
		guard_end='while [[ ! -f $PROBE_TRACE/run.log.capture/ready.0 ]]; do sleep 0.05; done
printf "guardrail reached\n"'
	fi
	# shellcheck disable=SC1091 # The harness supplies the installed path in the extracted recipe.
	. "$SCRATCH/invoke-capture" "$fixture_setup" "$fixture_prerequisites" "$guard_start" "$guard_end"
	[[ $(cat "$SCRATCH/guard.log") == 'guardrail reached' ]] || fail 'capture altered guard output'
	if [[ $PROBE_MODE == complete ]]; then
		[[ $(cat "$PROBE_TRACE/activation") == development ]] || fail 'capture missed activation'
		[[ $(find "$PROBE_TRACE/run.log.capture" -name ready.0 -perm 0600) == "$PROBE_TRACE/run.log.capture/ready.0" ]] ||
			fail 'completed capture is missing or exposed'
	else
		[[ -z $(find "$PROBE_TRACE" -name 'ready.*') ]] || fail 'published incomplete capture'
	fi
	if [[ $PROBE_MODE == complete || $PROBE_MODE == slow-green ]]; then
		field classification both-green
		field exit-status 0
	else
		field classification local-red-ci-green
		field exit-status 7
	fi
	if [[ $PROBE_MODE == job-control ]]; then
		[[ ! -f $PROBE_TRACE/pid ]] || fail 'capture escaped the phase group'
	elif kill -0 "$(cat "$PROBE_TRACE/pid")" 2>/dev/null; then
		fail 'probe survived its phase'
	fi
done

# An activation may use the same names as the project's incoming environment.
project_dir="$SCRATCH/project captures"
mkdir "$project_dir"
printf 'project diagnostic\n' >"$project_dir/diagnostic"
printf 'project partial\n' >"$project_dir/partial"
export PROJECT_CAPTURE_DIR="$project_dir" PROJECT_CAPTURE_DETECTOR="$SCRATCH/project-detector"
printf '%s\n' '#!/bin/sh' 'echo invoked > "$PROJECT_CAPTURE_DIR/unexpected-detector"' >"$PROJECT_CAPTURE_DETECTOR"
chmod +x "$PROJECT_CAPTURE_DETECTOR"
export CAPTURE_DIR=project-before CAPTURE_DETECTOR=project-tool-before
export capture_recipe=original-recipe capture_format=original-format
export capture_dir=original-directory detector=original-detector
sentinels='test "$capture_recipe" = original-recipe
test "$capture_format" = original-format
test "$capture_dir" = original-directory
test "$detector" = original-detector'
incoming='test "$CAPTURE_DIR" = project-before && test "$CAPTURE_DETECTOR" = project-tool-before'
fixture_setup="$sentinels
$incoming
$install"
fixture_prerequisites="$sentinels
$incoming"
guard_start="$activate
"'export CAPTURE_DIR="$PROJECT_CAPTURE_DIR" CAPTURE_DETECTOR="$PROJECT_CAPTURE_DETECTOR"
set -- project-argument'
for capture_case in complete unavailable; do
	PROBE_TRACE=$(mktemp -d "$SCRATCH/owner's private capture.XXXXXX")
	private_log="$PROBE_TRACE/run.log"
	PROBE_MODE=complete
	guard_end="$sentinels
"'test "$CAPTURE_DIR" = "$PROJECT_CAPTURE_DIR"
test "$CAPTURE_DETECTOR" = "$PROJECT_CAPTURE_DETECTOR"
test "$1" = project-argument'
	if [[ $capture_case == complete ]]; then
		guard_end="$guard_end
"'while [[ ! -f $PROBE_TRACE/run.log.capture/ready.0 ]]; do sleep 0.05; done'
	else
		chmod -x "$fixture_detector"
	fi
	guard_end="$guard_end
"'printf "project environment intact\n"'
	# shellcheck disable=SC1091 # Run the published substitution in the calling shell.
	. "$SCRATCH/invoke-capture" "$fixture_setup" "$fixture_prerequisites" "$guard_start" "$guard_end"
	field classification both-green
	[[ $(cat "$SCRATCH/guard.log") == 'project environment intact' ]] || fail 'guardrail environment changed'
	if [[ $capture_case == complete ]]; then
		[[ $(cat "$PROBE_TRACE/activation") == development ]] || fail 'incorrect capture detector'
	else
		[[ ! -e $private_log.capture ]] || fail 'unavailable detector created a capture'
	fi
done
[[ $(cat "$project_dir/diagnostic") == 'project diagnostic' ]] || fail 'project diagnostic changed'
[[ $(cat "$project_dir/partial") == 'project partial' ]] || fail 'project partial changed'
[[ ! -e $project_dir/unexpected-detector ]] || fail 'ran project detector'
[[ ! -e $project_dir/ready.0 ]] || fail 'published to project directory'
unset capture_recipe capture_format capture_dir detector
unset CAPTURE_DIR CAPTURE_DETECTOR

observe green : "$activate
$check_profile" "$activate
echo guard-started"
field local 'not-run (prerequisites failed)'
field classification unknown
[[ ! -s $SCRATCH/guard.log ]] || fail 'guardrail ran after activation failed'

for pair in 'green 0 both-green' 'red 1 both-red' 'green 124 local-red-ci-green' \
	'red 0 local-green-ci-red' 'unknown 0 unknown'; do
	read -r ci rc classification <<<"$pair"
	observe "$ci" "$setup" "$prereq" "$guard; exit $rc"
	field classification "$classification"
	field ci "$ci"
	field exit-status "$rc"
	field base-sha "$sha"
	field timeout-seconds 3
	grep -Eq '^duration-seconds: [0-9]+$' "$SCRATCH/result" || fail 'missing elapsed time'
	[[ $(sed -n '1,3p' "$TRACE") == "$(printf 'setup\nprerequisites\n%s' "$sha")" ]] ||
		fail 'unexpected setup/check/command order or base SHA'
	[[ $(sed -n '4p' "$TRACE") == "$parent/"* ]] || fail 'unexpected checkout substrate'
	[[ $(sed -n '5,$p' "$TRACE") == guard ]] || fail 'expected exactly one full run'
done
COST=unknown observe green 'exit 3' "$prereq" "$guard"
field local 'not-run (setup failed)'
field timeout-seconds 1800
field exit-status unknown
field duration-seconds unknown
field classification unknown
[[ ! -s $TRACE ]] || fail 'guardrail started after setup failure'
observe green "$setup" 'exit 4' "$guard"
field local 'not-run (prerequisites failed)'
field classification unknown
[[ $(cat "$TRACE") == setup ]] || fail 'guardrail started after prerequisite failure'
observe green "$setup" "$prereq" 'echo "$$" > "$TRACE"; exec sleep 20'
field local timed-out
field classification unknown
field exit-status unknown
if kill -0 "$(cat "$TRACE")" 2>/dev/null; then fail 'timed-out guardrail survived'; fi
observe green 'echo changed > tracked' ":" "$guard"
field local 'not-run (setup changed tracked inputs)'
field classification unknown
cat >"$SCRATCH/short-deadline" <<'STUB'
read() {
	if [[ $# == 3 && $1 == -r && $2 == -t && $3 == 1800 ]]; then
		builtin read -r -t 1
	else
		builtin read "$@"
	fi
}
STUB
BASH_ENV="$SCRATCH/short-deadline" observe green 'sleep 20' "$prereq" "$guard"
field local 'not-run (setup timed out)'
field duration-seconds unknown
BASH_ENV="$SCRATCH/short-deadline" observe green "$setup" 'sleep 20' "$guard"
field local 'not-run (prerequisites timed out)'
field exit-status unknown
# The outer container is private; Git and the consumer observe the caller's file modes.
(
	umask 022
	observe green 'touch setup-output' : 'touch guarded; test -z "$(find .. -maxdepth 0 ! -perm 0700)"; test "$(find tracked setup-output guarded -perm 0644 | wc -l)" -eq 3'
	field classification both-green
)
observe green 'sleep 0.55' : 'sleep 2.85'
field classification both-green
observe green 'sleep 4; echo "3 tests failed"' : 'exit 1'
field classification local-red-ci-green
[[ ! -s $SCRATCH/guard.log ]] || fail 'setup tally leaked into guardrail log'
observe green : : 'echo "3 tests failed"; exit 1'
[[ $(cat "$SCRATCH/guard.log") == '3 tests failed' ]] || fail 'guardrail tally unavailable'
mkdir "$SCRATCH/hooks"
printf '#!/bin/sh\nexit 1\n' >"$SCRATCH/hooks/post-checkout"
chmod +x "$SCRATCH/hooks/post-checkout"
git config core.hooksPath "$SCRATCH/hooks"
observe green : : :
field local 'not-run (cannot create worktree)'
git config --unset core.hooksPath
if "$helper" "$sha" "$parent" '1+2' green : : : 2>"$SCRATCH/error" 3>"$SCRATCH/guard.log"; then
	fail 'accepted invalid cost'
fi
grep -Fq 'supply rounded positive cost seconds or unknown' "$SCRATCH/error" ||
	fail 'cost-specific validation was not reached'
if "$helper" "$sha" "$parent" 1 pending : : : 2>"$SCRATCH/error" 3>"$SCRATCH/guard.log"; then
	fail 'accepted unvalidated CI'
fi
grep -Fq 'supply CI green, red or unknown' "$SCRATCH/error" || fail 'CI validation was not reached'
"$helper" "$sha" "$PWD" 1 green : : : >"$SCRATCH/result" 3>"$SCRATCH/guard.log"
field local 'not-run (worktree parent inside source checkout)'
