#!/usr/bin/env bash
# Shared validation; callers own bounded reads, scratch storage and error routing.
set -euo pipefail
EVIDENCE_ASSETS_DIR=$(CDPATH='' cd -P -- "${BASH_SOURCE[0]%/*}" && pwd)

review_evidence_trust() { # author expected-PR-author
	local author=$1 expected=$2 encoded
	[[ $author =~ ^[A-Za-z0-9][A-Za-z0-9-]*(\[bot\])?$ ]] ||
		evidence_fail 'review evidence author is malformed'
	[ "$author" != "$expected" ] || return 0
	encoded=$(jq -nr --arg author "$author" '$author|@uri') || evidence_fault 'cannot encode evidence author'
	evidence_read 30 api --hostname github.com "repos/$repo/collaborators/$encoded/permission"
	# shellcheck disable=SC2154 # evidence_read sets its caller-owned capture before this read.
	jq -e '.permission|IN("admin","maintain","write")' "$evidence_capture" >/dev/null ||
		evidence_fail 'review evidence author lacks authority'
}

review_evidence_check() { # repo PR token covered-head expected-author
	local repo=$1 pr=$2 token=$3 covered=$4 expected=$5 parsed
	evidence_read 120 api --hostname github.com "repos/$repo/issues/$pr/comments?per_page=100" --paginate --slurp
	parsed=$(jq -er -L "$EVIDENCE_ASSETS_DIR" --arg repo "$repo" --arg pr "$pr" --arg token "$token" \
		'include "review-evidence"; quest_review($repo;$pr;$token)' "$evidence_capture") ||
		evidence_fail 'required public review evidence is missing, malformed or stale'
	[ "$(jq -r .head <<<"$parsed")" = "$covered" ] || evidence_fail 'review does not cover the authored head'
	review_evidence_url=$(jq -r .url <<<"$parsed") || evidence_fault 'cannot read review URL'
	review_evidence_trust "$(jq -r .author <<<"$parsed")" "$expected"
}

review_evidence_original() { # captured issue comments, original head, PR author
	local comments=$1 original=$2 expected=$3 author
	# shellcheck disable=SC2154 # Both callers validate and retain the canonical claim token.
	author=$(jq -er --arg head "$original" --arg pr "$pr" --arg token "$claim_token" \
		--arg url "$review_evidence_url" '
		[.[]|select(.body|split("\n") as $l|
		 ($l|index("<!-- WORK:TRAJECTORY -->"))!=null and
		 ($l|index("<!-- TRAJECTORY:COMPLETE -->"))!=null and
		 ($l|index("MERGE-READY: #"+$pr+" @ "+$head))!=null)]|last|
		 select(.body|split("\n") as $l|
		 ([$l[]|select(startswith("review-comment-url: "))]==["review-comment-url: "+$url]) and
		 ([$l[]|select(startswith("scope-token: "))]==["scope-token: "+$token]))|.user.login' \
		"$comments") || evidence_fail 'original authorized review-bound handshake missing'
	review_evidence_trust "$author" "$expected"
}

review_evidence_lineage() { # checked context packet; git objects must be present
	local packet=$1 link from base to parents
	# shellcheck disable=SC2154 # Both callers provide their private scratch directory.
	jq -c '.state.lineage[]' "$packet" >"$evidence_directory/review-links" ||
		evidence_fault 'cannot read review lineage'
	while IFS= read -r link; do
		from=$(jq -r .from <<<"$link") base=$(jq -r .base <<<"$link") to=$(jq -r .to <<<"$link")
		parents=$(git rev-list --parents -n 1 "$to") || evidence_fault 'review lineage object unavailable'
		[ "$parents" = "$to $from $base" ] ||
			evidence_fail 'review inheritance requires an exact base-only two-parent merge'
	done <"$evidence_directory/review-links"
}
