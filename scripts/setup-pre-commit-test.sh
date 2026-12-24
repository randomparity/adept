#!/usr/bin/env bash
set -euo pipefail

scripts=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=SCRIPTDIR/test-fixture-helpers.sh
. "$scripts/test-fixture-helpers.sh"
fixture_init setup-pre-commit
clear_git_env
[[ $(prek install --help) == *--scope* ]] || fail "this suite needs prek $(
	sed -n "s/^PREK_MINIMUM_VERSION='\(.*\)'\$/\1/p" "$scripts/setup.sh"
) or later"
export HOME="$SCRATCH/home" XDG_CONFIG_HOME="$SCRATCH/xdg" PREK_HOME="$SCRATCH/cache"
export GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL="$SCRATCH/gitconfig"
export GIT_TEMPLATE_DIR="$SCRATCH/template"
primary="$SCRATCH/owning checkout"
linked="$SCRATCH/detached checkout"
mkdir -p "$HOME" "$GIT_TEMPLATE_DIR" "$SCRATCH/bin" "$primary/scripts"

cd "$primary"
cp "$scripts/../Justfile" .
cp "$scripts/pre-push-hook" "$scripts/setup-pre-commit.sh" scripts/
printf '#!/bin/sh\nexit 0\n' >scripts/setup.sh
printf '#!/bin/sh\necho ran >>guardrail.log\n' >scripts/check
chmod +x scripts/setup.sh scripts/check
cat >.pre-commit-config.yaml <<'YAML'
repos:
  - repo: local
    hooks:
      - id: witness
        name: witness
        entry: scripts/check
        language: system
        always_run: true
        pass_filenames: false
YAML
git init -q
git add .
git -c user.name=Fixture -c user.email=fixture@example.test commit -qm fixture
git worktree add --quiet --detach "$linked"
cd "$linked"
hooks=$(git rev-parse --path-format=absolute --git-path hooks)
[[ $hooks == */owning\ checkout/.git/hooks ]] || fail "fixture hooks escaped: $hooks"
hook=$hooks/pre-commit
mkdir -p "$hooks"

checkout=$linked
setup() { just --justfile "$checkout/Justfile" --working-directory "$checkout" setup; }
runs_check_once() {
	: >guardrail.log
	git hook run pre-commit
	[[ $(cat guardrail.log) == ran ]] || fail 'expected exactly one pre-commit check'
}
refuses() { # diagnostic [status]
	local output status=0
	output=$(setup 2>&1) || status=$?
	((status != 0)) || fail "setup should refuse: $1"
	[[ -z ${2:-} || $status == "$2" ]] || fail "expected exit $2, got $status: $output"
	[[ $output == *"$1"* ]] || fail "missing '$1' in: $output"
	[[ ! -e $hooks/pre-push ]] || fail "pre-push installed despite: $1"
}
state() {
	ls -ld "$hook"
	[[ ! -f $hook ]] || cksum <"$hook"
}
refuses_unchanged() { # diagnostic
	local before
	before=$(state)
	refuses "$1"
	[[ $(state) == "$before" ]] || fail "refused hook changed: $1"
}
generate() { # name [prek option...]
	prek install --quiet --git-dir "$SCRATCH/$1" "${@:2}"
	mv "$SCRATCH/$1/hooks/pre-commit" "$SCRATCH/$1.hook"
}
place() { # launcher mode
	cp "$1" "$hook"
	chmod "$2" "$hook"
}

generate default
generate direct --hook-command prek
generate custom --hook-command false
# prek releases differ on quoting line 6; derive whichever spelling this one does not use.
sed -e '6s|^PREK="\(.*\)"$|PREK=\1|;t' -e '6s|^PREK=\(.*\)$|PREK="\1"|' \
	"$SCRATCH/default.hook" >"$SCRATCH/requoted.hook"
! cmp -s "$SCRATCH/default.hook" "$SCRATCH/requoted.hook" || fail 'requoting changed nothing'
sed '6s|.*|PREK=/elsewhere/prek|' "$SCRATCH/default.hook" >"$SCRATCH/other-path.hook"
{ cat "$SCRATCH/default.hook" && echo '# local edit'; } >"$SCRATCH/edited.hook"

for launcher in default requoted direct; do
	place "$SCRATCH/$launcher.hook" 751
	before=$(state)
	setup
	[[ $(state) == "$before" ]] || fail "$launcher launcher changed"
	cmp scripts/pre-push-hook "$hooks/pre-push"
	rm "$hooks/pre-push"
	runs_check_once
