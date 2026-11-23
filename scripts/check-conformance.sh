#!/usr/bin/env bash
set -euo pipefail

script_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=scripts/workspace-common.sh
source "$script_dir/workspace-common.sh"
workspace_init

require_file() {
  if [[ ! -f $1 ]]; then
    printf 'Missing %s. %s\n' "${1#"$workspace_root/"}" "${2:-Restore it or complete the repository scaffold.}"
    return 2
  fi
}

require_tool() {
  if ! command -v "$1" >/dev/null 2>&1; then
    printf 'Missing %s. Install it and rerun the check.\n' "$1"
    return 2
  fi
}

require_checkout() {
  require_tool git || return $?
  if ! is_checkout "$1"; then
    printf 'Missing Git checkout at %s. Run scripts/bootstrap.sh.\n' "${1#"$workspace_root/"}"
    return 2
  fi
}

require_verified_bundle() {
  if [[ $bundle_status != 0 ]]; then
    printf 'The policy bundle must pass its integrity check first. Restore the generated bundle.\n'
    return 2
  fi
}

read_policy_pin() {
  local uses workflow="$workspace_repo/.github/workflows/policy.yml@"
  require_file "$repo_path/.github/workflows/ci.yml" || return $?
  require_tool yq || return $?
  if ! uses=$(yq -r '.jobs.policy.uses // ""' "$repo_path/.github/workflows/ci.yml" 2>/dev/null) ||
    ! [[ $uses == "$workflow"* && ${uses#"$workflow"} =~ ^[0-9a-f]{40}$ ]]; then
    printf 'Pin the policy job to the workspace reusable workflow at a full commit SHA.\n'
    return 1
  fi
  printf '%s\n' "${uses#"$workflow"}"
}

check_policy_bundle() {
  local workflow='.github/workflows/policy.yml'
  local actual expected pin command_status
  if [[ ! -d $repo_path/.policy ]]; then
    printf 'Missing .policy/. Generate the bundle from the workspace with policy/sync.sh.\n'
    return 2
  fi
  require_tool shasum || return $?
  if [[ $kind == workspace ]]; then
    require_file "$workspace_root/$workflow" || return $?
    expected=$(policy_constant < "$workspace_root/$workflow") || return 2
  else
    pin=$(read_policy_pin) || { command_status=$?; printf '%s\n' "$pin"; return "$command_status"; }
    require_checkout "$workspace_root" || return $?
    if ! expected=$(git -C "$workspace_root" show "$pin:$workflow" 2>/dev/null | policy_constant); then
      printf 'Pinned %s is unavailable. Fetch workspace origin/develop and verify the pin.\n' "$workflow"
      return 2
    fi
  fi
  if ! [[ $expected =~ ^[0-9a-f]{64}$ ]]; then
    printf 'Restore a valid POLICY_BUNDLE_SHA256 in the referenced policy workflow.\n'
    return 1
  fi
  if ! actual=$(bundle_hash "$repo_path/.policy" 2>/dev/null); then
    printf 'Could not hash .policy/. Restore readable bundle files and rerun.\n'
    return 2
  fi
  if [[ $actual != "$expected" ]]; then
    printf 'Bundle hash mismatch. Regenerate .policy/ with policy/sync.sh from its pinned workspace revision.\n'
    return 1
  fi
}

check_pinned_sha() {
  local pin command_status
  pin=$(read_policy_pin) || { command_status=$?; printf '%s\n' "$pin"; return "$command_status"; }
  require_checkout "$workspace_root" || return $?
  if ! git -C "$workspace_root" show-ref --verify --quiet refs/remotes/origin/develop; then
    printf 'Missing workspace origin/develop. Fetch it before checking ancestry.\n'
    return 2
  fi
  if ! git -C "$workspace_root" cat-file -e "$pin^{commit}" 2>/dev/null; then
    if [[ $(git -C "$workspace_root" rev-parse --is-shallow-repository) == true ]]; then
      printf 'Pinned commit is unavailable in the shallow workspace checkout. Fetch full history.\n'
      return 2
    fi
    printf 'Pinned policy commit is unknown. Fetch workspace origin/develop and pin a commit from that history.\n'
    return 1
  fi
  check_ancestor "$workspace_root" "$pin" origin/develop 'Pin the policy workflow to a commit in workspace origin/develop.'
}

check_ancestor() {
  local path=$1 ancestor=$2 descendant=$3 fix=$4 command_status
  if git -C "$path" merge-base --is-ancestor "$ancestor" "$descendant" 2>/dev/null; then
    return 0
  else
    command_status=$?
  fi
  if [[ $command_status == 1 && $(git -C "$path" rev-parse --is-shallow-repository) == false ]]; then
    printf '%s\n' "$fix"
    return 1
  fi
  printf 'Could not determine Git ancestry. Fetch full history for both refs.\n'
  return 2
}

check_ci_contract() {
  local hook="$repo_path/.policy/hooks/check-ci-contract.sh" ci="$repo_path/.github/workflows/ci.yml"
  require_file "$ci" && require_file "$hook" && require_file "$repo_path/.policy/ci-required-jobs.txt" &&
    require_tool yq && require_verified_bundle || return $?
  if ! bash "$hook" "$ci" "$kind" >/dev/null 2>&1; then
    printf 'Fix the workflow reported by bash .policy/hooks/check-ci-contract.sh .github/workflows/ci.yml %s in this repo.\n' "$kind"
    return 1
  fi
}

check_required_files() {
  local file
  for file in AGENTS.md CLAUDE.md README.md lefthook.yml .claude/settings.json .policy/hooks/agent-guard.sh; do
    require_file "$repo_path/$file" || return $?
  done
  if [[ $(head -n 1 "$repo_path/CLAUDE.md") != '@AGENTS.md' ]]; then
    printf 'Set the first line of CLAUDE.md to @AGENTS.md.\n'
    return 1
  fi
  require_tool jq || return $?
  if ! jq -e 'any(.hooks.PreToolUse[]?.hooks[]?; .type == "command" and
      (.command | test("^\\s*(?:(?:bash|/bin/bash)\\s+)?\"?(?:\\$\\{?CLAUDE_PROJECT_DIR\\}?/|\\./|/[^\"[:space:]]*/)?[.]policy/hooks/agent-guard[.]sh\"?\\s*$")))' \
    "$repo_path/.claude/settings.json" >/dev/null 2>&1; then
    printf 'Wire .policy/hooks/agent-guard.sh into PreToolUse in .claude/settings.json.\n'
    return 1
  fi
}

check_hook() {
  require_file "$repo_path/lefthook.yml" && require_file "$repo_path/.policy/lefthook-base.yml" &&
    require_tool yq || return $?
  if ! yq -e '.extends | (select(tag == "!!seq") | .[]) // (select(tag == "!!str") | .) |
    select(. == ".policy/lefthook-base.yml" or . == "./.policy/lefthook-base.yml")' \
    "$repo_path/lefthook.yml" >/dev/null 2>&1; then
    printf 'Extend .policy/lefthook-base.yml from lefthook.yml.\n'
    return 1
  fi
}

check_branches() {
  local settings branches
  require_tool gh || return $?
  if ! settings=$(gh api "repos/$repo_name" --jq '[.default_branch, .private] | @tsv' 2>/dev/null) ||
    ! branches=$(gh api --paginate "repos/$repo_name/branches?per_page=100" --jq '.[].name' 2>/dev/null); then
    printf 'GitHub repository or branch metadata is unavailable. Authenticate gh with read access.\n'
    return 2
  fi
  if [[ $settings != $'develop\ttrue' ]] || ! grep -Fxq main <<< "$branches" || ! grep -Fxq develop <<< "$branches"; then
    printf 'Keep the repo private and both main and develop on GitHub. Set develop as the default branch.\n'
    return 1
  fi
}

check_rulesets() {
  local branch types rule lacking gaps=''
  # The branch rules endpoint lists only rules of active rulesets. A required_status_checks rule
  # counts only when it requires the check named required.
  local rules_filter='.[] | if .type == "required_status_checks"
    then select(any(.parameters.required_status_checks[]?; .context == "required")) | .type
    else .type end'
  require_tool gh || return $?
  for branch in main develop; do
    if ! types=$(gh api --paginate "repos/$repo_name/rules/branches/$branch?per_page=100" --jq "$rules_filter" 2>&1); then
      case "$types" in
        *'HTTP 403'*) printf 'GitHub rules for %s are inaccessible (HTTP 403). Check gh permissions.\n' "$branch" ;;
        *'HTTP 404'*) printf 'GitHub rules for %s are unavailable (HTTP 404). Check repository access.\n' "$branch" ;;
        *) printf 'GitHub rules for %s could not be read. Check gh authentication and connectivity.\n' "$branch" ;;
      esac
      return 2
    fi
    lacking=''
    for rule in 'non_fast_forward|force-push block' 'deletion|deletion block' 'pull_request|pull request rule' \
      'required_status_checks|required status check named required'; do
      if ! grep -Fxq "${rule%%|*}" <<< "$types"; then lacking="${lacking:+$lacking, }${rule#*|}"; fi
    done
    if [[ -n $lacking ]]; then gaps="${gaps:+$gaps; }$branch lacks $lacking"; fi
  done
  if [[ -n $gaps ]]; then
    printf 'Enable the missing active rulesets through the infrastructure repo (%s).\n' "$gaps"
    return 1
  fi
}

