#!/usr/bin/env bash
set -euo pipefail

workspace_init() {
  workspace_root=${WORKSPACE_ROOT:-"$script_dir/.."}
  if ! workspace_root=$(cd "$workspace_root" 2>/dev/null && pwd -P); then
    printf 'Workspace directory is unavailable. Set WORKSPACE_ROOT to the workspace checkout.\n' >&2
    return 2
  fi
  repo_manifest="$workspace_root/.policy/repos.txt"
  if [[ ! -f "$repo_manifest" ]]; then
    printf 'Missing .policy/repos.txt. Restore the generated workspace policy bundle.\n' >&2
    return 2
  fi
}

is_checkout() {
  local prefix
  prefix=$(git -C "$1" rev-parse --show-prefix 2>/dev/null) && [[ -z "$prefix" ]]
}

sha256() {
  shasum -a 256 -- "$@" | awk '{print $1}'
}

bundle_hash() (
  cd "$1" || return 1
  find . -type f ! -path './CHECKSUMS' ! -path './SOURCE' | sed 's|^\./||' | LC_ALL=C sort |
    while IFS= read -r file; do
      hash=$(sha256 "$file") || exit 1
      printf '%s  %s\n' "$hash" "$file"
    done | sha256
)

policy_constant() {
  awk '$1 == "POLICY_BUNDLE_SHA256:" { print $2 }'
}

record_status() {
  case "$1" in
    0) ;;
    2) if [[ $status == 0 ]]; then status=2; fi ;;
    *) status=1 ;;
  esac
}
