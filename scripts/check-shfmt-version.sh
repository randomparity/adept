#!/usr/bin/env bash
set -euo pipefail
EXPECTED_SHFMT_VERSION='3.14.1'
if (($#)); then
	printf 'check-shfmt-version: usage: check-shfmt-version.sh\n' >&2
	exit 2
fi
formatter=''
if ! formatter=$(command -v shfmt); then
	printf 'check-shfmt-version: shfmt is missing; run just setup\n' >&2
	exit 1
fi
if [[ $(type -t shfmt) != file ]]; then
	printf 'check-shfmt-version: shfmt has a shell override; remove it and run just setup\n' >&2
	exit 1
fi
output=''
status=0
output=$("$formatter" --version 2>&1) || status=$?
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
