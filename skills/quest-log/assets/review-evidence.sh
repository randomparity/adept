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

review_evidence_comments() { # repo issue-or-PR; at most five pages within one 120s budget
	local repo=$1 number=$2 page=1 read_budget=120 collection_started=$SECONDS
	local collection_count=0 collection_remaining request_bound raw next page_count
	# shellcheck disable=SC2154 # Each caller provides its unique private scratch directory.
	local pages="$evidence_directory/review-pages" page_body="$evidence_directory/review-page"
	local combined="$evidence_directory/review-pages-next"
	printf '[]\n' >"$pages" || evidence_fault 'cannot initialize bounded comment capture'
	chmod 600 "$pages" || evidence_fault 'cannot secure comment capture'
	while [ "$page" -le 5 ]; do
		collection_remaining=$((read_budget - SECONDS + collection_started))
		[ "$collection_remaining" -gt 0 ] || evidence_fault 'comment collection deadline exhausted'
		request_bound=$collection_remaining
		[ "$request_bound" -le 30 ] || request_bound=30
		evidence_read "$request_bound" api --hostname github.com --include \
			"repos/$repo/issues/$number/comments?per_page=100&page=$page"
		# shellcheck disable=SC2154 # evidence_read owns and sets its completed response capture.
		raw=$evidence_capture
		awk 'NR==1 {sub(/\r$/,""); ok=($0~/^HTTP\/[0-9.]+ 200( |$)/)}
		 !body {sub(/\r$/,""); if($0=="") body=1; next} {print}
		 END {if(!ok || !body) exit 1}' <"$raw" >"$page_body" ||
			evidence_fault 'comment HTTP response is incomplete or malformed'
		chmod 600 "$page_body" || evidence_fault 'cannot secure comment page'
		jq -e -L "$EVIDENCE_ASSETS_DIR" 'include "review-evidence";
		 if type=="array" then length<=100 and all(quest_comment) else false end' \
			"$page_body" >/dev/null || evidence_fault 'comment page is malformed'
		next=$(awk '{sub(/\r$/,""); if($0=="") exit
		 if(tolower($0)~/^link:/ && tolower($0)~/;[[:space:]]*rel="next"/) more=1}
		 END {print more+0}' <"$raw") || evidence_fault 'cannot read comment pagination'
		page_count=$(jq length "$page_body") || evidence_fault 'cannot count comment page'
		collection_count=$((collection_count + page_count))
		[ "$collection_count" -lt 500 ] || evidence_fail 'comment evidence reaches its 500-record cap'
		jq -s '.[0] + [.[1]]' "$pages" "$page_body" >"$combined" ||
			evidence_fault 'cannot aggregate comment pages'
		chmod 600 "$combined" || evidence_fault 'cannot secure aggregated comments'
		cat "$combined" >"$pages" || evidence_fault 'cannot retain comment pages'
		if [ "$next" -eq 0 ] && [ "$page_count" -lt 100 ]; then
			evidence_capture=$pages
			return 0
		fi
		[ "$page" -lt 5 ] || evidence_fail 'comment evidence exceeds its five-page cap'
		page=$((page + 1))
	done
}

review_evidence_check() { # repo PR token covered-head expected-author
	local repo=$1 pr=$2 token=$3 covered=$4 expected=$5 parsed
	review_evidence_comments "$repo" "$pr"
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
		 ([$l[]|select(startswith("review-comment-url:"))]==["review-comment-url: "+$url]) and
		 ([$l[]|select(startswith("scope-token:"))]==["scope-token: "+$token]))|.user.login' \
		"$comments") || evidence_fail 'original authorized review-bound handshake missing'
	review_evidence_trust "$author" "$expected"
}

review_evidence_physical_objects() {
	export GIT_NO_REPLACE_OBJECTS=1
	local substitution path
	for substitution in info/grafts shallow; do
		path=$(git rev-parse --git-path "$substitution") || evidence_fault 'cannot inspect local history metadata'
		[ ! -s "$path" ] ||
			evidence_fail "local $substitution prevents physical lineage proof; use complete history without grafts"
	done
}

review_evidence_clean_merge() { # recorded parents and candidate; proof failure holds
	local from=$1 base=$2 candidate=$3 expected_tree actual_tree
	review_evidence_physical_objects
	evidence_command 30 git merge-tree --write-tree "$from" "$base"
	expected_tree=$(cat "$evidence_capture") || evidence_fault 'cannot read clean merge proof'
	[[ $expected_tree =~ ^[0-9a-f]{40}$ ]] ||
		evidence_fail 'clean merge proof unavailable; require fresh review or Git merge-tree --write-tree'
	actual_tree=$(git rev-parse "$candidate^{tree}") || evidence_fault 'candidate merge tree unavailable'
	[ "$actual_tree" = "$expected_tree" ] || evidence_fail 'authored merge tree needs fresh review'
}

review_evidence_lineage() { # checked context packet; git objects must be present
	local packet=$1 link from base to parents
	review_evidence_physical_objects
	# shellcheck disable=SC2154 # Both callers provide their private scratch directory.
	jq -c '.state.lineage[]' "$packet" >"$evidence_directory/review-links" ||
		evidence_fault 'cannot read review lineage'
	while IFS= read -r link; do
		from=$(jq -r .from <<<"$link") base=$(jq -r .base <<<"$link") to=$(jq -r .to <<<"$link")
		parents=$(git rev-list --parents -n 1 "$to") || evidence_fault 'review lineage object unavailable'
		[ "$parents" = "$to $from $base" ] ||
			evidence_fail 'review inheritance requires an exact base-only two-parent merge'
		review_evidence_clean_merge "$from" "$base" "$to"
	done <"$evidence_directory/review-links"
}