check_history() {
  local branch
  require_checkout "$repo_path" || return $?
  for branch in main develop; do
    if ! git -C "$repo_path" show-ref --verify --quiet "refs/remotes/origin/$branch"; then
      printf 'Missing origin/%s. Fetch the branch before checking history.\n' "$branch"
      return 2
    fi
  done
  check_ancestor "$repo_path" origin/main origin/develop 'Merge main back into develop through a pull request using a merge commit.'
}

check_api_contract() {
  local source frontend_hash backend_hash
  local contract='api/openapi/v1.json'
  if [[ -z $backend_path || -z $frontend_path ]]; then
    printf 'Missing a backend or frontend entry in .policy/repos.txt. Restore the repo manifest.\n'
    return 2
  fi
  require_file "$frontend_path/openapi/SOURCE" || return $?
  source=$(awk -F= '$1 == "source" { print $2 }' "$frontend_path/openapi/SOURCE") || return 2
  case "$source" in
    seed)
      printf 'The frontend still uses the seed in openapi/SOURCE. Run frontend/scripts/api-sync.sh once the backend contract lands.\n'
      return 2 ;;
    backend) ;;
    *)
      printf 'Set the frontend contract source to backend using frontend/scripts/api-sync.sh.\n'
      return 1 ;;
  esac
  require_file "$frontend_path/openapi/v1.json" && require_checkout "$backend_path" && require_tool shasum ||
    return $?
  if ! backend_hash=$(git -C "$backend_path" show "origin/develop:$contract" 2>/dev/null | sha256); then
    printf 'Missing %s at backend origin/develop. Fetch the backend develop branch after the contract lands.\n' "$contract"
    return 2
  fi
  frontend_hash=$(sha256 "$frontend_path/openapi/v1.json") || return 2
  if [[ $frontend_hash != "$backend_hash" ]]; then
    printf 'Frontend OpenAPI bytes differ from backend origin/develop. Run frontend/scripts/api-sync.sh.\n'
    return 1
  fi
}

