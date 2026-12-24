#!/usr/bin/env bash
#
# Install the pre-commit hook, or reuse the one linked worktrees already share.
# Called by `just hooks` with Git's effective pre-commit path, before that recipe
# writes pre-push beside it. An existing hook is only read. See ADR 0117.
set -euo pipefail

hook=$1

refuse() {
	printf 'hooks: %s: %s\n' "$1" "$hook" >&2
	exit 1
}

[[ $hook == */* ]] ||
	refuse 'Git cannot run hooks from this directory; set an absolute core.hooksPath'
# GIT_CONFIG redirects `git config` alone, not the lookup that produced the path.
status=0
scope=$(env -u GIT_CONFIG git config --show-scope --get core.hooksPath) || status=$?
((status <= 1)) || exit "$status"
case $scope in
'' | local* | worktree*) ;;
*) refuse 'core.hooksPath comes from outside this repository; set it with git config --local' ;;
esac
mkdir -p -- "${hook%/*}"

absent() { [[ ! -e $hook && ! -L $hook ]]; }

if absent; then
	status=0
	prek install || status=$?
	# Older Git runs hook files only, and prek will not install one from a linked worktree.
	IFS=' .' read -r _ _ major minor _ < <(git version)
	((major < 2 || (major == 2 && minor < 54))) || exit "$status"
	git_dir=$(git rev-parse --path-format=absolute --git-dir)
	common_dir=$(git rev-parse --path-format=absolute --git-common-dir)
	if ((status != 0)) && [[ $git_dir != "$common_dir" ]] && absent; then
		status=0
		prek install --scope repo || status=$?
	fi
	((status == 0)) || exit "$status"
	! absent || refuse "prek registered a hook this Git cannot run; run 'prek uninstall \
--scope repo --hook-type pre-commit', then retry"
	exit 0
fi

[[ -f $hook && ! -L $hook && -x $hook ]] ||
	refuse 'pre-commit hook is not an executable regular file'

scratch=$(mktemp -d "${TMPDIR:-/tmp}/setup-pre-commit.XXXXXX") ||
	refuse 'could not create a scratch directory to check'
cleanup() {
	local status=$?
	if ! rm -R -f -- "$scratch"; then
		printf 'hooks: retained scratch directory: %s\n' "$scratch" >&2
		((status != 0)) || status=2
	fi
	exit "$status"
}
trap cleanup EXIT

# prek releases differ on quoting the executable path, which these characters never need.
unquoted() { LC_ALL=C sed '6s|^PREK="\([A-Za-z0-9_./@:+-]*\)"$|PREK=\1|' "$1"; }

generated_by() { # [prek option...]
	prek install --quiet --git-dir "$scratch" "$@" &&
		unquoted "$scratch/hooks/pre-commit" >"$scratch/generated" &&
		cmp -s "$scratch/existing" "$scratch/generated"
}

unquoted "$hook" >"$scratch/existing"
if ! generated_by && ! generated_by --hook-command prek; then
	refuse "pre-commit hook is not a launcher the installed prek generates; inspect it, and \
only if it is an unedited prek launcher run 'prek install' in the owning checkout"
fi
