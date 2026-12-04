#!/usr/bin/env bash
set -euo pipefail

script_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=SCRIPTDIR/test-fixture-helpers.sh
. "$script_dir/test-fixture-helpers.sh"

clear_git_env
fixture_init git-fixture-isolation-test

repo_root=$(cd "$script_dir/.." && pwd -P)

# Every suite below gets an ambient repository of its own, so the suites can run at the same
# time and a mutation is still attributed to the suite that made it.
build_ambient() { # root -- sets the globals snapshot_state and run_suite read
	local root=$1
	ambient=$root/ambient
	worktree_one=$root/external-one
	worktree_two=$root/external-two

	git init -q -b main "$ambient"
	git -C "$ambient" config user.name 'Ambient Developer'
	git -C "$ambient" config user.email ambient@example.invalid
	printf 'ambient seed\n' >"$ambient/README.md"
	git -C "$ambient" add README.md
	git -C "$ambient" commit -qm 'ambient seed'
	git -C "$ambient" worktree add -qb external-one "$worktree_one"
	git -C "$ambient" worktree add -qb external-two "$worktree_two"

	ambient_git_dir=$(git -C "$ambient" rev-parse --absolute-git-dir)
	common_dir=$ambient_git_dir
	worktree_one_git_dir=$(git -C "$worktree_one" rev-parse --absolute-git-dir)
	worktree_two_git_dir=$(git -C "$worktree_two" rev-parse --absolute-git-dir)
	worktree_one_index=$worktree_one_git_dir/index
}

snapshot_worktree() {
	local path=$1 git_dir=$2 destination=$3
	mkdir -p "$destination"
	git --git-dir="$git_dir" rev-parse HEAD >"$destination/head"
	git --git-dir="$git_dir" --work-tree="$path" ls-files --stage >"$destination/index"
	git --git-dir="$git_dir" --work-tree="$path" \
		status --porcelain=v1 --untracked-files=all >"$destination/status"
	cksum "$path/README.md" >"$destination/readme"
}

snapshot_state() {
	local destination=$1
	mkdir -p "$destination"
	git config --file "$common_dir/config" --list --show-origin \
		>"$destination/common-config"
	git config --file "$common_dir/config" user.name >"$destination/user-name"
	git config --file "$common_dir/config" user.email >"$destination/user-email"
	git --git-dir="$common_dir" worktree list --porcelain >"$destination/worktrees"
	snapshot_worktree "$ambient" "$ambient_git_dir" "$destination/ambient"
	snapshot_worktree "$worktree_one" "$worktree_one_git_dir" \
		"$destination/external-one"
	snapshot_worktree "$worktree_two" "$worktree_two_git_dir" \
		"$destination/external-two"
}

run_suite() {
	local suite=$1 root before after output state_diff status=0
	root=$SCRATCH/${suite//\//-}
	before=$root/before
	after=$root/after
	output=$root/output
	state_diff=$root/state-diff

	mkdir -p "$root"
	build_ambient "$root"
	snapshot_state "$before"
	env GIT_DIR="$worktree_one_git_dir" \
		GIT_COMMON_DIR="$common_dir" \
		GIT_WORK_TREE="$worktree_one" \
		GIT_INDEX_FILE="$worktree_one_index" \
		GIT_CONFIG="$common_dir/config" \
		"$repo_root/$suite" >"$output" 2>&1 || status=$?

	snapshot_state "$after"
	if ! diff -ru "$before" "$after" >"$state_diff"; then
		cat "$output" >&2
		cat "$state_diff" >&2
		fail "$suite changed the disposable ambient repository"
	fi
	if [ "$status" -ne 0 ]; then
		cat "$output" >&2
		fail "$suite exited $status under the hook-shaped environment"
	fi
	printf '  ok   %s\n' "$suite"
}

suites=(
	tests/fixtures/forge/sdd-workspace-test.sh
	tests/fixtures/forge/task-brief-test.sh
	tests/fixtures/forge/review-package-test.sh
	tests/fixtures/quest-log/tracker-test.sh
	.github/scripts/check-records-test.sh
	skills/tome-of-lore/assets/check-records-test.sh
	scripts/check-ripgrep-config-test.sh
	scripts/check-public-safety-test.sh
	scripts/check-plugin-version-test.sh
	scripts/list-shell-sources-test.sh
)

twins=(
	.github/scripts/check-records-test.sh
	skills/tome-of-lore/assets/check-records-test.sh
)

run_twins() {
	local suite
	for suite in "${twins[@]}"; do
		run_suite "$suite"
	done
}

# Each suite runs in a background subshell; a subshell does not inherit the EXIT trap, so
# none of them removes the scratch directory the others are using. The twins run one after
# the other inside one subshell: their late-mktemp case counts calls in a fixed-name file
# under TMPDIR, which two concurrent runs would share.
suite_pids=()
for suite in "${suites[@]}"; do
	case " ${twins[*]} " in
	*" $suite "*) continue ;;
	esac
	(run_suite "$suite") &
	suite_pids+=("$!")
