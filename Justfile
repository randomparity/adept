set shell := ["bash", "-eu", "-o", "pipefail", "-c"]

default:
  just --list

# Installs the tools `just verify` needs, then the hooks. `&&` makes hooks a
# subsequent dependency, so it runs after the script rather than before it --
# `just hooks` needs the prek the script installs. The body stays one
# unconditional line: a Justfile recipe body is invisible to
# list-shell-sources.sh, so logic written here would be unseen by shellcheck and
# shfmt and could carry no suite (ADR 0036). Use `./scripts/setup.sh --dry-run`
# to see what it would install without installing anything.
setup: && hooks
  ./scripts/setup.sh

hooks:
  #!/usr/bin/env bash
  set -euo pipefail
  marker='# adept: managed pre-push hook'
  hook_dir="$(git rev-parse --git-path hooks)"
  destination="$hook_dir/pre-push"
  source='scripts/pre-push-hook'
  prek install
  mkdir -p "$hook_dir"
  if [[ -L $destination || ( -e $destination && ! -f $destination ) ]]; then
    echo "hooks: refusing unsafe pre-push destination: $destination" >&2
    exit 1
  fi
  if [[ -f $destination ]] && ! rg --no-config -qxF "$marker" "$destination"; then
    echo "hooks: refusing foreign pre-push hook: $destination" >&2
    exit 1
  fi
  # Both halves guarded, as everywhere else in this repository: under the
  # `set -e` above, an unguarded assignment exits on mktemp's own status having
  # printed nothing this recipe owns, and an unguarded removal inside the EXIT
  # trap returns rm's status in place of the one the run earned -- while
  # dropping the only mention of the .pre-push.XXXXXX it left in the hook
  # directory, where the next run would find it.
  temporary="$(mktemp "$hook_dir/.pre-push.XXXXXX")" || {
    echo "hooks: could not create a staging file in $hook_dir" >&2
    exit 2
  }
  cleanup() {
    local status=$?
    if ! rm -f -- "$temporary"; then
      echo "hooks: retained staging file: $temporary" >&2
      if ((status == 0)); then
        exit 2
      fi
    fi
    exit "$status"
  }
  trap cleanup EXIT
  cp "$source" "$temporary"
  chmod +x "$temporary"
  mv -f "$temporary" "$destination"
  trap - EXIT

records:
  #!/usr/bin/env bash
  set -euo pipefail
  ./.github/scripts/check-records-test.sh
  # Only the adr profile is enabled. A profile fails when its record directory
  # exists at neither the base ref nor the tree, and this repo has no deferral
  # records yet -- docs/debt/ cannot be created empty either, because the debt
  # profile (unlike adr) exempts no README. Add "debt" here in the same commit
  # as the first deferral record.
  RECORD_PROFILES="adr" ./.github/scripts/check-records.sh
  shared_assets="check-records.sh check-records-test.sh migrate-records.sh"
  shared_assets="$shared_assets profiles/adr.sh profiles/debt.sh records.yml"
  for asset in $shared_assets; do
    root_asset=".github/scripts/$asset"
    skill_asset="skills/tome-of-lore/assets/$asset"
    if ! cmp -s "$root_asset" "$skill_asset"; then
      echo "record gate mismatch: $skill_asset differs from $root_asset" >&2
      exit 1
    fi
  done

