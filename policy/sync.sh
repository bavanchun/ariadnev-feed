#!/usr/bin/env bash
# Build the shared policy bundle into <target-repo-dir>/.policy/.
# Usage: policy/sync.sh <target-repo-dir>
#
# .policy/ gets exactly the files listed in BUNDLE below, plus two generated files:
#   CHECKSUMS  one line "<sha256>  <path>" per other file, sorted with LC_ALL=C
#   SOURCE     version=<policy/VERSION> and checksums_sha256=<sha256 of CHECKSUMS>
# The sha256 of CHECKSUMS is the bundle hash that .github/workflows/policy.yml compares with
# POLICY_BUNDLE_SHA256. The script writes only to <target>/.policy and refuses to run while
# policy/ or docs/rules/ has uncommitted changes in the workspace repo.
set -euo pipefail

script_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
root=$(cd "$script_dir/.." && pwd)

# <path inside .policy>|<source path relative to the workspace root>
BUNDLE="
core.md|docs/rules/00-core.md
hooks/check-commit-msg.sh|policy/hooks/check-commit-msg.sh
hooks/check-branch-name.sh|policy/hooks/check-branch-name.sh
hooks/check-ci-contract.sh|policy/hooks/check-ci-contract.sh
hooks/agent-guard.sh|policy/hooks/agent-guard.sh
hooks/pre-push/branch-name.sh|policy/hooks/pre-push/branch-name.sh
hooks/pre-push/protected-branches.sh|policy/hooks/pre-push/protected-branches.sh
check-docs-parity.sh|policy/check-docs-parity.sh
lefthook-base.yml|policy/lefthook-base.yml
gitleaks.toml|policy/gitleaks.toml
licences-allowed.txt|policy/licences-allowed.txt
licences-denied.txt|policy/licences-denied.txt
packages-denied.txt|policy/packages-denied.txt
ci-required-jobs.txt|policy/ci-required-jobs.txt
contracts/openapi-seed-v1.json|policy/contracts/openapi-seed-v1.json
repos.txt|policy/repos.txt
"

sha256_of() {
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum -- "$1" | cut -d' ' -f1
  else
    shasum -a 256 -- "$1" | cut -d' ' -f1
  fi
}

if [ "$#" -ne 1 ] || [ ! -d "$1" ]; then
  echo "usage: policy/sync.sh <target-repo-dir>   (the directory must exist)" >&2
  exit 2
fi
target=$(cd "$1" && pwd)

dirty=$(git -C "$root" status --porcelain -- policy docs/rules)
if [ -n "$dirty" ]; then
  echo "refusing to sync (CORE-15): policy/ or docs/rules/ has uncommitted changes; commit them first:" >&2
  printf '%s\n' "$dirty" >&2
  exit 1
fi

dest="$target/.policy"
rm -rf -- "$dest"
mkdir -p -- "$dest"

while IFS='|' read -r name source; do
  [ -n "$name" ] || continue
  if [ ! -f "$root/$source" ]; then
    echo "bundle source missing: $source" >&2
    exit 1
  fi
  mkdir -p -- "$dest/$(dirname "$name")"
  cp -- "$root/$source" "$dest/$name"
  case "$name" in *.sh) chmod 755 "$dest/$name" ;; esac
done <<EOF
$BUNDLE
EOF

checksums=$(
  cd "$dest"
  find . -type f | sed 's|^\./||' | LC_ALL=C sort |
    while IFS= read -r file; do
      printf '%s  %s\n' "$(sha256_of "$file")" "$file"
    done
)
printf '%s\n' "$checksums" >"$dest/CHECKSUMS"

version=$(tr -d '[:space:]' <"$root/policy/VERSION")
bundle_hash=$(sha256_of "$dest/CHECKSUMS")
printf 'version=%s\nchecksums_sha256=%s\n' "$version" "$bundle_hash" >"$dest/SOURCE"

printf 'policy bundle %s written to %s\nbundle hash (POLICY_BUNDLE_SHA256): %s\n' "$version" "$dest" "$bundle_hash"
