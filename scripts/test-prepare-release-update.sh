#!/usr/bin/env bash
set -euo pipefail

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
script="${script_dir}/prepare-release-update.sh"

expect_output() {
	local description="$1"
	local expected="$2"
	shift 2

	local output
	output="$("$@")"
	if [ "${output}" != "${expected}" ]; then
		echo "${description}: expected '${expected}', got '${output}'" >&2
		exit 1
	fi
}

expect_failure() {
	local description="$1"
	local expected="$2"
	shift 2

	local output
	local status
	set +e
	output="$("$@" 2>&1)"
	status=$?
	set -e
	if [ "${status}" -eq 0 ]; then
		echo "${description}: expected failure" >&2
		exit 1
	fi
	if ! grep -F -- "${expected}" <<<"${output}" >/dev/null; then
		echo "${description}: expected diagnostic containing '${expected}'" >&2
		printf '%s\n' "${output}" >&2
		exit 1
	fi
}

test_dispatch_values_take_precedence() {
	expect_output \
		"dispatch input precedence" \
		$'version=v1.2.3\nmode=dry-run' \
		env \
		DISPATCH_VERSION=v1.2.3 \
		INPUT_VERSION=v9.9.9 \
		DISPATCH_MODE=dry-run \
		INPUT_MODE=prepare-pr \
		"${script}"
}

test_manual_values_are_supported() {
	expect_output \
		"manual inputs" \
		$'version=v4.5.6\nmode=dry-run' \
		env INPUT_VERSION=v4.5.6 INPUT_MODE=dry-run "${script}"
}

test_default_mode_is_prepare_pr() {
	expect_output \
		"default mode" \
		$'version=v7.8.9\nmode=prepare-pr' \
		env INPUT_VERSION=v7.8.9 "${script}"
}

test_missing_version_is_rejected() {
	expect_failure \
		"missing version" \
		"version input is required" \
		env -u DISPATCH_VERSION -u INPUT_VERSION "${script}"
}

test_invalid_version_is_rejected() {
	expect_failure \
		"invalid version" \
		"version must use vMAJOR.MINOR.PATCH format: not-a-version" \
		env INPUT_VERSION=not-a-version "${script}"
}

test_invalid_mode_is_rejected() {
	expect_failure \
		"invalid mode" \
		"mode must be prepare-pr or dry-run: unsupported" \
		env INPUT_VERSION=v1.2.3 DISPATCH_MODE=unsupported "${script}"
}

test_dispatch_values_take_precedence
test_manual_values_are_supported
test_default_mode_is_prepare_pr
test_missing_version_is_rejected
test_invalid_version_is_rejected
test_invalid_mode_is_rejected