lint:
  #!/usr/bin/env bash
  set -euo pipefail
  # The list is captured to a file rather than read from a process substitution:
  # `while ... done < <(lister)` reports the loop's status, not the lister's, so
  # a discovery that stopped on a file it could not classify would lint a short
  # list and pass. check-ripgrep-config.sh captures it for the same reason.
  #
  # Guarded on both halves. A scratch file this host cannot create must not exit
  # on mktemp's bare status with nothing said, and a scratch file it cannot
  # remove must not turn a run shellcheck passed into a red gate naming no file:
  # exit 2 keeps that distinguishable from the exit 1 shellcheck itself reports.
  sources="$(mktemp)" || {
    echo "lint: could not create a scratch file for the source list" >&2
    exit 2
  }
  cleanup() {
    local status=$?
    if ! rm -f -- "$sources"; then
      echo "lint: retained scratch path: $sources" >&2
      if ((status == 0)); then
        exit 2
      fi
    fi
    exit "$status"
  }
  trap cleanup EXIT
  ./scripts/list-shell-sources.sh --all -z >"$sources"
  # One shellcheck per file, as many at a time as there are CPUs: shellcheck is
  # single-threaded and one batch over every source was most of commit-check.
  # -x follows `# shellcheck source=` directives; a per-file run without it
  # reports SC1091 for the suites that source scripts/test-fixture-helpers.sh.
  # xargs reports 123 when any shellcheck found something; that is this gate's 1.
  status=0
  xargs -0 -n 1 -P "$(getconf _NPROCESSORS_ONLN)" shellcheck -x <"$sources" || status=$?
  if ((status == 123)); then
    exit 1
  fi
  exit "$status"

