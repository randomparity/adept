#!/usr/bin/env bash
set -euo pipefail
script_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=SCRIPTDIR/test-fixture-helpers.sh
. "$script_dir/test-fixture-helpers.sh"
fixture_init check-shfmt-version-test
gate=$script_dir/check-shfmt-version.sh
stub_dir=$SCRATCH/bin
mkdir -p "$stub_dir"
ln -s "$BASH" "$stub_dir/bash"
cat >"$stub_dir/shfmt" <<'STUB'
#!/usr/bin/env bash
set -euo pipefail
printf '%s\n' "$*" >>"$SHFMT_LOG"
printf '%s' "$SHFMT_OUTPUT"
exit "$SHFMT_STATUS"
STUB
chmod +x "$stub_dir/shfmt"
export SHFMT_LOG=$SCRATCH/calls SHFMT_OUTPUT='' SHFMT_STATUS=0
run_guard() {
	RUN_STATUS=0
	RUN_OUTPUT=$(PATH="$stub_dir" "$BASH" "$gate" "$@" 2>&1) || RUN_STATUS=$?
}
run_format_check() {
	RUN_STATUS=0
	RUN_OUTPUT=$(PATH="$stub_dir:$PATH" just --justfile "$script_dir/../Justfile" \
		format-check 2>&1) || RUN_STATUS=$?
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
# The probe and both real recipe passes must reach the same PATH executable.
SHFMT_OUTPUT='3.14.1'
: >"$SHFMT_LOG"
run_format_check
expect_status 0
call_number=0
while IFS= read -r call; do
	call_number=$((call_number + 1))
	case $call_number in
	1) [[ $call == --version ]] || fail "unexpected probe: $call" ;;
	2) [[ $call == '-d '* ]] || fail "unexpected tab pass: $call" ;;
	3) [[ $call == '-i 2 -d '* ]] || fail "unexpected two-space pass: $call" ;;
	*) fail "unexpected formatter call: $call" ;;
	esac
done <"$SHFMT_LOG"
[[ $call_number -eq 3 ]] || fail "expected three formatter calls, got $call_number"
# An exported convenience function must not override the approved executable.
export SHFMT_FILE=$stub_dir/shfmt
# shellcheck disable=SC2329 # exported for invocation by the guard's child shell
shfmt() { "$SHFMT_FILE" -i 4 "$@"; }
export -f shfmt
SHFMT_OUTPUT='3.14.1'
run_guard
expect_status 1
[[ $RUN_OUTPUT == *'shell override'* ]] || fail "$RUN_OUTPUT"
mv "$stub_dir/shfmt" "$SCRATCH/forwarded-shfmt"
SHFMT_FILE=$SCRATCH/forwarded-shfmt
run_guard
expect_status 1
[[ $RUN_OUTPUT == *'shell override'* ]] || fail "$RUN_OUTPUT"
mv "$SCRATCH/forwarded-shfmt" "$stub_dir/shfmt"
SHFMT_FILE=$stub_dir/shfmt
: >"$SHFMT_LOG"
run_format_check
expect_status 1
[[ ! -s $SHFMT_LOG ]] || fail 'shell override reached the formatter'
[[ $RUN_OUTPUT == *'shell override'* ]] || fail "$RUN_OUTPUT"
unset -f shfmt
# The canonical recipe must stop before formatting either source set.
SHFMT_OUTPUT='3.15.0'
: >"$SHFMT_LOG"
run_format_check
[[ $RUN_STATUS -ne 0 && $(cat "$SHFMT_LOG") == --version ]] || fail "$RUN_OUTPUT"
printf 'check-shfmt-version-test: all cases passed\n'