check_docs_parity() {
  local hook="$repo_path/.policy/check-docs-parity.sh"
  require_file "$hook" && require_file "$repo_path/README.md" && require_file "$repo_path/AGENTS.md" &&
    require_file "$repo_path/docs/vi/_root/README.md" && require_file "$repo_path/docs/vi/_root/AGENTS.md" &&
    require_verified_bundle ||
    return $?
  if ! bash "$hook" "$repo_path" >/dev/null 2>&1; then
    printf 'Run bash .policy/check-docs-parity.sh . in this repo and refresh the reported Vietnamese translations.\n'
    return 1
  fi
}

require_dotnet_assets() {
  local project assets
  require_checkout "$repo_path" && require_file "$repo_path/AriadnevFeed.slnx" || return $?
  while IFS= read -r -d '' project; do
    assets="$repo_path/$(dirname "$project")/obj/project.assets.json"
    require_file "$assets" 'Run dotnet restore --locked-mode in this repo.' || return $?
  done < <(git -C "$repo_path" ls-files -z --cached --others --exclude-standard -- '*.csproj')
}

check_denied_packages() {
  local checker
  case "$kind" in
    dotnet) checker=tools/check-packages.sh ;;
    node) checker=scripts/check-packages.sh ;;
  esac
  require_file "$repo_path/$checker" && require_file "$repo_path/.policy/packages-denied.txt" || return $?
  case "$kind" in
    dotnet)
      require_tool dotnet && require_tool python3 && require_file "$repo_path/tools/check-nuget.py" &&
        require_dotnet_assets || return $? ;;
    node)
      require_tool pnpm && require_tool jq && require_file "$repo_path/package.json" &&
        require_file "$repo_path/pnpm-lock.yaml" && require_file "$repo_path/.policy/licences-allowed.txt" &&
        require_file "$repo_path/node_modules/.modules.yaml" 'Run pnpm install --frozen-lockfile in this repo.' ||
        return $? ;;
  esac
  require_verified_bundle || return $?
  if ! (cd "$repo_path" && bash "$checker") >/dev/null 2>&1; then
    printf 'Run bash %s in this repo and resolve the reported package failures.\n' "$checker"
    return 1
  fi
}

