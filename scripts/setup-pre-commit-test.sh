#!/usr/bin/env bash
set -euo pipefail

scripts=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=SCRIPTDIR/test-fixture-helpers.sh
. "$scripts/test-fixture-helpers.sh"
fixture_init setup-pre-commit
clear_git_env
unset GIT_CONFIG_COUNT GIT_CONFIG_PARAMETERS GIT_CONFIG
export HOME="$SCRATCH/home" GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL="$SCRATCH/gitconfig"
export PREK_HOME="$SCRATCH/cache" XDG_CONFIG_HOME="$SCRATCH/xdg"
export GIT_TEMPLATE_DIR="$SCRATCH/template"
mkdir -p "$HOME" "$GIT_TEMPLATE_DIR"
mkdir "$SCRATCH/repos"
ln -s "$SCRATCH/repos" "$SCRATCH/alias"
primary="$SCRATCH/alias/owning checkout"
linked="$SCRATCH/alias/detached checkout"
git init -q "$primary"
cd "$primary"
primary=$(pwd -P)
mkdir scripts
cp "$scripts/../Justfile" .
cp "$scripts/pre-push-hook" scripts/
if [[ -f $scripts/setup-pre-commit.sh ]]; then cp "$scripts/setup-pre-commit.sh" scripts/; fi
printf '#!/bin/sh\nexit 0\n' >scripts/setup.sh
printf '#!/bin/sh\nprintf "ran\\n" >> guardrail.log\n' >scripts/check
chmod +x scripts/setup.sh scripts/check
cat >.pre-commit-config.yaml <<'YAML'
repos:
  - repo: local
    hooks:
      - id: witness
        name: record hook invocation
        entry: scripts/check
        language: system
        always_run: true
        pass_filenames: false
YAML
git add .
git -c user.name=Fixture -c user.email=fixture@example.test commit -qm fixture
git worktree add --quiet --detach "$linked"
cd "$linked"
hook=$(git rev-parse --path-format=absolute --git-path hooks/pre-commit)
[[ $hook == "$primary/.git/hooks/pre-commit" ]] || fail 'fixture hook escaped the owning repository'
mkdir -p "${hook%/*}"
new_shim() {
	mkdir -p "$SCRATCH/$1"
	prek install --git-dir "$SCRATCH/$1" "${@:2}"
}
new_shim default
new_shim direct --hook-command prek
new_shim custom --hook-command false
default="$SCRATCH/default/hooks/pre-commit"
installed=$(type -P prek)
bare_root=$SCRATCH
if [[ ! $bare_root =~ ^/[a-zA-Z0-9_./+,:@%=-]+$ ]]; then
	# The bare launcher cannot spell an unquoted space in a TMPDIR component.
	fixture_scratch /tmp/adept-prek-launcher.
	bare_root=$FIXTURE_SCRATCH
fi
ln -s "$installed" "$bare_root/prek"
ln -s "$installed" "$SCRATCH/quoted prek"
for spelling in quoted bare; do
	assignment="PREK=$bare_root/prek"
	if [[ $spelling == quoted ]]; then assignment="PREK=\"$SCRATCH/quoted prek\""; fi
	ASSIGNMENT=$assignment awk 'NR == 6 { $0 = ENVIRON["ASSIGNMENT"] } { print }' \
		"$default" >"$SCRATCH/$spelling"
done
run_event() {
	: >guardrail.log
	git hook run pre-commit
	[[ $(cat guardrail.log) == ran ]] || fail 'expected exactly one effective pre-commit check'
}
mkdir "$SCRATCH/outer"
printf 'setup:\n  exit 91\nhooks:\n  exit 92\n' >"$SCRATCH/outer/Justfile"
export JUST_JUSTFILE="$SCRATCH/outer/Justfile" JUST_WORKING_DIRECTORY="$SCRATCH/outer"
fixture_just() {
	just --justfile "$linked/Justfile" --working-directory "$linked" "$@"
}
for standard in "$SCRATCH/quoted" "$SCRATCH/bare" "$SCRATCH/direct/hooks/pre-commit"; do
	cp "$standard" "$hook"
	chmod 751 "$hook"
	fixture_just setup
	cmp "$standard" "$hook"
	[[ -n $(find "$hook" -prune -perm 0751) ]] || fail 'compatible hook mode changed'
	run_event