done

for launcher in custom other-path edited; do
	place "$SCRATCH/$launcher.hook" 751
	refuses_unchanged 'is not a launcher the installed prek generates'
done
place "$SCRATCH/default.hook" 751
printf '#!/bin/sh\necho "no generator" >&2\nexit 7\n' >"$SCRATCH/bin/prek"
chmod +x "$SCRATCH/bin/prek"
PATH="$SCRATCH/bin:$PATH" refuses_unchanged 'no generator'
rm "$SCRATCH/bin/prek"
place "$SCRATCH/default.hook" 600
refuses_unchanged 'not an executable regular file'
for target in "$SCRATCH/default.hook" "$SCRATCH/missing"; do
	rm "$hook"
	ln -s "$target" "$hook"
	refuses_unchanged 'not an executable regular file'
done
rm "$hook"
mkdir "$hook"
refuses_unchanged 'not an executable regular file'
rmdir "$hook"
mkfifo "$hook"
refuses_unchanged 'not an executable regular file'
rm "$hook"

git config --global core.hooksPath "$SCRATCH/shared"
GIT_CONFIG=/dev/null refuses 'outside this repository'
[[ ! -e $SCRATCH/shared ]] || fail 'shared hooks directory created'
mkdir "$SCRATCH/shared"
cp "$SCRATCH/default.hook" "$SCRATCH/shared/pre-commit"
refuses 'outside this repository'
[[ $(ls "$SCRATCH/shared") == pre-commit ]] || fail 'shared hooks directory changed'
for bare in . ./; do
	git config --local core.hooksPath "$bare"
	refuses 'absolute core.hooksPath'
	[[ ! -e pre-commit && ! -e pre-push ]] || fail "hook written for core.hooksPath=$bare"
done
for unusable in '' scripts/check; do
	git config --local core.hooksPath "$unusable"
	refuses mkdir
done
! git config --get-regexp '^(prek|hook)\.' || fail 'refusal registered a hook'
git config --local core.hooksPath 'local hooks'
mkdir 'local hooks'
cp "$SCRATCH/default.hook" 'local hooks/pre-commit'
setup
cmp "$SCRATCH/default.hook" 'local hooks/pre-commit'
cmp scripts/pre-push-hook 'local hooks/pre-push'
git config --local --unset core.hooksPath
git config --global --unset core.hooksPath

# Git's reported version selects prek's install scope and the helper's fallback.
real_git=$(type -P git)
report_git() { # version
	cat >"$SCRATCH/bin/git" <<STUB
#!/bin/sh
for argument; do
	case \$argument in version | --version) echo 'git version $1' && exit ;; esac
done
exec "$real_git" "\$@"
STUB
	chmod +x "$SCRATCH/bin/git"
}
cat >"$SCRATCH/bin/prek" <<'STUB'
#!/bin/sh
echo "$*" >>"$PREK_LOG"
[ -z "${LEAVE_HOOK:-}" ] || echo partial >"$LEAVE_HOOK"
echo 'installer refused' >&2
exit 7
STUB
chmod +x "$SCRATCH/bin/prek"
not_retried() { # each caller drops one condition for the --scope repo fallback
	: >"$SCRATCH/prek.log"
	PREK_LOG="$SCRATCH/prek.log" PATH="$SCRATCH/bin:$PATH" refuses 'installer refused' 7
	[[ $(cat "$SCRATCH/prek.log") == install ]] || fail "retried: $(cat "$SCRATCH/prek.log")"
}
report_git 2.54.0
not_retried
report_git 2.53.0
checkout=$primary not_retried
LEAVE_HOOK=$hook not_retried
[[ $(cat "$hook") == partial ]] || fail 'hook left by a failed install was overwritten'
rm "$hook" "$SCRATCH/bin/prek"
PATH="$SCRATCH/bin:$PATH" setup
[[ -x $hook ]] || fail 'older Git got no hook file'
runs_check_once
rm "$hook" "$hooks/pre-push"
git config --local prek.managedHook pre-commit
git config --local hook.prek-managed-pre-commit.event pre-commit
git config --local hook.prek-managed-pre-commit.command true
PATH="$SCRATCH/bin:$PATH" refuses 'prek uninstall --scope repo'
prek uninstall --scope repo --hook-type pre-commit

setup
cmp scripts/pre-push-hook "$hooks/pre-push"
runs_check_once
