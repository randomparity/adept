def refresh_context:
def keys_are($ks): type=="object" and (keys==($ks|sort));
	def sha: type=="string" and test("^[0-9a-f]{40}$");
	def text: type=="string" and length>0;
	def path: text and (startswith("/")|not) and (split("/")|all(.!="" and .!="." and .!="..")) and (startswith("-")|not);
	def argv: type=="array" and length>0 and all(text);
	def semver: type=="string" and test("^(0|[1-9][0-9]{0,8})\\.(0|[1-9][0-9]{0,8})\\.(0|[1-9][0-9]{0,8})$");
	keys_are(["format","repo","issue","pr","branch","base","worktree","approved_head","authority","assignments","merge_method","regenerate","generated_paths","verification","deadline_seconds","state"])
	and .format=="refresh-merge-v1"
	and (.repo|type=="string" and test("^[A-Za-z0-9_][A-Za-z0-9_.-]*/[A-Za-z0-9_][A-Za-z0-9_.-]*$"))
	and ([.issue,.pr]|all(type=="number" and .==floor and .>0 and .<=2147483647))
	and ([.branch,.base,.worktree]|all(text)) and (.approved_head|sha)
	and (.authority|keys_are(["role","merge_grant","ownership","scope_check","assignment_check"]) and (.role=="campaign-root" or .role=="direct-human") and all(.[];text))
	and (.merge_method=="merge" or .merge_method=="rebase")
	and (.regenerate|type=="array" and length<=20 and all(argv))
	and (.generated_paths|type=="array" and length<=500 and all(path) and length==(unique|length))
	and (.verification|keys_are(["mode","argv","hook_path","hook_blob"]) and
	 (if .mode=="command" then (.argv|argv) and .hook_path=="" and .hook_blob==""
	 elif .mode=="push-hook" then .argv==[] and (.hook_path|text) and (.hook_blob|sha) else false end))
	and (.deadline_seconds|type=="number" and .==floor and .>0 and .<=86400)
	and (.assignments|keys_are(["numbered","versions"]) and
	 (.numbered|type=="array" and length<=100 and all(keys_are(["path","value","directory","separator","suffix"]) and (.path|path) and (.directory|path) and (.value|type=="string" and test("^[0-9]{1,18}$")) and (.separator=="-" or .separator=="_") and (.suffix|type=="string" and test("^\\.[A-Za-z0-9]+$")))) and
	 (.versions|type=="array" and length<=100 and all(keys_are(["path","value"]) and (.path|path) and (.value|semver))))
	and (.state|keys_are(["phase","head","failures","observations","lineage","handshake_url"]) and
	 (.phase|IN("ready","refresh-pending","push-pending","pushed","derive-pending","approved","merge-pending","merged")) and (.head|sha) and
	 (.failures|type=="array" and length<=3 and all(sha) and length==(unique|length)) and
	 (.observations|type=="array" and length<=500 and all(keys_are(["head","base","exit"]) and (.head|sha) and (.base|sha) and (.exit|type=="number" and .==floor and .>=0 and .<=255))) and
	 (.lineage|type=="array" and length<=2 and all(keys_are(["from","base","to"]) and ([.from,.base,.to]|all(sha)))) and
	 (.handshake_url|type=="string"))
	and ([..|strings]|all(test("[\\x00-\\x1f\\x7f]")|not))
	and (.state as $s|($s.failures|sort)==([$s.observations[]|select(.exit==1)|.head]|unique))
	and ((reduce .state.lineage[] as $link ({head:.approved_head,ok:true}; .ok=(.ok and .head==$link.from) | .head=$link.to)) as $chain|$chain.ok and $chain.head==.state.head)
	and (.state as $s|all($s.lineage[];.from as $h|$s.failures|index($h)!=null))
	and (.state as $s|all($s.lineage[];. as $l|any($s.observations[];.head==$l.from and .base==$l.base and .exit==1)));
