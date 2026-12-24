#!/usr/bin/env bash
set -euo pipefail

repo="${GITHUB_REPOSITORY:-}"
api_url="${GITHUB_API_URL:-https://api.github.com}"
token="${GITHUB_TOKEN:-}"

if [ -z "${repo}" ]; then
	echo "usage: GITHUB_REPOSITORY=<owner>/<repo> GITHUB_TOKEN=<token> $0" >&2
	exit 2
fi

if [ -z "${token}" ]; then
	echo "::error::GITHUB_TOKEN is required to preflight repository write permissions before creating a pull request." >&2
	exit 1
fi

repo_json="$(
	curl -fsSL \
		-H "Authorization: Bearer ${token}" \
		-H "Accept: application/vnd.github+json" \
		-H "X-GitHub-Api-Version: 2022-11-28" \
		"${api_url}/repos/${repo}"
)"

permissions="$(
	printf '%s' "${repo_json}" | ruby -e '
		require "json"
		data = JSON.parse(STDIN.read)
		repo = ENV.fetch("GITHUB_REPOSITORY")
		raise "repository response did not match the requested repository" unless data.is_a?(Hash) && repo.casecmp?(data["full_name"])
		unless data.key?("permissions")
			puts "unknown"
			exit
		end
		perms = data["permissions"]
		raise "repository permissions metadata was invalid" unless perms.is_a?(Hash)
		push = perms["push"]
		pull = perms["pull"]
		raise "repository permissions metadata was invalid" unless [true, false].include?(push) && [true, false].include?(pull)
		puts ["known", push, pull].join(" ")
	'
)" || {
	echo "::error::GitHub returned an invalid repository permissions response." >&2
	exit 1
}

read -r permission_state push_permission pull_permission <<<"${permissions}"

if [ "${permission_state}" = "unknown" ]; then
	echo "::notice::GitHub omitted repository permissions metadata. GitHub will evaluate write access when pushing changes and creating the pull request." >&2
	exit 0
fi

if [ "${permission_state}" != "known" ] || [ "${push_permission}" != "true" ] || [ "${pull_permission}" != "true" ]; then
	echo "::error::This action needs repository write access for both contents and pull requests. GitHub reported permissions.push=${push_permission} permissions.pull=${pull_permission}. Check contents: write and pull-requests: write in the calling workflow." >&2
	exit 1
fi