done
(run_twins) &
suite_pids+=("$!")
# The cases below run while those suites do. Whatever ends this script first, the trap
# waits for every subshell before the scratch directory under them is removed.
trap 'wait; fixture_cleanup' EXIT

# The suites above prove each clears the selectors when git answers. These prove the
# two that cannot use clear_git_env stop when it does not. Every other suite above sources
# the helper, whose two failure shapes are pinned in test-fixture-helpers-test.sh; the
# check-records-test.sh pair carries its own copy of the same clearing, because `just
# records` compares .github/scripts/ against skills/tome-of-lore/assets/ byte for byte and
# the two sit at different depths, so no single relative source path resolves from both. A git
# that cannot answer has to stop them rather than leave them building fixtures with the
# ambient GIT_DIR still set.
stub_bin=$SCRATCH/stub-bin
mkdir -p "$stub_bin"

# Each stub answers the one call under test and refuses everything after it. That refusal is
# what keeps a reverted fix cheap to detect: a suite that read the answer through a process
# substitution and carried on reddens at its next git call instead of building seven
# thousand fixtures on its way to the same verdict.
assert_twins_stop() { # <diagnostic> -- $stub_bin/git is already written
	local suite status output
	for suite in "${twins[@]}"; do
		output=$SCRATCH/twin.output
		status=0
		PATH="$stub_bin:$PATH" "$repo_root/$suite" >"$output" 2>&1 || status=$?
		if [ "$status" -eq 0 ]; then
			cat "$output" >&2
			fail "$suite continued after a git that could not answer"
		fi
		if ! grep -qF "$1" "$output"; then
			cat "$output" >&2
			fail "$suite: expected the diagnostic '$1'"
		fi
		if grep -qF 'unexpected call' "$output"; then
			cat "$output" >&2
			fail "$suite ran a further git command after the failed read"
		fi
		printf '  ok   %s stops on %s\n' "$suite" "$1"
	done
}

cat >"$stub_bin/git" <<'STUB'
#!/usr/bin/env bash
if [ "${1:-}" = rev-parse ] && [ "${2:-}" = --local-env-vars ]; then
	printf 'stub git: cannot report the local env vars\n' >&2
	exit 128
fi
printf 'stub git: unexpected call: %s\n' "$*" >&2
exit 127
STUB
chmod +x "$stub_bin/git"
assert_twins_stop 'cannot read git local env vars'

# The same failure wearing a zero exit status.
cat >"$stub_bin/git" <<'STUB'
#!/usr/bin/env bash
if [ "${1:-}" = rev-parse ] && [ "${2:-}" = --local-env-vars ]; then
	exit 0
fi
printf 'stub git: unexpected call: %s\n' "$*" >&2
exit 127
STUB
chmod +x "$stub_bin/git"
assert_twins_stop 'git reported no local env vars'

