#!/usr/bin/env bash
set -euo pipefail

script="$(dirname "$0")/prepare-draft-release.sh"
tmpdir="$(mktemp -d)"
trap 'rm -rf "$tmpdir"' EXIT
cat >"$tmpdir/gh" <<'STUB'
#!/usr/bin/env bash
[[ "$*" == "api --include repos/example/action/releases/tags/v1.2.3" ]] || exit 2
printf '%s' "$GH_RESPONSE"
exit "$GH_STATUS"
STUB
chmod +x "$tmpdir/gh"
export PATH="$tmpdir:$PATH" GITHUB_REPOSITORY=example/action VERSION=v1.2.3

GH_STATUS=1 GH_RESPONSE=$'HTTP/2 404\n\n{}' "$script"
GH_STATUS=0 GH_RESPONSE=$'HTTP/2 200\n\n{"draft":true}' "$script"

if GH_STATUS=0 GH_RESPONSE=$'HTTP/2 200\n\n{"draft":false}' "$script" 2>"$tmpdir/error"; then
	echo "expected a published release to be rejected" >&2
	exit 1
fi
grep -Fq 'release v1.2.3 already exists and is published' "$tmpdir/error"

if GH_STATUS=1 GH_RESPONSE=$'HTTP/2 500\n\n{}' "$script" 2>"$tmpdir/error"; then
	echo "expected a failed lookup to stop the release" >&2
	exit 1
fi
grep -Fq 'HTTP/2 500' "$tmpdir/error"
