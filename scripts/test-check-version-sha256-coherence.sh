#!/usr/bin/env bash
set -euo pipefail

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

make_fixture() {
	local version="$1"
	local checksum_entries="$2"
	local fixture_dir

	fixture_dir="$(mktemp -d)"
	mkdir -p "${fixture_dir}/scripts"
	cp "${script_dir}/check-version-sha256-coherence.sh" "${script_dir}/read-bundled-gitignore-version.sh" "${fixture_dir}/scripts/"
	chmod +x "${fixture_dir}/scripts/"*.sh
	printf 'inputs:\n  gitignore-version:\n    default: "%s"\n' "${version}" >"${fixture_dir}/action.yml"
	printf '%s\n' "${checksum_entries}" >"${fixture_dir}/bundled-binary.sha256"
	printf '%s\n' "${fixture_dir}"
}

run_helper() {
	local fixture_dir="$1"
	"${fixture_dir}/scripts/check-version-sha256-coherence.sh"
}

assert_output_contains() {
	local description="$1"
	local expected="$2"
	local output="$3"

	if ! grep -F -- "${expected}" <<<"${output}" >/dev/null; then
		echo "${description}: expected output to contain: ${expected}" >&2
		echo "${output}" >&2
		exit 1
	fi
}

test_accepts_coherent_entries() {
	local fixture_dir output status
	fixture_dir="$(make_fixture "v9.8.7" $'aaaaaaaa  gitignore-in-x86_64-unknown-linux-gnu-v9.8.7.tar.gz\nbbbbbbbb  gitignore-in-aarch64-unknown-linux-gnu-v9.8.7.tar.gz')"

	set +e
	output="$(run_helper "${fixture_dir}" 2>&1)"
	status=$?
	set -e
	rm -rf "${fixture_dir}"

	if [ "${status}" -ne 0 ]; then
		echo "${output}" >&2
		exit 1
	fi
	assert_output_contains "coherent entries" "OK: all 2 entries in bundled-binary.sha256 are coherent with v9.8.7" "${output}"
}

test_rejects_mismatched_entries() {
	local fixture_dir output status
	fixture_dir="$(make_fixture "v9.8.7" $'aaaaaaaa  gitignore-in-x86_64-unknown-linux-gnu-v9.8.7.tar.gz\nbbbbbbbb  gitignore-in-aarch64-unknown-linux-gnu-v9.8.6.tar.gz')"

	set +e
	output="$(run_helper "${fixture_dir}" 2>&1)"
	status=$?
	set -e
	rm -rf "${fixture_dir}"

	if [ "${status}" -eq 0 ]; then
		echo "expected mismatched entries to fail" >&2
		exit 1
	fi
	assert_output_contains "mismatched entries" "ERROR: version mismatch" "${output}"
	assert_output_contains "mismatched entries" "only 1 contain v9.8.7" "${output}"
}

test_rejects_empty_checksum_file() {
	local fixture_dir output status
	fixture_dir="$(make_fixture "v9.8.7" "")"

	set +e
	output="$(run_helper "${fixture_dir}" 2>&1)"
	status=$?
	set -e
	rm -rf "${fixture_dir}"

	if [ "${status}" -eq 0 ]; then
		echo "expected an empty checksum file to fail" >&2
		exit 1
	fi
	assert_output_contains "empty checksum file" "ERROR: ${fixture_dir}/bundled-binary.sha256 is empty" "${output}"
}

test_accepts_coherent_entries
test_rejects_mismatched_entries
test_rejects_empty_checksum_file
