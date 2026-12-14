#!/usr/bin/env bash
set -euo pipefail

version="${DISPATCH_VERSION:-${INPUT_VERSION:-}}"
if [ -z "${version}" ]; then
	echo "version input is required" >&2
	exit 1
fi
if ! [[ "${version}" =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
	echo "version must use vMAJOR.MINOR.PATCH format: ${version}" >&2
	exit 1
fi

mode="${DISPATCH_MODE:-${INPUT_MODE:-prepare-pr}}"
case "${mode}" in
prepare-pr | dry-run)
	;;
*)
	echo "mode must be prepare-pr or dry-run: ${mode}" >&2
	exit 1
	;;
esac

printf 'version=%s\n' "${version}"
printf 'mode=%s\n' "${mode}"
