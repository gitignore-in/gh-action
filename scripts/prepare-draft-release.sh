#!/usr/bin/env bash
set -euo pipefail

set +e
response_with_headers="$(gh api --include "repos/${GITHUB_REPOSITORY}/releases/tags/${VERSION}")"
status=$?
set -e

if [ "${status}" -ne 0 ]; then
	http_status="$(printf '%s' "${response_with_headers}" | head -1 | tr -d '\r' | awk '{print $2}')"
	if [ "${http_status}" = "404" ]; then
		exit 0
	fi
	printf '%s\n' "${response_with_headers}" >&2
	exit "${status}"
fi

release_json="$(printf '%s' "${response_with_headers}" | sed '1,/^$/d')"
is_draft="$(printf '%s' "${release_json}" | jq -r '.draft')"
if [ "${is_draft}" = "true" ]; then
	exit 0
fi
echo "release ${VERSION} already exists and is published; choose a new version" >&2
exit 1
