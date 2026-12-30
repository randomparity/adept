#!/usr/bin/env bash
set -euo pipefail

# Fixture suite for the Justfile test recipe's modes: quiet default, verbose,
# pattern selection with dedupe, the worker pool, and usage errors. Each case builds a disposable
# git repository holding fake *-test.sh suites and invokes this repository's own
# Justfile against it, so discovery, capture, replay, and exit semantics are
# exercised end to end without touching the real suites.

script_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=SCRIPTDIR/test-fixture-helpers.sh
. "$script_dir/test-fixture-helpers.sh"

clear_git_env
fixture_init test-recipe-test

justfile="$(git rev-parse --show-toplevel)/Justfile"

run_stdout=''
run_stderr=''
run_status=0
# The serial run unless a case says otherwise: the recipe defaults to one job
# per CPU, and the ordering cases below are properties of one job.
recipe_jobs=1

run_recipe() { # root [args...]
	local root=$1
	shift
	local err_path="$SCRATCH/stderr.$$.$RANDOM"
	run_status=0
	run_stdout=$(ADEPT_TEST_JOBS=$recipe_jobs just --justfile "$justfile" --working-directory "$root" \
		test "$@" 2>"$err_path") || run_status=$?
	run_stderr=$(cat "$err_path")
	rm -f -- "$err_path"
}

write_suite() { # path exit-status name
	cat >"$1" <<EOF
#!/usr/bin/env bash
set -euo pipefail
printf '  ok   assertion in $3\n'
if [ "$2" -ne 0 ]; then
  printf 'stdout diagnostic from $3\n'
  printf 'stderr diagnostic from $3\n' >&2
  exit "$2"
fi
printf '$3: pass\n'
EOF
	chmod +x "$1"
}

new_fixture_repo() { # name [suite=exit-status...] -> prints root
	local root="$SCRATCH/$1"
	shift
	local spec sname sstatus
	git init -q -b main "$root"
	git -C "$root" config user.name 'Fixture Developer'
	git -C "$root" config user.email fixture@example.invalid
	mkdir -p "$root/scripts"
	for spec in "$@"; do
		sname=${spec%%=*}
		sstatus=${spec##*=}
		write_suite "$root/scripts/$sname-test.sh" "$sstatus" "$sname-test.sh"
	done
	# Discovery reads `git ls-files`, so the fake suites must be tracked before
	# the first invocation; committer identity is local to the fixture because
	# the host cannot be assumed to carry one.
	git -C "$root" add -A
	git -C "$root" commit -q -m base
	printf '%s' "$root"
}

assert_contains() { # haystack needle label
	case $1 in
	*"$2"*) ;;
	*) fail "$3: expected to contain: $2" ;;
	esac
}

refuses() { # haystack needle label
	case $1 in
	*"$2"*) fail "$3: expected not to contain: $2" ;;
	esac
}

all_pass_root=$(new_fixture_repo all-pass alpha=0 gamma=0)

# Case 1: quiet all-pass. One stderr run line per suite, one stdout ok line per
# suite, no per-assertion lines, summary line, exit 0.
run_recipe "$all_pass_root"
if [[ $run_status -ne 0 ]]; then
	fail "quiet all-pass: expected exit 0, got $run_status"
fi
for suite in alpha gamma; do
	assert_contains "$run_stderr" "run   scripts/$suite-test.sh" \
		"quiet all-pass run line ($suite)"
	assert_contains "$run_stdout" "ok   scripts/$suite-test.sh" \
		"quiet all-pass ok line ($suite)"
done
refuses "$run_stdout" 'assertion in' 'quiet all-pass hides per-assertion lines'
assert_contains "$run_stdout" 'test: 2 suites passed' 'quiet all-pass summary'

# Case 3a: selection runs only matching suites.
run_recipe "$all_pass_root" alpha
[[ $run_status -eq 0 ]] || fail "selection: expected exit 0, got $run_status"
assert_contains "$run_stdout" 'ok   scripts/alpha-test.sh' 'selection ran the match'
refuses "$run_stdout" 'gamma' 'selection skipped the non-match'
assert_contains "$run_stdout" 'test: 1 suites passed' 'selection summary'

# Case 3b: multiple patterns OR and deduplicate — gamma matches all three
# patterns (gamma, amma, gam) and must appear exactly once in the report.
dedupe_root=$(new_fixture_repo dedupe alpha=0 gamma=0)
run_recipe "$dedupe_root" gamma amma gam
[[ $run_status -eq 0 ]] || fail "dedupe: expected exit 0, got $run_status"
assert_contains "$run_stdout" 'test: 1 suites passed' 'deduped summary'
if [[ $(printf '%s\n' "$run_stdout" | grep -cF 'ok   scripts/gamma-test.sh') -ne 1 ]]; then
	fail 'dedupe: a suite matching several patterns did not execute exactly once'
