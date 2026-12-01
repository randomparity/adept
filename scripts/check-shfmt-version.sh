#!/usr/bin/env bash
set -euo pipefail
EXPECTED_SHFMT_VERSION='3.14.1'
formatter=${1-}
if (($# > 1)) || { (($# == 1)) && [[ $formatter != /* ]]; }; then
	printf 'check-shfmt-version: usage: check-shfmt-version.sh [absolute-executable]\n' >&2
	exit 2
fi
if (($# == 0)); then
	if [[ $- == *h* ]]; then hash -r; fi
	if ! formatter=$(command -v shfmt); then
		printf 'check-shfmt-version: shfmt is missing; run just setup\n' >&2
		exit 1
	fi
	if [[ $(type -t shfmt) != file ]]; then
		printf '%s\n' \
			'check-shfmt-version: shfmt has a shell override; remove it and run just setup' >&2
		exit 1
	fi
	case $formatter in /*) ;; *) formatter=$PWD/$formatter ;; esac
fi
if [[ ! -f $formatter || ! -x $formatter ]]; then
	printf 'check-shfmt-version: %s is not an executable file; run just setup\n' "$formatter" >&2
	exit 1
fi
output=''
status=0
output=$(command "$formatter" --version 2>&1) || status=$?
if ((status != 0)); then
	printf 'check-shfmt-version: %s --version exited %s; run just setup\n' \
		"$formatter" "$status" >&2
	exit 1
fi
case $output in
"$EXPECTED_SHFMT_VERSION" | "v$EXPECTED_SHFMT_VERSION") exit 0 ;;
*)
	printf 'check-shfmt-version: expected shfmt %s at %s; run just setup and check PATH\n' \
		"$EXPECTED_SHFMT_VERSION" "$formatter" >&2
	exit 1
	;;
esac
