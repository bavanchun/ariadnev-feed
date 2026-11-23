#!/usr/bin/env bash
set -euo pipefail

probe="$(dirname "${BASH_SOURCE[0]}")/probe-push-refusal.sh"
export GIT_ALLOW_PROTOCOL=

assert_rejected() {
  local description=$1 expected=$2 output status=0
  shift 2
  output=$(bash "$probe" "$@" 2>&1) || status=$?
  if [[ $status != 2 || $output != *"$expected"* ]]; then
    printf 'FAIL: %s (exit %s)\n%s\n' "$description" "$status" "$output" >&2
    exit 1
  fi
  printf 'PASS: %s\n' "$description"
}

assert_rejected 'missing repository is refused' 'Usage: scripts/probe-push-refusal.sh'
assert_rejected 'unsupported branch is refused' 'Branch must be develop or main.' owner/repo feature/test
