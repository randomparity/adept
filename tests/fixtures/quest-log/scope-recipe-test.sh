#!/usr/bin/env bash
# shellcheck disable=SC2016 # Backticks in the comment bodies are literal Markdown.
# shellcheck disable=SC2329 # The extracted recipe calls the gh stub.
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/../../.." && pwd -P)
# shellcheck source=SCRIPTDIR/../../../scripts/test-fixture-helpers.sh
. "$ROOT/scripts/test-fixture-helpers.sh"
fixture_init scope-recipe

# Run the shipped recipe, found by its fence name, so that an edit to it is what gets tested.
awk '
  $0 == "```bash name=read-scope" { code = 1; next }
  code && $0 == "```" { closed = 1; exit }
  code
  END { exit !closed }
' "$ROOT/skills/quest-log/SKILL.md" >"$SCRATCH/read-scope.sh" ||
	fail 'no closed read-scope fence in skills/quest-log/SKILL.md'
# shellcheck source=/dev/null
. "$SCRATCH/read-scope.sh"
declare -F read_scope >/dev/null || fail 'the read-scope fence does not define read_scope'

# Every page arrives only with both pagination flags; otherwise only the first one does.
read_fails=0
gh() {
	[[ $1 == api && $2 == 'repos/owner/repo/issues/7/comments?per_page=100' ]] ||
		fail "unexpected gh call: $*"
	((! read_fails)) || return 1
	if [[ " $* " == *' --paginate '* && " $* " == *' --slurp '* ]]; then
		cat "$SCRATCH/pages"
	else
		jq '.[:1]' "$SCRATCH/pages"
	fi
}
comment() { # url login body
	jq -n --arg url "$1" --arg login "$2" --arg body "$3" \
		'{html_url: $url, created_at: "2026-01-01T00:00:00Z", user: {login: $login}, body: $body}'
}
page() { printf '%s\n' "$@" | jq -s .; }
block() { # identity-field
	printf '<!-- WORK:SCOPE -->\n- **scope identity:** %s\n<!-- SCOPE:COMPLETE -->' "$1"
}
failures=0
check() { # case expected-url-or-null page...
	local name=$1 want=$2 got
	shift 2
	printf '%s\n' "$@" | jq -s . >"$SCRATCH/pages"
	got=$(read_scope owner/repo 7 q7-aaaa0000 claimer | jq -r '.url // "null"') || got='failed read'
	[[ $got == "$want" ]] && return
	printf '%s: %s: want %s, got %s\n' "$FIXTURE_LABEL" "$name" "$want" "$got" >&2
	failures=$((failures + 1))
}

body=$(block 'issue 7, annotation token `q7-aaaa0000`')
other=$(block 'issue 7, annotation token `q7-bbbb1111`')
genuine=$(comment genuine claimer "$body")

check 'later copy by another login' genuine "$(page "$genuine" "$(comment copy outsider "$body")")"
check 'later block with another token' genuine "$(page "$genuine" "$(comment b claimer "$other")")"
check 'only a copy' null "$(page "$(comment copy outsider "$body")")"
check 'later incomplete block' genuine \
	"$(page "$genuine" "$(comment b claimer "${body%$'\n'*}")")"
check 'latest across pages' second "$(page "$genuine")" "$(page "$(comment second claimer "$body")")"
check 'no comments' null '[]'
check 'login in another case' upper "$(page "$(comment upper CLAIMER "$body")")"
check 'later quoted block' genuine \
	"$(page "$genuine" "$(comment quote claimer $'Quoted:\n```\n'"$body"$'\n```')")"
check 'token outside the identity field' null \
	"$(page "$(comment b claimer "${other/'<!-- SCOPE'/$'- replaces q7-aaaa0000\n<!-- SCOPE'}")")"
check 'wrapped identity field' wrapped \
	"$(page "$(comment wrapped claimer "$(block $'issue 7,\n  token `q7-aaaa0000`')")")"
check 'longer token' null "$(page "$(comment b claimer "$(block 'token `q7-aaaa0000ff`')")")"
check 'CRLF body' crlf "$(page "$(comment crlf claimer "${body//$'\n'/$'\r\n'}")")"

read_fails=1
if out=$(read_scope owner/repo 7 q7-aaaa0000 claimer) || [[ -n $out ]]; then
	printf '%s: failed read: want a nonzero exit and no output, got %s\n' "$FIXTURE_LABEL" "$out" >&2
	failures=$((failures + 1))
fi
((! failures)) || fail "$failures case(s) failed"
