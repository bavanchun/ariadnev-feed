#!/usr/bin/env bash
# Regression tests for the Rulesets row of scripts/check-conformance.sh. A fake `gh` serves
# canned branch rules, so the tests run offline. Needs jq.
# Usage: scripts/test-conformance-rulesets.sh
set -euo pipefail

root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
if ! command -v jq >/dev/null 2>&1; then
  printf 'Missing jq. Install it and rerun the tests.\n' >&2
  exit 2
fi

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
mkdir -p "$tmp/bin" "$tmp/workspace/.policy" "$tmp/rules"
printf 'example/repo . workspace\n' >"$tmp/workspace/.policy/repos.txt"

# Serves $FAKE_RULES/<branch>.json for `gh api [--paginate] repos/<repo>/rules/branches/<branch>[?...] --jq <expr>`.
cat >"$tmp/bin/gh" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
path='' expression='.'
while [[ $# -gt 0 ]]; do
  case "$1" in
    api | --paginate) ;;
    --jq) shift; expression=$1 ;;
    *) path=$1 ;;
  esac
  shift
done
case "$path" in
  repos/*/rules/branches/*)
    branch=${path##*/rules/branches/}
    branch=${branch%%\?*}
    jq -r "$expression" "$FAKE_RULES/$branch.json" ;;
  *) echo "HTTP 404" >&2; exit 1 ;;
esac
EOF
chmod +x "$tmp/bin/gh"

rule_set() { # rule_set <json array of rule types> <required status check contexts as a json array>
  jq -n --argjson types "$1" --argjson contexts "$2" '
    [$types[] | if . == "required_status_checks"
      then {type: ., parameters: {required_status_checks: [$contexts[] | {context: .}]}}
      else {type: .} end]'
}

all_rules='["deletion","non_fast_forward","pull_request","required_status_checks"]'
failures=0

rulesets_row() {
  PATH="$tmp/bin:$PATH" FAKE_RULES="$tmp/rules" WORKSPACE_ROOT="$tmp/workspace" \
    bash "$root/scripts/check-conformance.sh" 2>/dev/null | grep -F '| Rulesets |' || true
}

expect() { # expect <description> <want status column> <want text in detail, may be empty>
  local row status
  row=$(rulesets_row)
  status=$(awk -F ' [|] ' '{print $4}' <<<"$row")
  if [[ $status == "$2" && $row == *"$3"* ]]; then
    printf 'PASS: %s\n' "$1"
  else
    printf 'FAIL: %s (want status %s containing "%s"; got: %s)\n' "$1" "$2" "$3" "$row" >&2
    failures=$((failures + 1))
  fi
}

both() { # both <json file content> writes the same rules for main and develop
  printf '%s\n' "$1" >"$tmp/rules/main.json"
  printf '%s\n' "$1" >"$tmp/rules/develop.json"
}

both "$(rule_set "$all_rules" '["required"]')"
expect 'all four rules on both branches pass' 0 PASS

both "$(rule_set '["deletion","non_fast_forward","required_status_checks"]' '["required"]')"
expect 'a missing pull_request rule is reported' 1 'pull request rule'

both "$(rule_set '["deletion","non_fast_forward","pull_request"]' '[]')"
expect 'a missing required_status_checks rule is reported' 1 'required status check named required'

both "$(rule_set "$all_rules" '["build"]')"
expect 'a required_status_checks rule without the context required is reported' 1 'required status check named required'

both "$(rule_set "$all_rules" '[]')"
expect 'a required_status_checks rule with no contexts is reported' 1 'required status check named required'

both "$(rule_set '["pull_request","required_status_checks"]' '["required"]')"
expect 'missing force-push and deletion protection is still reported' 1 'force-push block'

rule_set "$all_rules" '["required"]' >"$tmp/rules/main.json"
rule_set '["deletion","non_fast_forward","pull_request"]' '[]' >"$tmp/rules/develop.json"
expect 'a gap on develop only is reported and names develop' 1 'develop'

if [[ $failures -gt 0 ]]; then
  printf '%d check(s) failed\n' "$failures" >&2
  exit 1
fi