fi

# Case 3c: zero matches exits 1 naming the patterns.
run_recipe "$all_pass_root" nope nada
[[ $run_status -eq 1 ]] || fail "zero matches: expected exit 1, got $run_status"
assert_contains "$run_stderr" 'no suite matches: nope nada' \
	'zero matches names the patterns'

# A green subset must not hide a new suite that Git would leave behind.
discovery_root=$(new_fixture_repo discovery alpha=0)
mkdir -p "$discovery_root/tests/fixtures"
write_suite "$discovery_root/tests/fixtures/new-test.sh" 0 new
run_recipe "$discovery_root" alpha
[[ $run_status -eq 1 ]] || fail "untracked suite: expected exit 1, got $run_status"
assert_contains "$run_stderr" 'tests/fixtures/new-test.sh' 'untracked suite path'
assert_contains "$run_stderr" 'git add' 'untracked suite remedy'
refuses "$run_stderr" 'run   ' 'discovery stops before any suite runs'

git -C "$discovery_root" add -- tests/fixtures/new-test.sh
printf 'scratch-test.sh\n' >"$discovery_root/.gitignore"
write_suite "$discovery_root/scripts/scratch-test.sh" 9 scratch
run_recipe "$discovery_root"
[[ $run_status -eq 0 ]] || fail "staged suite with ignored scratch file: $run_stderr"
assert_contains "$run_stdout" 'ok   tests/fixtures/new-test.sh' 'staged suite runs'

fail_root=$(new_fixture_repo failure alpha=0 beta=3 gamma=0)

# Case 2: quiet failure. Passing suites listed first, the failing suite's
# combined output replayed on stderr, its status propagated, later suites not run.
run_recipe "$fail_root"
[[ $run_status -eq 3 ]] || fail "failure: expected exit 3, got $run_status"
assert_contains "$run_stdout" 'ok   scripts/alpha-test.sh' 'failure lists earlier pass'
assert_contains "$run_stderr" '== scripts/beta-test.sh' 'failure names the suite'
assert_contains "$run_stderr" 'stdout diagnostic from beta-test.sh' \
	'failure replays captured stdout on stderr'
assert_contains "$run_stderr" 'stderr diagnostic from beta-test.sh' \
	'failure replays captured stderr on stderr'
refuses "$run_stdout" 'gamma' 'failure stopped the run'

# Case 4: verbose streams headers and full per-suite output.
verbose_root=$(new_fixture_repo verbose alpha=0 gamma=0)
run_recipe "$verbose_root" --verbose
[[ $run_status -eq 0 ]] || fail "verbose: expected exit 0, got $run_status"
assert_contains "$run_stdout" '== scripts/alpha-test.sh' 'verbose header'
assert_contains "$run_stdout" 'assertion in alpha-test.sh' 'verbose per-assertion line'
refuses "$run_stdout" 'ok   scripts/' 'verbose does not synthesize ok lines'

# Case 5: unknown option exits 64 with usage text.
run_recipe "$verbose_root" -x
[[ $run_status -eq 64 ]] || fail "unknown option: expected exit 64, got $run_status"
assert_contains "$run_stderr" 'test: unknown option: -x' 'unknown option message'

# Case 5b: an empty argument is a usage error too — it would otherwise
# substring-match every discovered path and read as a selected green full run.
run_recipe "$verbose_root" ''
[[ $run_status -eq 64 ]] || fail "empty pattern: expected exit 64, got $run_status"
assert_contains "$run_stderr" 'test: empty pattern' 'empty pattern message'
# Case 6: -v short form behaves like the long form (spec criterion 2 names
# both spellings).
run_recipe "$verbose_root" -v alpha
[[ $run_status -eq 0 ]] || fail "-v: expected exit 0, got $run_status"
assert_contains "$run_stdout" '== scripts/alpha-test.sh' '-v short form'

# Case 7: the pool runs suites concurrently. Each suite passes only once it has
# seen the other's marker, so a serial run of the pair cannot pass; the wait is
# bounded so a regression reads as a failure rather than a hang.
pool_root=$(new_fixture_repo pool alpha=0 gamma=0)
for pair in alpha:gamma gamma:alpha; do
	cat >"$pool_root/scripts/${pair%%:*}-test.sh" <<EOF
#!/usr/bin/env bash
set -euo pipefail
: >"${pair%%:*}.started"
tries=0
until [ -e "${pair##*:}.started" ]; do
  tries=\$((tries + 1))
  [ "\$tries" -le 100 ] || exit 9
  sleep 0.1
done
EOF
done
git -C "$pool_root" commit -qam 'rendezvous suites'
recipe_jobs=2
run_recipe "$pool_root"
[[ $run_status -eq 0 ]] || fail "pool: two jobs did not overlap two suites: $run_stderr"
assert_contains "$run_stdout" 'test: 2 suites passed' 'pool summary'

