#!/usr/bin/env bash
set -euo pipefail

script_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=scripts/workspace-common.sh
source "$script_dir/workspace-common.sh"
workspace_init

status=0
while read -r repo_name repo_rel _; do
  [[ -n $repo_name && $repo_name != \#* ]] || continue
  repo_path="$workspace_root/$repo_rel"
  if ! is_checkout "$repo_path"; then
    if [[ $repo_rel == . || -e $repo_path ]]; then
      printf '%s | 1 | Not a Git checkout. Move the existing path or restore the repository.\n' "$repo_name" >&2
      record_status 1
      continue
    fi
    if ! gh repo clone "$repo_name" "$repo_path" -- --branch develop; then
      printf '%s | 1 | Clone failed. Check GitHub access and confirm the develop branch exists.\n' "$repo_name" >&2
      record_status 1
      continue
    fi
  fi

  if [[ ! -f $repo_path/lefthook.yml ]]; then
    printf '%s | 2 | Missing lefthook.yml. Hooks can be installed after the scaffold lands.\n' "$repo_name"
    record_status 2
  elif ! (cd "$repo_path" && lefthook install); then
    printf '%s | 1 | Hook installation failed. Install lefthook and check the hook configuration.\n' "$repo_name" >&2
    record_status 1
  fi
done < "$repo_manifest"

doctor_status=0
(cd "$workspace_root" && WORKSPACE_ROOT="$workspace_root" bash "$script_dir/doctor.sh") || doctor_status=$?
record_status "$doctor_status"
exit "$status"