format-check:
  #!/usr/bin/env bash
  set -euo pipefail
  # Bash 3.2's type -P honors explicit hash entries; admit a fresh PATH result.
  if [[ $- == *h* ]]; then hash -r; fi
  if ! formatter=$(type -P shfmt); then
    printf 'format-check: shfmt is missing; run just setup\n' >&2
    exit 1
  fi
  case $formatter in /*) ;; *) formatter=$PWD/$formatter ;; esac
  ./scripts/check-shfmt-version.sh "$formatter"
  # Captured rather than read from a process substitution, for the reason the
  # lint recipe above gives, and guarded on both halves for the reason it gives.
  sources="$(mktemp)" || {
    echo "format-check: could not create a scratch file for the source list" >&2
    exit 2
  }
  cleanup() {
    local status=$?
    if ! rm -f -- "$sources"; then
      echo "format-check: retained scratch path: $sources" >&2
      if ((status == 0)); then
        exit 2
      fi
    fi
    exit "$status"
  }
  trap cleanup EXIT
  ./scripts/list-shell-sources.sh --tabs -z >"$sources"
  tabs=()
  while IFS= read -r -d '' file; do
    tabs+=("$file")
  done <"$sources"
  ./scripts/list-shell-sources.sh --two-space -z >"$sources"
  two_space=()
  while IFS= read -r -d '' file; do
    two_space+=("$file")
  done <"$sources"
  command "$formatter" -d "${tabs[@]}"
  command "$formatter" -i 2 -d "${two_space[@]}"

[positional-arguments]
test *args:
  #!/usr/bin/env bash
  set -euo pipefail
  verbose=0
  patterns=()
  for arg in "$@"; do
    case $arg in
    -v | --verbose)
      verbose=1
      ;;
    '')
      printf 'test: empty pattern\n' >&2
      exit 64
      ;;
    -*)
      printf 'test: unknown option: %s\n' "$arg" >&2
      exit 64
      ;;
    *)
      patterns+=("$arg")
      ;;
    esac
  done
  # Captured rather than read from a process substitution, for the reason the
  # lint recipe above gives. The count floor below catches only a discovery
  # that returned nothing at all; a `git ls-files` that emits some paths and
  # then dies leaves the count non-zero and the run green over a suite set
  # nobody checked was complete.
  #
  # Guarded on both halves for the reason the lint recipe gives. This recipe is
  # the one where the unguarded form read worst: it printed `test: N suites
  # passed` and then exited 1, so the summary line and the verdict disagreed.
  suites="$(mktemp)" || {
    echo "test: could not create a scratch file for the suite list" >&2
    exit 2
  }
  cleanup() {
    local status=$?
    if ! rm -f -- "$suites"; then
      echo "test: retained scratch path: $suites" >&2
      if ((status == 0)); then
        exit 2
      fi
    fi
    exit "$status"
  }
  trap cleanup EXIT
  git ls-files -z -- '*-test.sh' >"$suites"
  selected=()
  count=0
  while IFS= read -r -d '' suite; do
    case $suite in
    .github/scripts/check-records-test.sh | \
      skills/tome-of-lore/assets/check-records-test.sh)
      continue
      ;;
    esac
    if ((${#patterns[@]})); then
      matched=0
      for pattern in "${patterns[@]}"; do
        case $suite in
        *"$pattern"*)
          matched=1
          break
          ;;
        esac
      done
      ((matched)) || continue
    fi
    selected[count]=$suite
    count=$((count + 1))
  done <"$suites"
  if ((count == 0)); then
    if ((${#patterns[@]})); then
      printf 'test: no suite matches: %s\n' "${patterns[*]}" >&2
    else
      printf 'test: no suites discovered\n' >&2
    fi
    exit 1
  fi
  run_suites() {
    local suite output status
    for suite in "$@"; do
      if ((verbose)); then
        printf '== %s\n' "$suite"
        "./$suite" </dev/null || return $?
      else
        printf 'run   %s\n' "$suite" >&2
        status=0
        output=$("./$suite" </dev/null 2>&1) || status=$?
        if ((status != 0)); then
          printf '== %s\n' "$suite" >&2
          printf '%s\n' "$output" >&2
          return "$status"
        fi
        printf 'ok   %s\n' "$suite"
      fi
    done
  }
  parallel=${ADEPT_CI_PARALLEL_TESTS:-0}
  unset ADEPT_CI_PARALLEL_TESTS
  if [[ $parallel == 1 ]] && ((count > 1 && !verbose && ${#patterns[@]} == 0)); then
    # Each worker owns a disjoint half. Reap both before reporting a result so
    # the CI gate cannot finish with a suite still running.
    split=$(((count + 1) / 2))
    run_suites "${selected[@]:0:split}" &
    first_pid=$!
    second_status=0
    run_suites "${selected[@]:split}" || second_status=$?
    wait "$first_pid" || exit $?
    ((second_status == 0)) || exit "$second_status"
  else
    run_suites "${selected[@]}"
  fi
  printf 'test: %s suites passed\n' "$count"
shape-check:
  ./scripts/check-skill-shape.sh

public-safety:
  ./scripts/check-public-safety.sh

scan-fault-check:
  ./scripts/check-scan-fault-discards.sh
ripgrep-config-check:
  ./scripts/check-ripgrep-config.sh

version-check:
  ./scripts/check-plugin-version.sh

plugin-check:
  #!/usr/bin/env bash
  set -euo pipefail
  # --strict fails on manifest warnings; directory advisories only affect
  # the exit status with --profile directory. Keep validation warning-free
  # under the repository rule and declare a version as required by ADR 0022.
  claude plugin validate ./ --strict
  # The validator reads the Claude manifests only. It passes green with
  # .mcp.json and .codex-plugin/plugin.json both unparseable, so without these
  # a typo in either ships and surfaces the next time someone runs Codex or
  # starts a server. Parseability plus the one cross-reference that can rot --
  # the skills path Codex is pointed at -- is the whole check; the rest of each
  # manifest's meaning belongs to its own harness.
  jq -e . .mcp.json >/dev/null
  jq -e . .codex-plugin/plugin.json >/dev/null
  skills_path="$(jq -r '.skills' .codex-plugin/plugin.json)"
  if [[ ! -d $skills_path ]]; then
    echo "plugin-check: .codex-plugin/plugin.json names a missing skills path: $skills_path" >&2
    exit 1
  fi

actions-check:
  ./scripts/check-actionlint.sh .github/workflows/
  # Mode selection and mode reporting live in the script, not here: a Justfile
  # recipe body is invisible to list-shell-sources.sh, so an inline branch would
  # be unseen by shellcheck and shfmt and could carry no suite. See ADR 0036.
  ./scripts/run-zizmor.sh .github/workflows/

commit-check: lint format-check public-safety scan-fault-check

push-check:
  ./scripts/verify-push.sh

verify: records commit-check shape-check ripgrep-config-check plugin-check version-check test actions-check
  prek run --all-files --stage pre-commit --dry-run

ci:
  #!/usr/bin/env bash
  set -euo pipefail
  just verify
