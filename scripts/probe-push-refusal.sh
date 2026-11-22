#!/usr/bin/env bash
set -euo pipefail

probe_error() {
  printf 'ERROR: %s\n' "$1" >&2
  exit 2
}

repository=${1-}
branch=${2-develop}
if [[ $# -gt 2 || ! $repository =~ ^[A-Za-z0-9-]+/[A-Za-z0-9_.-]+$ ]]; then
  probe_error 'Usage: scripts/probe-push-refusal.sh <owner/repo> [branch]'
fi
case "$branch" in
  develop|main) ;;
  *) probe_error 'Branch must be develop or main.' ;;
esac

if ! checkout=$(mktemp -d 2>/dev/null); then
  probe_error 'Could not create a temporary checkout.'
fi
trap 'rm -rf -- "$checkout"' EXIT
trap 'exit 2' HUP INT TERM

unset GIT_DIR GIT_WORK_TREE GIT_COMMON_DIR GIT_INDEX_FILE GIT_NAMESPACE
unset GIT_AUTHOR_NAME GIT_AUTHOR_EMAIL GIT_COMMITTER_NAME GIT_COMMITTER_EMAIL
url="https://github.com/$repository.git"
target_ref="refs/heads/$branch"

if ! git clone --quiet --depth 1 --branch "$branch" --origin origin --no-tags \
  -- "$url" "$checkout" >/dev/null 2>&1; then
  probe_error "Could not clone $repository over HTTPS on $branch."
fi
if [[ $(git -C "$checkout" symbolic-ref -q HEAD 2>/dev/null) != "$target_ref" ||
  $(git -C "$checkout" remote get-url --push --all origin 2>/dev/null) != "$url" ]]; then
  probe_error 'The checkout or push destination does not match the requested branch and repository.'
fi

if ! base_commit_and_tree=$(git -C "$checkout" log -1 --format='%H %T' HEAD 2>/dev/null) ||
  ! git -C "$checkout" -c user.name='Push Refusal Probe' \
  -c user.email=push-refusal-probe@example.invalid \
  commit --allow-empty --only -m 'test: direct push must be refused' >/dev/null 2>&1 ||
  [[ $(git -C "$checkout" log -1 --format='%P %T' HEAD 2>/dev/null) != "$base_commit_and_tree" ]]; then
  probe_error 'Could not create and verify an empty probe commit.'
fi

if push_output=$(LC_ALL=C git -C "$checkout" -c remote.origin.mirror=false push \
  --no-follow-tags --recurse-submodules=no origin "HEAD:$target_ref" 2>&1); then
  printf 'FAIL: An empty commit landed on %s in %s and must be reverted through a PR.\n' \
    "$branch" "$repository" >&2
  exit 1
fi

if [[ $push_output =~ (^|[[:space:]])GH013([[:space:]:]|$) ||
  $push_output == *'repository rule violations'* ]]; then
  printf 'PASS: GitHub rules rejected the direct push to %s in %s.\n' "$branch" "$repository"
  exit 0
fi

probe_error "Push to $branch in $repository failed without a GitHub ruleset rejection."
