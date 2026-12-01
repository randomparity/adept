#!/usr/bin/env bash
set -euo pipefail
script_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=SCRIPTDIR/test-fixture-helpers.sh
. "$script_dir/test-fixture-helpers.sh"
fixture_init check-shfmt-version-test
gate=$script_dir/check-shfmt-version.sh
if [[ $- == *h* ]]; then hash -r; fi
real_formatter=$(type -P shfmt)
just_real=$(type -P just)
case $real_formatter in /*) ;; *) real_formatter=$PWD/$real_formatter ;; esac
case $just_real in /*) ;; *) just_real=$PWD/$just_real ;; esac
unset -f shfmt
stub_dir="$SCRATCH/bin with space"
mkdir -p "$stub_dir"
ln -s "$BASH" "$stub_dir/bash"
cat >"$stub_dir/shfmt" <<'STUB'
#!/usr/bin/env bash
set -euo pipefail
printf '%s\n' "$*" >>"$SHFMT_LOG"
printf '%s\n' "$0" >>"$SHFMT_EXEC_LOG"
if [[ -n ${SHFMT_REAL:-} ]]; then
	exec "$SHFMT_REAL" "$@"
fi
printf '%s' "$SHFMT_OUTPUT"
exit "$SHFMT_STATUS"
STUB
chmod +x "$stub_dir/shfmt"
export SHFMT_LOG=$SCRATCH/calls SHFMT_EXEC_LOG=$SCRATCH/executables
export SHFMT_OUTPUT='' SHFMT_STATUS=0 SHFMT_REAL=''
guard_path=$stub_dir
run_guard() {
	RUN_STATUS=0
	RUN_OUTPUT=$(PATH="$guard_path" "$BASH" "$gate" "$@" 2>&1) || RUN_STATUS=$?
}
expect_status() {
	[[ $RUN_STATUS -eq $1 ]] || fail "expected $1, got $RUN_STATUS: $RUN_OUTPUT"
}
for SHFMT_OUTPUT in '3.14.1' 'v3.14.1' $'v3.14.1\n' $'3.14.1\n\n'; do
	run_guard
	expect_status 0
done
for SHFMT_OUTPUT in '' '3.15.0' 'shfmt 3.14.1' $'3.14.1\nextra'; do
	run_guard
	expect_status 1
	[[ $RUN_OUTPUT == *'expected shfmt 3.14.1'* ]] || fail "$RUN_OUTPUT"
done
SHFMT_OUTPUT='3.14.1'
SHFMT_STATUS=42
run_guard
expect_status 1
[[ $RUN_OUTPUT == *'exited 42'* ]] || fail "$RUN_OUTPUT"
SHFMT_STATUS=0
mv "$stub_dir/shfmt" "$stub_dir/disabled"
run_guard
expect_status 1
[[ $RUN_OUTPUT == *'shfmt is missing'* ]] || fail "$RUN_OUTPUT"
mv "$stub_dir/disabled" "$stub_dir/shfmt"
run_guard --help
expect_status 2

missing_bin=$SCRATCH/missing-bin
mkdir -p "$missing_bin"
ln -s "$BASH" "$missing_bin/bash"
approved_cache=$SCRATCH/cached-approved
cp "$stub_dir/shfmt" "$approved_cache"
export SHFMT_HASHED=$SCRATCH/hashed-shfmt SHFMT_CACHED=''
printf '#!/usr/bin/env bash\nprintf "3.15.0\\n"\n' >"$SHFMT_HASHED"
chmod +x "$SHFMT_HASHED"
lookup_startup=$SCRATCH/lookup-startup
for hashing in enabled disabled; do
	cat >"$lookup_startup" <<'STUB'
hash -p "$SHFMT_CACHED" shfmt
STUB
	if [[ $hashing == disabled ]]; then printf 'set +h\n' >>"$lookup_startup"; fi
	guard_path=$missing_bin
	SHFMT_CACHED=$approved_cache BASH_ENV="$lookup_startup" run_guard
	[[ $RUN_STATUS -eq 1 && $RUN_OUTPUT == *'shfmt is missing'* ]] ||
		fail "off-PATH startup hash was admitted ($hashing): $RUN_STATUS $RUN_OUTPUT"
	guard_path=$stub_dir
	SHFMT_CACHED=$SHFMT_HASHED BASH_ENV="$lookup_startup" run_guard
	expect_status 0
done

recipe_root=$SCRATCH/recipe
mkdir -p "$recipe_root/scripts" "$recipe_root/.github/scripts"
cp "$gate" "$recipe_root/scripts/"
cat >"$recipe_root/scripts/list-shell-sources.sh" <<'STUB'
#!/usr/bin/env bash
set -euo pipefail
case $1 in
--tabs) printf 'scripts/tabbed.sh\0' ;;
--two-space) printf '.github/scripts/twospace.sh\0' ;;
*) exit 91 ;;
esac
STUB
chmod +x "$recipe_root/scripts/list-shell-sources.sh"
write_clean_sources() {
	printf '#!/usr/bin/env bash\nif true; then\n\techo ok\nfi\n' \
		>"$recipe_root/scripts/tabbed.sh"
	printf '#!/usr/bin/env bash\nif true; then\n  echo ok\nfi\n' \
		>"$recipe_root/.github/scripts/twospace.sh"
}
recipe_path=$stub_dir:$PATH
run_format_check() {
	: >"$SHFMT_LOG"
	: >"$SHFMT_EXEC_LOG"
	RUN_STATUS=0
	RUN_OUTPUT=$(PATH="$recipe_path" "$just_real" --working-directory "$recipe_root" \
		--justfile "$script_dir/../Justfile" format-check 2>&1) || RUN_STATUS=$?
}
assert_bound_passes() {
	local call_number=0 selected='' executable expected
	expected=$'--version\n-d scripts/tabbed.sh\n-i 2 -d .github/scripts/twospace.sh'
	[[ $(cat "$SHFMT_LOG") == "$expected" ]] || fail 'formatter arguments changed'
	while IFS= read -r executable; do
		selected=${selected:-$executable}
		[[ $executable == "$selected" && $executable == /* ]] ||
			fail "formatter file changed: $executable"
		call_number=$((call_number + 1))
	done <"$SHFMT_EXEC_LOG"
	[[ $call_number -eq 3 ]] || fail 'each call must identify its executable'
}
SHFMT_REAL=$real_formatter
write_clean_sources
run_format_check
expect_status 0
assert_bound_passes

# The startup function is local to the recipe: the child probe cannot see it.
export SHFMT_FILE=$stub_dir/shfmt
startup=$SCRATCH/startup
cat >"$startup" <<'STUB'
unset BASH_ENV
shfmt() { "$SHFMT_FILE" -i 4 "$@"; }
STUB
printf '#!/usr/bin/env bash\nif true; then\n    echo bad\nfi\n' \
	>"$recipe_root/scripts/tabbed.sh"
BASH_ENV="$startup" run_format_check
[[ $RUN_STATUS -eq 1 ]] ||
	fail "recipe-local wrapper hid malformed tabs: expected 1, got $RUN_STATUS"
[[ $RUN_OUTPUT == *'scripts/tabbed.sh'* ]] || fail "$RUN_OUTPUT"
write_clean_sources
BASH_ENV="$startup" run_format_check
expect_status 0
assert_bound_passes

# The second source set must reject malformed indentation too.
printf '#!/usr/bin/env bash\nif true; then\n    echo bad\nfi\n' \
	>"$recipe_root/.github/scripts/twospace.sh"
BASH_ENV="$startup" run_format_check
expect_status 1
assert_bound_passes
[[ $RUN_OUTPUT == *'.github/scripts/twospace.sh'* ]] || fail "$RUN_OUTPUT"
write_clean_sources

# Exported wrappers remain invalid for zero-argument setup checks, while the
# recipe must use the external file directly for its check and both passes.
# shellcheck disable=SC2329 # exported for the guard and recipe child shells
shfmt() { "$SHFMT_FILE" -i 4 "$@"; }
export -f shfmt
run_guard
expect_status 1
[[ $RUN_OUTPUT == *'shell override'* ]] || fail "$RUN_OUTPUT"
run_guard "$stub_dir/shfmt"
expect_status 0
fixture_status=0
printf 'set +h\n' >"$SCRATCH/hashing-disabled"
fixture_output=$(BASH_ENV="$SCRATCH/hashing-disabled" "$script_dir/setup-test.sh" 2>&1) ||
	fixture_status=$?
[[ $fixture_status -eq 0 ]] ||
	fail "setup fixture failed with an override and hashing disabled: $fixture_output"
run_format_check
expect_status 0
assert_bound_passes
recipe_path=$missing_bin
run_format_check
expect_status 1
[[ $RUN_OUTPUT == *'shfmt is missing'* && ! -s $SHFMT_LOG ]] || fail "$RUN_OUTPUT"
unset -f shfmt

# Relative PATH entries need an absolute bound file; stale hashes must not win
# over that PATH search. The directory name also exercises spaces in tool paths.
recipe_path="../bin with space:$PATH"
run_format_check
expect_status 0
assert_bound_passes
recipe_path=$stub_dir:$PATH
cat >"$startup" <<'STUB'
unset BASH_ENV
hash -p "$SHFMT_HASHED" shfmt
STUB
BASH_ENV="$startup" run_format_check
expect_status 0
assert_bound_passes
printf 'unset BASH_ENV\nset +h\n' >"$startup"
BASH_ENV="$startup" run_format_check
[[ $RUN_STATUS -eq 0 ]] || fail "hash-disabled recipe failed: $RUN_OUTPUT"
assert_bound_passes

SHFMT_REAL=''
SHFMT_OUTPUT='3.15.0'
run_format_check
[[ $RUN_STATUS -ne 0 && $(cat "$SHFMT_LOG") == --version ]] || fail "$RUN_OUTPUT"
SHFMT_OUTPUT='3.14.1'
run_guard "$stub_dir/shfmt"
expect_status 0
for argument in '' shfmt --help; do
	run_guard "$argument"
	expect_status 2
done
run_guard "$stub_dir/shfmt" extra
expect_status 2
printf '#!/usr/bin/env bash\n' >"$SCRATCH/nonexecutable"
for argument in "$SCRATCH/nonexistent" "$SCRATCH" "$SCRATCH/nonexecutable"; do
	run_guard "$argument"
	expect_status 1
	[[ $RUN_OUTPUT == *'is not an executable file'* ]] || fail "$RUN_OUTPUT"
done
printf 'check-shfmt-version-test: all cases passed\n'