# The other ambient channel: the global and system config *files*. clear_git_env clears
# GIT_CONFIG, GIT_CONFIG_PARAMETERS and GIT_CONFIG_COUNT, so the cases above cover the
# selectors -- but a `safe.directory` entry covering a fixture reaches git through neither,
# and it is honoured in protected configuration. That entry neutralizes
# GIT_TEST_ASSUME_DIFFERENT_OWNER, which is how tracker-test.sh's dubious-ownership case
# skipped on both CI runners for as long as it existed: the runner images ship a permissive
# global config, so the one arm of the fix that matters operationally was never exercised.
# The config below is that runner-shaped condition, and the property is that the suite runs
# the case under it rather than announcing a skip.
#
# Asserted only where the probe reproduces the refusal at all, probed the way the case stages
# it. Where it does not there is nothing here to pin, and the skip below reports the condition
# it observed plus the `safe.directory` entries in scope -- the same discrimination the two
# suites' own skips make, for the same reason: git declining to refuse has two causes and the
# probe establishes neither.
#
# tracker-test.sh alone stands for all three sites. The check-records-test.sh twins carry
# the identical isolation, and a run of either builds roughly seven thousand files; `just
# records` compares the two byte for byte, so a copy drifting from the other is already
# caught, and the CI log shows whether their case ran.
permissive_config=$SCRATCH/permissive.gitconfig
cat >"$permissive_config" <<'CONFIG'
[safe]
	directory = *
CONFIG
ownership_probe=$SCRATCH/ownership-probe
ownership_env=(
	GIT_CONFIG_GLOBAL=/dev/null
	GIT_CONFIG_SYSTEM=/dev/null
	GIT_TEST_ASSUME_DIFFERENT_OWNER=1
)
ownership_safe_directories() { # repo -> the entries in scope under ownership_env
	local repo=$1 entries status=0
	entries=$(cd "$repo" && env "${ownership_env[@]}" \
		git config --show-origin --get-all safe.directory) || status=$?
	# 1 is git's "no such key", the ordinary answer. Anything above it is a query
	# that never ran, which must not read as an empty list (ADR 0005).
	case $status in
	0) printf '%s' "${entries//$'\n'/; }" ;;
	1) printf 'none' ;;
	*) printf 'unknown, git config exited %d' "$status" ;;
	esac
}
git init -q "$ownership_probe"
if (cd "$ownership_probe" &&
	env "${ownership_env[@]}" git rev-parse --show-toplevel) >/dev/null 2>&1; then
	printf '  skip ownership case; git did not refuse the probe under GIT_TEST_ASSUME_DIFFERENT_OWNER (safe.directory in scope: %s)\n' \
		"$(ownership_safe_directories "$ownership_probe")"
else
	ownership_output=$SCRATCH/ownership.output
	ownership_status=0
	env GIT_CONFIG_GLOBAL="$permissive_config" GIT_CONFIG_SYSTEM="$permissive_config" \
		"$repo_root/tests/fixtures/quest-log/tracker-test.sh" \
		>"$ownership_output" 2>&1 || ownership_status=$?
	if [ "$ownership_status" -ne 0 ]; then
		cat "$ownership_output" >&2
		fail "tracker-test.sh exited $ownership_status under a permissive git config"
	fi
	if grep -qF 'skip dubious ownership' "$ownership_output"; then
		cat "$ownership_output" >&2
		fail 'tracker-test.sh skipped the ownership case under a permissive git config'
	fi
	printf '  ok   tracker-test.sh runs the ownership case under a permissive git config\n'
fi

suites_failed=0
for suite_pid in "${suite_pids[@]}"; do
	wait "$suite_pid" || suites_failed=1
done
if [ "$suites_failed" -ne 0 ]; then
	fail 'a suite failed under the hook-shaped environment; its output is above'
fi

printf 'git-fixture-isolation-test: all %s suites passed\n' "${#suites[@]}"
