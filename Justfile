set shell := ["bash", "-eu", "-o", "pipefail", "-c"]

# The suite patterns `just ci <shard>` runs apart from the rest. The `rest` shard is the
# complement of both, so a suite named in neither still runs.
isolation_suites := "git-fixture-isolation"
fixture_suites := "collect-telemetry publish-forge-review publish-handoff"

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
  pre_commit="$(git rev-parse --git-path hooks/pre-commit)"
  hook_dir="${pre_commit%/*}"
  destination="$hook_dir/pre-push"
  source='scripts/pre-push-hook'
  ./scripts/setup-pre-commit.sh "$pre_commit"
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
    # cmp reads bytes only, and a shipped script that lost its execute bit cannot run.
    # The profiles are sourced, so theirs does not matter.
    if [[ $asset != profiles/* && -x $root_asset && ! -x $skill_asset ]]; then
      echo "record gate mismatch: $skill_asset is not executable; run chmod +x on it" >&2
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
  except=0
  patterns=()
  for arg in "$@"; do
    case $arg in
    -v | --verbose)
      verbose=1
      ;;
    --except)
      except=1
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
  if ((except && ${#patterns[@]} == 0)); then
    printf 'test: --except needs a pattern\n' >&2
    exit 64
  fi
  # Captured rather than read from a process substitution, for the reason the
  # lint recipe above gives. The count floor below catches only a discovery
  # that returned nothing at all; a `git ls-files` that emits some paths and
  # then dies leaves the count non-zero and the run green over a suite set
  # nobody checked was complete.
  #
  # Guarded on both halves for the reason the lint recipe gives. This recipe is
  # the one where the unguarded form read worst: it printed `test: N suites
  # passed` and then exited 1, so the summary line and the verdict disagreed.
  # One scratch directory holds the suite list, the worker pool's token FIFO and
  # each suite's captured output and status.
  scratch="$(mktemp -d)" || {
    echo "test: could not create a scratch directory" >&2
    exit 2
  }
  cleanup() {
    local status=$?
    if ! rm -Rf -- "$scratch"; then
      echo "test: retained scratch path: $scratch" >&2
      if ((status == 0)); then
        exit 2
      fi
    fi
    exit "$status"
  }
  trap cleanup EXIT
  suites=$scratch/suites
  # With -t, Git prefixes each path with a status and a space. '?' marks
  # suites that would disappear in a fresh checkout.
  git ls-files -t -z --cached --others --exclude-standard -- '*-test.sh' >"$suites"
  selected=()
  count=0
  while IFS= read -r -d '' entry; do
    suite=${entry#* }
    case $suite in
    .github/scripts/check-records-test.sh | \
      skills/tome-of-lore/assets/check-records-test.sh)
      continue
      ;;
    esac
    if [[ $entry == '? '* ]]; then
      printf 'test: untracked suite, stage it with git add -- %q\n' "$suite" >&2
      exit 1
    fi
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
      ((matched != except)) || continue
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
  # Suites are independent processes, so the quiet run is a worker pool:
  # ADEPT_TEST_JOBS suites at a time, defaulting to the online CPU count. One
  # job is the serial run -- suites in order, nothing started after a failure.
  run_pool() {
    jobs=${ADEPT_TEST_JOBS:-$(getconf _NPROCESSORS_ONLN)}
    case $jobs in
    '' | 0* | *[!0-9]*)
      printf 'test: ADEPT_TEST_JOBS must be a positive integer: %s\n' "$jobs" >&2
      exit 64
      ;;
    esac
    run_suite() { # index suite
      local status=0
      printf 'run   %s\n' "$2" >&2
      "./$2" </dev/null >"$scratch/$1.out" 2>&1 3>&- || status=$?
      if ((status != 0)); then
        : >"$scratch/failed"
      fi
      printf '%s\n' "$status" >"$scratch/$1.status"
      if ((status == 0)); then
        printf 'ok   %s\n' "$2"
      fi
    }
    # The FIFO holds one line per free worker: taking a line claims a slot and a
    # finished suite writes its line back. Bash 3.2 has no `wait -n`.
    mkfifo "$scratch/slots"
    exec 3<>"$scratch/slots"
    index=0
    while ((index < jobs && index < count)); do
      printf '\n' >&3
      index=$((index + 1))
    done
    index=0
    for suite in "${selected[@]}"; do
      IFS= read -r -u 3 slot
      if [[ -e $scratch/failed ]]; then
        break
      fi
      {
        run_suite "$index" "$suite" || :
        printf '\n' >&3
      } &
      index=$((index + 1))
    done
    # Reap every worker before reporting so the gate cannot finish with a suite
    # still running. A worker's own verdict is its status file, read below.
    wait
    launched=$index
    failed_status=0
    index=0
    while ((index < launched)); do
      if ! status=$(<"$scratch/$index.status") || [[ -z $status ]]; then
        printf 'test: no status recorded for %s\n' "${selected[index]}" >&2
        exit 2
      fi
      if ((status != 0)); then
        printf '== %s\n' "${selected[index]}" >&2
        cat "$scratch/$index.out" >&2
        if ((failed_status == 0)); then
          failed_status=$status
        fi
      fi
      index=$((index + 1))
    done
    if ((failed_status != 0)); then
      exit "$failed_status"
    fi
  }
  if ((verbose)); then
    for suite in "${selected[@]}"; do
      printf '== %s\n' "$suite"
      "./$suite" </dev/null
    done
  else
    run_pool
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

# Everything `verify` runs except the discovered suites. CI's shards run this recipe and
# never `verify` itself, so a new gate belongs here.
gates: records commit-check shape-check ripgrep-config-check plugin-check version-check actions-check
  prek run --all-files --stage pre-commit --dry-run

verify: gates test

# With no argument, the whole of `verify`. The three named shards partition it so a slow
# runner OS can spread it over several machines.
ci shard="all":
  #!/usr/bin/env bash
  set -euo pipefail
  shard={{ quote(shard) }}
  case $shard in
  all) just verify ;;
  gates)
    just gates
    just test {{ isolation_suites }}
    ;;
  fixtures) just test {{ fixture_suites }} ;;
  rest) just test --except {{ isolation_suites }} {{ fixture_suites }} ;;
  *)
    printf 'ci: unknown shard: %s (expected all, gates, fixtures or rest)\n' "$shard" >&2
    exit 64
    ;;
  esac
