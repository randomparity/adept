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
git add tracked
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
	"$helper" "$sha" "$parent" "${COST:-1}" "$1" "$2" "$3" "$4" >"$SCRATCH/result"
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
observe green 'sleep 20' "$prereq" "$guard"
field local 'not-run (setup timed out)'
field duration-seconds unknown
observe green "$setup" 'sleep 20' "$guard"
field local 'not-run (prerequisites timed out)'
field exit-status unknown
if "$helper" "$sha" "$parent" '1+2' green : : :; then fail 'accepted invalid cost'; fi
if "$helper" "$sha" "$parent" 1 pending : : :; then fail 'accepted unvalidated CI'; fi
"$helper" "$sha" "$PWD" 1 green : : : >"$SCRATCH/result"
field local 'not-run (worktree parent inside source checkout)'
