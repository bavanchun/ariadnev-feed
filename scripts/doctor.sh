#!/usr/bin/env bash
set -euo pipefail

script_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=scripts/workspace-common.sh
source "$script_dir/workspace-common.sh"
workspace_init

status=0

check_tool() {
  local tool=$1 repo=$2 expected=$3 pin_status=$4
  shift 4
  local output version comparable_version check_status detail
  if ! command -v "$tool" >/dev/null 2>&1; then
    check_status=1
    detail="missing from PATH. Install $tool ($expected)."
  elif ! output=$(read_tool_version "$tool" "$@" 2>/dev/null) ||
    ! [[ $output =~ ([0-9]+\.[0-9]+\.[0-9]+([-+][[:alnum:].-]+)?) ]]; then
    check_status=1
    detail="version unavailable. Install or activate $tool ($expected)."
  else
    version=${BASH_REMATCH[1]}
    comparable_version=${version%%+*}
    check_status=$pin_status
    case "$pin_status" in
      1) detail="$version. Invalid pin in $expected. Correct the version declaration." ;;
      2) detail="$version. Missing $expected. Complete the repository scaffold." ;;
      0)
        case "$expected" in
          'global.json') detail="$version (selected using global.json)" ;;
          *)
            if [[ $comparable_version == "$expected" || $comparable_version == "$expected".* ]]; then
              detail="$version"
            else
              check_status=1
              detail="$version does not match $expected. Install or activate the required version."
            fi ;;
        esac ;;
    esac
  fi
  printf '%s | %s | %d | %s\n' "$repo" "$tool" "$check_status" "$detail"
  record_status "$check_status"
}

read_pin() {
  local file=$1 format=$2
  local pin
  [[ -f $file ]] || return 2
  case "$format" in
    sdk)
      command -v jq >/dev/null || return 2
      jq -er '.sdk.version | strings | select(test("^[0-9]+\\.[0-9]+\\.[0-9]+(-[0-9A-Za-z.-]+)?$"))' "$file" 2>/dev/null ;;
    package-manager)
      command -v jq >/dev/null || return 2
      jq -er '.packageManager | strings | capture("^pnpm@(?<version>[0-9]+\\.[0-9]+\\.[0-9]+)(\\+sha[0-9]+\\.[a-fA-F0-9]+)?$").version' "$file" 2>/dev/null ;;
    *)
      pin=$(awk 'NF && $1 !~ /^#/ { print $1; exit }' "$file") || return 1
      pin=${pin#v}
      case "$format" in
        node) [[ $pin =~ ^[0-9]+(\.[0-9]+){0,2}$ ]] || return 1 ;;
        tofu) [[ $pin =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || return 1 ;;
      esac
      printf '%s\n' "$pin" ;;
  esac
}

read_tool_version() {
  local tool=$1
  shift
  if [[ $tool == dotnet && -d $repo_path ]]; then
    cd "$repo_path" || return 1
  fi
  "$@"
}

check_pinned_tool() {
  local file=$1 format=$2 tool=$3
  shift 3
  local pin pin_status=0
  if pin=$(read_pin "$repo_path/$file" "$format"); then
    if [[ $format == sdk ]]; then pin=$file; fi
  else
    pin_status=$?
    if [[ -f $repo_path/$file && $pin_status == 2 ]]; then
      pin='jq (required to read the version pin)'
    else
      pin=$file
      if [[ $pin_status != 2 ]]; then pin_status=1; fi
    fi
  fi
  check_tool "$tool" "$repo_name" "$pin" "$pin_status" "$@"
}

while read -r repo_name repo_rel kind; do
  [[ -n $repo_name && $repo_name != \#* ]] || continue
  repo_path="$workspace_root/$repo_rel"
  case "$kind" in
    workspace)
      check_tool git "$repo_name" 2 0 git --version
      check_tool gh "$repo_name" 2 0 gh --version
      check_tool docker "$repo_name" 29 0 docker --version
      check_tool yq "$repo_name" 4.54.3 0 yq --version
      check_tool lefthook "$repo_name" 2.2.2 0 lefthook version
      check_tool gitleaks "$repo_name" 8.30.1 0 gitleaks version ;;
    dotnet)
      check_pinned_tool global.json sdk dotnet dotnet --version
      check_tool aspire "$repo_name" 17.0.0 0 aspire --version
      check_tool k6 "$repo_name" 2.4.0 0 k6 version
      check_tool oasdiff "$repo_name" 1.39.0 0 oasdiff --version ;;
    node)
      check_pinned_tool .nvmrc node node node --version
      check_pinned_tool package.json package-manager pnpm env COREPACK_ENABLE_AUTO_PIN=0 npm_config_manage_package_manager_versions=false pnpm --version ;;
    opentofu)
      check_pinned_tool .opentofu-version tofu tofu tofu version ;;
  esac
done < "$repo_manifest"

exit "$status"