check_secrets() {
  require_checkout "$repo_path" && require_file "$repo_path/.policy/gitleaks.toml" &&
    require_tool gitleaks && require_verified_bundle || return $?
  local scan_status=0
  gitleaks detect --source "$repo_path" --config "$repo_path/.policy/gitleaks.toml" \
    --redact=100 --exit-code 10 --no-banner >/dev/null 2>&1 || scan_status=$?
  case "$scan_status" in
    0) ;;
    10)
      printf 'Gitleaks found a secret. Remove it and rotate the credential.\n'
      return 1 ;;
    *)
      printf 'Gitleaks could not scan this checkout. Check git history and the scanner configuration.\n'
      return 2 ;;
  esac
}

run_repo_check() {
  case "$1" in
    'Policy bundle') check_policy_bundle ;;
    'Pinned policy SHA') check_pinned_sha ;;
    'CI contract') check_ci_contract ;;
    'Required files') check_required_files ;;
    'Git hooks') check_hook ;;
    'Branches') check_branches ;;
    'Rulesets') check_rulesets ;;
    'History') check_history ;;
    'API contract') check_api_contract ;;
    'Document parity') check_docs_parity ;;
    'Denied packages') check_denied_packages ;;
    'Secrets') check_secrets ;;
  esac
}

run_check() {
  local name=$1 rule=$2 scope=${3:-all}
  local detail check_status=0
  if [[ $scope == child && $kind != workspace ]]; then scope=all; fi
  case " $scope " in
    *' all '*|*" $kind "*) ;;
    *) printf '%s | %s | %s | N/A | Outside repo scope\n' "$repo_name" "$name" "$rule"; return ;;
  esac
  detail=$(run_repo_check "$name") || check_status=$?
  case "$check_status" in
    0) detail='PASS' ;;
    2) detail=${detail:-'Check prerequisites unavailable. Complete the scaffold and rerun.'} ;;
    *) check_status=1; detail=${detail:-'Check failed. Inspect the repository and correct the violation.'} ;;
  esac
  printf '%s | %s | %s | %d | %s\n' "$repo_name" "$name" "$rule" "$check_status" "$detail"
  last_check_status=$check_status
  record_status "$check_status"
}

workspace_repo='' backend_path='' frontend_path=''
while read -r repo_name repo_rel kind; do
  [[ -n $repo_name && $repo_name != \#* ]] || continue
  case "$kind" in
    workspace) workspace_repo=$repo_name ;;
    dotnet) backend_path="$workspace_root/$repo_rel" ;;
    node) frontend_path="$workspace_root/$repo_rel" ;;
  esac
done < "$repo_manifest"

status=0
while read -r repo_name repo_rel kind; do
  [[ -n $repo_name && $repo_name != \#* ]] || continue
  repo_path="$workspace_root/$repo_rel"
  run_check 'Policy bundle' CORE-15
  bundle_status=$last_check_status
  run_check 'Pinned policy SHA' CORE-16 child
  run_check 'CI contract' CORE-16
  run_check 'Required files' DOC-01
  run_check 'Git hooks' CORE-03
  run_check 'Branches' CORE-02
  run_check 'Rulesets' CORE-04
  run_check 'History' CORE-04
  run_check 'API contract' API-09 'dotnet node'
  run_check 'Document parity' CORE-07
  run_check 'Denied packages' CORE-01 'dotnet node'
  run_check 'Secrets' CORE-06
done < "$repo_manifest"

exit "$status"