done

expect_refusal() {
	local diagnostic=$1 wanted=${2:-} output result=0
	output=$(fixture_just hooks 2>&1) || result=$?
	((result != 0)) || fail "expected refusal for $diagnostic"
	[[ -z $wanted || $result == "$wanted" ]] || fail "expected exit $wanted, got $result"
	[[ $output == *"$diagnostic"* ]] || fail "missing $diagnostic diagnostic: $output"
}
for foreign in "$SCRATCH/custom/hooks/pre-commit" "$SCRATCH/modified"; do
	if [[ $foreign == "$SCRATCH/modified" ]]; then
		cp "$default" "$foreign"
		printf '# local edit\n' >>"$foreign"
	fi
	cp "$foreign" "$hook"
	chmod 751 "$hook"
	expect_refusal pre-commit
	cmp "$foreign" "$hook"
	[[ -n $(find "$hook" -prune -perm 0751) ]] || fail 'refused hook mode changed'
done
cp "$default" "$hook"
chmod 600 "$hook"
expect_refusal pre-commit
cmp "$default" "$hook"
[[ -n $(find "$hook" -prune -perm 0600) ]] || fail 'non-executable mode changed'
unlink "$hook"
ln -s "$default" "$hook"
expect_refusal pre-commit
[[ -L $hook ]] || fail 'symlink changed'
unlink "$hook"
ln -s "$SCRATCH/missing-target" "$hook"
expect_refusal pre-commit
[[ -L $hook && ! -e $SCRATCH/missing-target ]] || fail 'dangling symlink changed'
unlink "$hook"
mkdir "$hook"
expect_refusal pre-commit
rmdir "$hook"
mkfifo "$hook"
expect_refusal pre-commit
[[ -p $hook ]] || fail 'FIFO changed'
unlink "$hook"

mkdir -p "$SCRATCH/external"
git config --global core.hooksPath "$SCRATCH/external"
GIT_CONFIG=/dev/null expect_refusal core.hooksPath
[[ -z $(ls -A "$SCRATCH/external") ]] || fail 'empty global hooks directory changed'
cp "$default" "$SCRATCH/external/pre-commit"
chmod +x "$SCRATCH/external/pre-commit"
expect_refusal core.hooksPath
cmp "$default" "$SCRATCH/external/pre-commit"
[[ ! -e $SCRATCH/external/pre-push ]] || fail 'global pre-push created'
local_hooks=$'local hooks\n'
git config --local core.hooksPath "$local_hooks"
mkdir "$local_hooks"
cp "$default" "$local_hooks/pre-commit"
chmod +x "$local_hooks/pre-commit"
fixture_just hooks
cmp "$default" "$local_hooks/pre-commit"
cmp scripts/pre-push-hook "$local_hooks/pre-push"
git config --local core.hooksPath scripts/check
expect_refusal scripts/check
git config --unset-all --local core.hooksPath
git config --unset-all --global core.hooksPath

mkdir "$SCRATCH/stub"
printf '#!/bin/sh\nprintf "installer refused\\n" >&2\nexit 7\n' >"$SCRATCH/stub/prek"
chmod +x "$SCRATCH/stub/prek"
git config --local core.hooksPath ''
PATH="$SCRATCH/stub:$PATH" expect_refusal 'empty core.hooksPath'
git config --unset-all --local core.hooksPath
PATH="$SCRATCH/stub:$PATH" expect_refusal 'installer refused' 7
fixture_just hooks
run_event
