#!/usr/bin/env bash
set -euo pipefail

ROOT=$(cd "$(dirname "$0")/../../.." && pwd)
# shellcheck source=scripts/test-fixture-helpers.sh
source "$ROOT/scripts/test-fixture-helpers.sh"
fixture_init install-pandoc-test

# Resolve before creating stubs so the real probe cannot silently test its own fake.
native_apt_cache=$(type -P apt-cache) || native_apt_cache=
if [[ ${GITHUB_ACTIONS:-} == true && ${RUNNER_OS:-} == Linux &&
	-z $native_apt_cache ]]; then
	fail 'hosted Ubuntu verification requires native apt-cache'
fi
if [[ -n $native_apt_cache ]]; then
	[[ $native_apt_cache == /* ]] || fail 'native apt-cache path must be absolute'
	mkdir "$SCRATCH/lists" "$SCRATCH/sources.list.d" "$SCRATCH/apt.conf.d" \
		"$SCRATCH/preferences.d"
	: >"$SCRATCH/status"
	: >"$SCRATCH/sources.list"
	: >"$SCRATCH/apt.conf"
	config_root=${SCRATCH//\\/\\\\}
	config_root=${config_root//\"/\\\"}
	# A workstation's default release cannot exist in this deliberately empty cache.
	# Dir::Etc must be set in the initial file, before apt loads config fragments.
	{
		printf 'Dir::Etc "%s";\n' "$config_root"
		printf '%s\n' 'Dir::Etc::parts "apt.conf.d";' 'Dir::Etc::main "apt.conf";' \
			'APT::Default-Release "adept-fixture-no-index";'
	} >"$SCRATCH/apt-initial.conf"
	probe_status=0
	APT_CONFIG="$SCRATCH/apt-initial.conf" LC_ALL=C "$native_apt_cache" \
		-o APT::Default-Release= \
		-o "Dir::Etc::sourcelist=$SCRATCH/sources.list" \
		-o "Dir::Etc::sourceparts=$SCRATCH/sources.list.d" \
		-o "Dir::State::status=$SCRATCH/status" \
		-o "Dir::State::lists=$SCRATCH/lists" \
		-o "Dir::Cache::pkgcache=$SCRATCH/pkgcache" \
		-o "Dir::Cache::srcpkgcache=$SCRATCH/srcpkgcache" \
		policy pandoc >"$SCRATCH/policy.out" 2>"$SCRATCH/policy.err" || probe_status=$?
	[[ $probe_status -eq 0 ]] || fail "native empty-index policy exited $probe_status"
	[[ ! -s $SCRATCH/policy.out ]] || fail 'native empty-index policy unexpectedly has output'
	[[ ! -s $SCRATCH/policy.err ]] || fail 'native empty-index policy emitted a diagnostic'
	printf 'ok   native apt-cache empty-index policy: exit 0, empty stdout/stderr\n'
else
	printf 'skip native apt-cache probe: tool absent; deterministic cases still run\n'
fi

# Execute the production block, so a change to the workflow is what the cases observe.
extract_install() {
	awk '
install && /^      - / { exit }
/^      - name: Install pandoc$/ { install = 1; next }
install && /^        run: \|[-+]?$/ { body = 1; next }
body && /^          / { print substr($0, 11); next }
body && /^[[:space:]]*$/ { print ""; next }
body { exit }
' "$1"
}

extract_install "$ROOT/.github/workflows/pages.yml" >"$SCRATCH/install.sh"
[[ -s $SCRATCH/install.sh ]] || fail 'Install pandoc run block was not found'

for chomp in '|-' '|+'; do
	awk -v chomp="$chomp" '
/^      - name: Install pandoc$/ { install = 1 }
install && /^        run: / { sub(/\|$/, chomp); install = 0 }
{ print }
' "$ROOT/.github/workflows/pages.yml" >"$SCRATCH/chomp.yml"
	extract_install "$SCRATCH/chomp.yml" >"$SCRATCH/chomp.sh"
	cmp -s "$SCRATCH/install.sh" "$SCRATCH/chomp.sh" ||
		fail "literal chomping indicator $chomp changed the extracted step"
done

cat >"$SCRATCH/unsupported.yml" <<'WORKFLOW'
      - name: Install pandoc
        run: >
          exit 71
      - name: Build the site
        run: |
          exit 72
WORKFLOW
extract_install "$SCRATCH/unsupported.yml" >"$SCRATCH/unsupported.sh"
[[ ! -s $SCRATCH/unsupported.sh ]] || fail 'extractor crossed the named step boundary'
sed 's/Build the site/Install pandoc/' "$SCRATCH/unsupported.yml" >"$SCRATCH/repeated.yml"
extract_install "$SCRATCH/repeated.yml" >"$SCRATCH/repeated.sh"
[[ ! -s $SCRATCH/repeated.sh ]] || fail 'extractor crossed into a repeated step name'

mkdir "$SCRATCH/bin"
cat >"$SCRATCH/bin/sudo" <<'STUB'
#!/usr/bin/env bash
set -euo pipefail
PANDOC_APT_SUDO=1 exec "$@"
STUB
cat >"$SCRATCH/bin/apt-get" <<'STUB'
#!/usr/bin/env bash
set -euo pipefail
[[ ${PANDOC_APT_SUDO:-} == 1 ]] || exit 93
printf 'apt-get %s\n' "$*" >>"$CALLS"
case "$*" in
update)
	printf 'Hit:1 https://packages.microsoft.com/ubuntu/26.04/prod resolute InRelease\n'
	exit "$UPDATE_STATUS"
	;;
'install -y pandoc')
	if [[ $INSTALL_STATUS -ne 0 ]]; then
		printf 'E: Unable to locate package pandoc\n' >&2
	fi
	exit "$INSTALL_STATUS"
	;;
*) exit 90 ;;
esac
STUB
cat >"$SCRATCH/bin/apt-cache" <<'STUB'
#!/usr/bin/env bash
set -euo pipefail
printf 'apt-cache %s\n' "$*" >>"$CALLS"
[[ $* == 'policy pandoc' && ${LC_ALL:-} == C ]] || exit 91
printf '%s' "$POLICY_OUTPUT"
exit "$POLICY_STATUS"
STUB
cat >"$SCRATCH/bin/pandoc" <<'STUB'
#!/usr/bin/env bash
set -euo pipefail
printf 'pandoc %s\n' "$*" >>"$CALLS"
[[ $* == --version ]] || exit 92
printf 'pandoc fixture\n'
exit "$PANDOC_STATUS"
STUB
chmod +x "$SCRATCH/bin/"*

run_case() {
	CASE_NAME=$1
	: >"$SCRATCH/calls"
	RUN_STATUS=0
	RUN_OUTPUT=$(PATH="$SCRATCH/bin:$PATH" CALLS="$SCRATCH/calls" PANDOC_APT_SUDO=0 \
		POLICY_OUTPUT="${CASE_POLICY:-}" POLICY_STATUS="${CASE_QUERY_STATUS:-0}" \
		UPDATE_STATUS="${CASE_UPDATE_STATUS:-0}" INSTALL_STATUS="${CASE_INSTALL_STATUS:-0}" \
		PANDOC_STATUS="${CASE_PANDOC_STATUS:-0}" \
		bash -e "$SCRATCH/install.sh" 2>&1) || RUN_STATUS=$?
}

assert_status() {
	[[ $RUN_STATUS -eq $1 ]] ||
		fail "$CASE_NAME: expected exit $1, got $RUN_STATUS: $RUN_OUTPUT"
}

assert_calls() {
	printf '%s\n' "$@" >"$SCRATCH/expected"
	cmp -s "$SCRATCH/expected" "$SCRATCH/calls" ||
		fail "$CASE_NAME: unexpected command order: $(cat "$SCRATCH/calls")"
}

assert_missing_candidate() {
	case $RUN_OUTPUT in
	*'::error::'*'pandoc'*'Ubuntu'*'sources'*'indexes'*) ;;
	*) fail "$CASE_NAME: missing actionable Ubuntu sources/indexes diagnostic: $RUN_OUTPUT" ;;
	esac
	case $RUN_OUTPUT in
	*'E: Unable to locate package pandoc'*) ;;
	*) fail "$CASE_NAME: native install diagnostic was lost: $RUN_OUTPUT" ;;
	esac
}

# Empty output is what the isolated real apt-cache produces with no package indexes.
CASE_INSTALL_STATUS=100 run_case empty-policy
assert_status 100
assert_missing_candidate
assert_calls 'apt-get update' 'apt-cache policy pandoc' 'apt-get install -y pandoc'

CASE_POLICY=$'pandoc:\n  Installed: (none)\n  Candidate: (none)\n  Version table:\n' \
	CASE_INSTALL_STATUS=100 run_case no-candidate
assert_status 100
assert_missing_candidate
assert_calls 'apt-get update' 'apt-cache policy pandoc' 'apt-get install -y pandoc'

available=$'pandoc:\n  Installed: (none)\n  Candidate: 3.1.3+ds-2\n  Version table:\n'
CASE_POLICY=$available run_case available
assert_status 0
assert_calls 'apt-get update' 'apt-cache policy pandoc' 'apt-get install -y pandoc' \
	'pandoc --version'
case $RUN_OUTPUT in
*'::error::'*) fail "available: false missing-candidate diagnostic: $RUN_OUTPUT" ;;
esac

CASE_UPDATE_STATUS=41 run_case update-failed
assert_status 41
assert_calls 'apt-get update'

CASE_QUERY_STATUS=42 run_case query-failed
assert_status 42
assert_calls 'apt-get update' 'apt-cache policy pandoc'

CASE_POLICY=$available CASE_INSTALL_STATUS=43 run_case install-failed
assert_status 43
assert_calls 'apt-get update' 'apt-cache policy pandoc' 'apt-get install -y pandoc'

CASE_POLICY=$available CASE_PANDOC_STATUS=44 run_case executable-failed
assert_status 44
assert_calls 'apt-get update' 'apt-cache policy pandoc' 'apt-get install -y pandoc' \
	'pandoc --version'

printf 'install-pandoc-test: 7 deterministic cases passed\n'
