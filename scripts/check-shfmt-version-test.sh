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
# The canonical recipe must stop before formatting either source set.
SHFMT_OUTPUT='3.15.0'
: >"$SHFMT_LOG"
RUN_STATUS=0
RUN_OUTPUT=$(PATH="$stub_dir:$PATH" just --justfile "$script_dir/../Justfile" \
	format-check 2>&1) || RUN_STATUS=$?
[[ $RUN_STATUS -ne 0 && $(cat "$SHFMT_LOG") == --version ]] || fail "$RUN_OUTPUT"
printf 'check-shfmt-version-test: all cases passed\n'
