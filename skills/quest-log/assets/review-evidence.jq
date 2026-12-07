def quest_summary:
  split("\n") | map(select(. != "")) as $lines |
  ["verdict","exit","findings","iterations","security","delivered-head-sha",
   "reviewed-head-sha","forge-evidence","delivery-evidence","publication","scope-token"] as $keys |
  if ($lines | all(test("^[a-z-]+: [^\\r]+$"))) then .
  else error("malformed review summary line") end |
  ($lines | map(capture("^(?<key>[a-z-]+): (?<value>[^\\r]+)$"))) as $pairs |
  if ($pairs | map(.key)) != $keys then error("invalid review summary fields") else
  ($pairs | from_entries) |
  select(.verdict | IN("approve","needs-attention")) |
  select(.exit | IN("none","blocked-at-budget")) |
  select(.findings | test("^(0|[1-9][0-9]*)$")) |
  select(.iterations | test("^[1-9][0-9]*$")) |
  select(.security | IN("approve","needs-attention","not triggered")) |
  select(.["delivered-head-sha"] | test("^[0-9a-f]{40}$")) |
  select(.["reviewed-head-sha"] == .["delivered-head-sha"]) |
  select(.["forge-evidence"] == "complete" and .["delivery-evidence"] == "complete") |
  select(.publication == "publish-forge-review-v1") |
  select(.["scope-token"] | test("^q[1-9][0-9]*-[0-9a-f]{8}$")) end;
def whole($line): split("\n") | map(select(. == $line)) | length;
def quest_comment:
  if type != "object" or (.user|type) != "object" or (.id|type) != "number" then false
  else .id>0 and .id==(.id|floor) and (.body|type)=="string" and
       (.user.login|type)=="string" end;
def quest_comments:
  if type != "array" or length == 0 then error("incomplete review collection")
  elif (all(type == "array") | not) then error("malformed review pages")
  elif (all(all(quest_comment)) | not) then error("malformed review collection")
  else add end |
  if length >= 500 then error("incomplete review collection") else . end;
def quest_body:
  select(whole("<!-- WORK:REVIEW -->") == 1 and
                 whole("<!-- REVIEW:COMPLETE -->") == 1 and
                 (contains("\r") | not) and ((explode | index(0)) == null)) |
  (. | split("\n## Forge whole-branch review\n")[1]) as $section |
  select($section | sub("\n+$";"") | split("\n") | .[-1]=="<!-- REVIEW:COMPLETE -->") |
  ($section | split("\n## Review exit payloads\n")[0] | split("\n") |
    map(select(.!="" and .!="<!-- REVIEW:COMPLETE -->"))) as $forge |
  select($forge | length>0 and all(startswith("    ")) and any(test("^    .*\\S"))) |
  (. | split("\n## Forge whole-branch review\n") |
    select(length == 2) | .[0] | split("\n") | select(.[0]=="<!-- WORK:REVIEW -->") |
    .[1:] | join("\n") | quest_summary);
def quest_review($repo; $pr; $token):
  quest_comments |
  if all(.[]; (.html_url|type)=="string") then . else error("missing comment URL") end |
  map(select(.body | (whole("<!-- WORK:REVIEW -->") > 0) and
                            (whole("<!-- REVIEW:COMPLETE -->") > 0))) | last |
  if . == null then error("missing review") else . end |
  . as $comment |
  (.body | quest_body) as $summary |
  select($summary["scope-token"] == $token) |
  select((.html_url|ascii_downcase) ==
    ("https://github.com/"+($repo|ascii_downcase)+"/pull/"+$pr+"#issuecomment-"+(.id|tostring))) |
  {url:$comment.html_url, author:$comment.user.login, head:$summary["reviewed-head-sha"]};
def issue_in_repo($repo):
  (((.repository.owner.login // "") + "/" + (.repository.name // "")) | ascii_downcase)
    == ($repo | ascii_downcase);
def refs_trailers:
  [(.body // "") | split("\n")[] | rtrimstr("\r")
   | select(test("^Refs #[1-9][0-9]*$")) | ltrimstr("Refs #") | tonumber] | unique;
def pr_issue_binding($issue; $repo):
  if (.closingIssuesReferences | length) > 0 then
    if any(.closingIssuesReferences[]; .number == $issue and issue_in_repo($repo))
    then "closes" else "none" end
  elif refs_trailers == [$issue] then "refs"
  else "none" end;