# Case 8: a failure under the pool still replays the failing suite and
# propagates its status, with every passing suite that ran reported.
recipe_jobs=3
run_recipe "$fail_root"
[[ $run_status -eq 3 ]] || fail "pool failure: expected exit 3, got $run_status"
assert_contains "$run_stderr" '== scripts/beta-test.sh' 'pool failure names the suite'
assert_contains "$run_stderr" 'stderr diagnostic from beta-test.sh' \
	'pool failure replays the captured output'
refuses "$run_stdout" 'suites passed' 'pool failure prints no summary'

# Case 9: a job count that is not a positive integer is a usage error.
for recipe_jobs in 0 two; do
	run_recipe "$all_pass_root"
	[[ $run_status -eq 64 ]] || fail "jobs=$recipe_jobs: expected exit 64, got $run_status"
	assert_contains "$run_stderr" 'ADEPT_TEST_JOBS must be a positive integer' \
		"jobs=$recipe_jobs message"
done

# Case 10: --except runs the complement of the patterns, and needs one.
recipe_jobs=1
run_recipe "$all_pass_root" --except alpha
[[ $run_status -eq 0 ]] || fail "except: expected exit 0, got $run_status"
assert_contains "$run_stdout" 'ok   scripts/gamma-test.sh' 'except ran the complement'
refuses "$run_stdout" 'alpha' 'except skipped the match'
run_recipe "$all_pass_root" --except
[[ $run_status -eq 64 ]] || fail "bare except: expected exit 64, got $run_status"
assert_contains "$run_stderr" 'test: --except needs a pattern' 'bare except message'

# Case 11: the ci shards partition `verify`. A stub `just` stands in for the inner calls: it
# records the gates call and hands `test` to the real recipe, so the suites that run are the
# ones the shard selects. `newcomer` is named by no shard and has to land in one anyway.
real_just=$(command -v just)
stub_bin="$SCRATCH/shard-bin"
mkdir -p "$stub_bin"
cat >"$stub_bin/just" <<'STUB'
#!/usr/bin/env bash
set -euo pipefail
printf '%s\n' "$1" >>"$SHARD_CALLS"
[[ $1 == test ]] || exit 0
exec "$REAL_JUST" --justfile "$SHARD_JUSTFILE" --working-directory "$PWD" "$@"
STUB
chmod +x "$stub_bin/just"
shard_suites=(collect-telemetry git-fixture-isolation newcomer publish-forge-review
	publish-handoff refresh-merge)
shard_root=$(new_fixture_repo shards "${shard_suites[@]/%/=0}")

run_shard() { # shard -- appends its inner calls to $SCRATCH/shard-calls
	run_status=0
	run_stdout=$(PATH="$stub_bin:$PATH" REAL_JUST=$real_just SHARD_JUSTFILE=$justfile \
		SHARD_CALLS="$SCRATCH/shard-calls" ADEPT_TEST_JOBS=1 "$real_just" --justfile "$justfile" \
		--working-directory "$shard_root" ci "$@" 2>"$SCRATCH/shard-stderr") || run_status=$?
	run_stderr=$(cat "$SCRATCH/shard-stderr")
}

shard_output=''
for shard in gates fixtures rest; do
	run_shard "$shard"
	[[ $run_status -eq 0 ]] || fail "shard $shard: expected exit 0, got $run_status: $run_stderr"
	shard_output+=$run_stdout$'\n'
done
for suite in "${shard_suites[@]}"; do
	if [[ $(grep -cF "ok   scripts/$suite-test.sh" <<<"$shard_output") -ne 1 ]]; then
		fail "shards: $suite did not run exactly once: $shard_output"
	fi
done
if [[ $(grep -cxF gates "$SCRATCH/shard-calls") -ne 1 ]]; then
	fail 'shards: the gates did not run exactly once'
fi

: >"$SCRATCH/shard-calls"
run_shard
[[ $run_status -eq 0 ]] || fail "ci: expected exit 0, got $run_status: $run_stderr"
[[ $(cat "$SCRATCH/shard-calls") == verify ]] || fail 'ci without a shard did not run verify'

# The shards run `gates` and `test`, never `verify`, so anything else in `verify` would be a
# gate CI skips.
verify_shape=$(just --justfile "$justfile" --dump --dump-format json |
	jq -c '.recipes.verify | [[.dependencies[].recipe], .body]')
[[ $verify_shape == '[["gates","test"],[]]' ]] ||
	fail "verify must be exactly gates and test; add new gates to gates: $verify_shape"

run_shard bogus
[[ $run_status -eq 64 ]] || fail "unknown shard: expected exit 64, got $run_status"
assert_contains "$run_stderr" 'ci: unknown shard: bogus' 'unknown shard message'

printf 'test-recipe-test: pass\n'
