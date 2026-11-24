#!/usr/bin/env bash
# Regression tests for the shared policy checks: the commit message check, the CI contract check
# and the pre-push git hooks. Needs git, yq, lefthook and jq.
# Usage: scripts/test-policy-hooks.sh        (tests policy/; set POLICY_DIR to test another copy)
set -euo pipefail

root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
policy=${POLICY_DIR:-$root/policy}
commit_hook="$policy/hooks/check-commit-msg.sh"
contract_hook="$policy/hooks/check-ci-contract.sh"
workspace_ci="$root/.github/workflows/ci.yml"
policy_workflow="$root/.github/workflows/policy.yml"
export GIT_ALLOW_PROTOCOL=file

for tool in git yq jq lefthook; do
  if ! command -v "$tool" >/dev/null 2>&1; then
    printf 'Missing %s. Install it and rerun the tests.\n' "$tool" >&2
    exit 2
  fi
done

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
failures=0

status_of() {
  local code=0
  "$@" >/dev/null 2>&1 || code=$?
  printf '%s' "$code"
}

expect() {
  local description=$1 want=$2 got=$3
  if [[ $got == "$want" ]]; then
    printf 'PASS: %s\n' "$description"
  else
    printf 'FAIL: %s (exit %s, want %s)\n' "$description" "$got" "$want" >&2
    failures=$((failures + 1))
  fi
}

# ---- commit message check ------------------------------------------------------------------

# A pull request title or a commit message from CI arrives on stdin: no exemption applies.
title_check() { printf '%s' "$1" | bash "$commit_hook"; }
# The commit-msg git hook passes a file and asks for git's own merge subjects to be accepted.
hook_check() {
  printf '%s\n' "$1" >"$tmp/message"
  bash "$commit_hook" --allow-git-merge "$tmp/message"
}

expect 'title: conventional subject is accepted' 0 "$(status_of title_check 'feat(feed): add the parser')"
expect 'title: a Merge subject is rejected' 1 "$(status_of title_check 'Merge the new feed parser')"
expect 'title: git merge subject gets no exemption' 1 "$(status_of title_check "Merge branch 'main' into develop")"
expect 'title: a Revert subject is rejected' 1 "$(status_of title_check 'Revert "feat: add the parser"')"
expect 'hook: conventional subject is accepted' 0 "$(status_of hook_check 'fix: handle empty feeds')"
expect 'hook: git merge of main into develop is accepted' 0 "$(status_of hook_check "Merge branch 'main' into develop")"
expect 'hook: git merge of a remote branch is accepted' 0 \
  "$(status_of hook_check "Merge remote-tracking branch 'origin/main' into develop")"
expect 'hook: hand-written Merge subject is rejected' 1 "$(status_of hook_check 'Merge the new feed parser')"
expect 'hook: a Revert subject is rejected' 1 "$(status_of hook_check 'Revert "feat: add the parser"')"
expect 'hook: merge subject with an AI trailer is rejected' 1 \
  "$(status_of hook_check "$(printf "Merge branch 'main' into develop\n\nCo-authored-by: Claude <noreply@anthropic.com>")")"
expect 'hook: merge subject with a robot marker is rejected' 1 \
  "$(status_of hook_check "$(printf "Merge branch 'main' into develop\n\n🤖 done")")"
expect 'hook: merge subject with a rule code is rejected' 1 \
  "$(status_of hook_check "$(printf "Merge branch 'main' into develop\n\nFixes CORE-04")")"
expect 'hook: merge subject naming a phase is rejected' 1 \
  "$(status_of hook_check "Merge branch 'feature/phase-3' into develop")"

pad94=$(printf '%94s' '' | tr ' ' 'a')
s100="feat: ${pad94}"
s101="${s100}a"
pad40=$(printf '%40s' '' | tr ' ' 'a')
pad48=$(printf '%48s' '' | tr ' ' 'a')
s101_mid="feat: ${pad40} (#17) ${pad48}"

expect 'title: 100-character subject is accepted' 0 "$(status_of title_check "$s100")"
expect 'title: 101-character subject is rejected' 1 "$(status_of title_check "$s101")"
expect 'title: 100-character subject with one trailing squash suffix is accepted' 0 \
  "$(status_of title_check "${s100} (#17)")"
expect 'title: 101-character subject with one trailing squash suffix is rejected' 1 \
  "$(status_of title_check "${s101} (#17)")"
expect 'title: 101-character subject with mid-subject squash suffix is rejected' 1 \
  "$(status_of title_check "$s101_mid")"
expect 'title: 100-character subject with two trailing squash suffixes is rejected' 1 \
  "$(status_of title_check "${s100} (#17) (#18)")"

lefthook_commit_run=$(yq '.commit-msg.commands.commit-message.run' "$policy/lefthook-base.yml")
expect 'wiring: the commit-msg hook asks for git merge subjects to be accepted' 0 \
  "$(status_of grep -Fq -- '--allow-git-merge' <<<"$lefthook_commit_run")"
pr_title_run=$(yq '.jobs.policy.steps[] | select(.name == "Check pull request title") | .run' "$policy_workflow")
expect 'wiring: the pull request title step has no exemption' 1 \
  "$(status_of grep -Fq -- '--allow-git-merge' <<<"$pr_title_run")"

# ---- CI contract check ---------------------------------------------------------------------

contract_check() {
  local file="$tmp/ci.yml"
  cp "$workspace_ci" "$file"
  if [[ -n $1 ]]; then yq -i "$1" "$file"; fi
  bash "$contract_hook" "$file" workspace
}
read -r strong_step <<'STEP'
printf '%s\n' "$RESULTS" | jq -e 'all(. == "success")'
STEP
read -r echo_step <<'STEP'
echo "$RESULTS" | jq -e 'all(. == "success")'
STEP
read -r weak_step <<'STEP'
echo "${{ toJSON(needs.*.result) }} success"
STEP

expect 'contract: the workspace workflow is accepted' 0 "$(status_of contract_check '')"
expect 'contract: the echo form of the required step is accepted' 0 \
  "$(V=$echo_step status_of contract_check '.jobs.required.steps[0].run = strenv(V)')"
expect 'contract: a required step that never fails is rejected' 1 \
  "$(V=$weak_step status_of contract_check '.jobs.required.steps[0].run = strenv(V) | del(.jobs.required.steps[0].env)')"
expect 'contract: a required step ending in || true is rejected' 1 \
  "$(V="$strong_step || true" status_of contract_check '.jobs.required.steps[0].run = strenv(V)')"
expect 'contract: a required step reading a fixed value is rejected' 1 \
  "$(status_of contract_check '.jobs.required.steps[0].env.RESULTS = "success"')"
expect 'contract: a required step with an extra env key is rejected' 1 \
  "$(status_of contract_check '.jobs.required.steps[0].env.PATH = "/nonexistent"')"
expect 'contract: a required step with a condition is rejected' 1 \
  "$(status_of contract_check '.jobs.required.steps[0].if = "false"')"
expect 'contract: a required step with a custom shell is rejected' 1 \
  "$(status_of contract_check '.jobs.required.steps[0].shell = "true {0}"')"
expect 'contract: continue-on-error on a required step is rejected' 1 \
  "$(status_of contract_check '.jobs.required.steps[0].continue-on-error = true')"
expect 'contract: continue-on-error on the required job is rejected' 1 \
  "$(status_of contract_check '.jobs.required.continue-on-error = true')"
expect 'contract: continue-on-error on another job is rejected' 1 \
  "$(status_of contract_check '.jobs.docs.continue-on-error = true')"
expect 'contract: continue-on-error on another job step is rejected' 1 \
  "$(status_of contract_check '.jobs.docs.steps[1].continue-on-error = true')"
expect 'contract: a default shell is rejected' 1 \
  "$(status_of contract_check '.defaults.run.shell = "true {0}"')"
expect 'contract: pull_request types closed only is rejected' 1 \
  "$(status_of contract_check '.on.pull_request.types = ["closed"]')"
expect 'contract: pull_request types without reopened is rejected' 1 \
  "$(status_of contract_check '.on.pull_request.types = ["opened", "synchronize"]')"
expect 'contract: pull_request types with the three required are accepted' 0 \
  "$(status_of contract_check '.on.pull_request.types = ["opened", "synchronize", "reopened", "ready_for_review"]')"
draft_gate="github.event_name != 'pull_request' || github.event.pull_request.draft == false"
expect 'contract: draft-PR gate on another job is accepted' 0 \
  "$(V="$draft_gate" status_of contract_check '.jobs.docs.if = strenv(V)')"
expect 'contract: arbitrary job-level if on another job is rejected' 1 \
  "$(status_of contract_check '.jobs.docs.if = "false"')"
expect 'contract: draft-gated always() on required is accepted' 0 \
  "$(V="always() && (${draft_gate})" status_of contract_check '.jobs.required.if = strenv(V)')"
expect 'contract: arbitrary if on required without always() is rejected' 1 \
  "$(status_of contract_check '.jobs.required.if = "github.event.pull_request.draft == false"')"

kind_check() {
  cp "$workspace_ci" "$tmp/ci.yml"
  bash "$contract_hook" "$tmp/ci.yml" --repo "$1"
}
expect 'contract: the repo kind comes from the repo list (workspace)' 0 "$(status_of kind_check bavanchun/ariadnev-feed)"
expect 'contract: another repo is held to its own kind' 1 "$(status_of kind_check bavanchun/ariadnev-feed-backend)"
expect 'contract: an unlisted repo is refused' 2 "$(status_of kind_check someone/else)"
contract_step=$(yq '.jobs.policy.steps[] | select(.name == "Check the CI contract")' "$policy_workflow")
expect 'wiring: the contract step uses the calling repo name, not a caller input' 0 \
  "$(status_of grep -Fq -- '--repo' <<<"$contract_step")"
expect 'wiring: the contract step reads no input' 1 "$(status_of grep -Fq 'inputs.' <<<"$contract_step")"

# ---- licence allow list --------------------------------------------------------------------

tier_has_line() { # tier_has_line <tier> <exact line>
  awk -v tier="[$1]" '/^\[/ { current = $0; next } current == tier && $0 == line { found = 1 } END { exit !found }' \
    line="$2" "$policy/licences-allowed.txt"
}
for tier in library standalone; do
  expect "licences: the $tier tier lists the Apache-2.0 WITH LLVM-exception pair" 0 \
    "$(status_of tier_has_line "$tier" 'Apache-2.0 WITH LLVM-exception')"
  expect "licences: the $tier tier does not list a bare LLVM-exception" 1 \
    "$(status_of tier_has_line "$tier" 'LLVM-exception')"
done

# ---- pre-push hooks ------------------------------------------------------------------------

work="$tmp/work"
git init -q --bare "$tmp/remote.git"
git clone -q "$tmp/remote.git" "$work" 2>/dev/null
git -C "$work" config user.email test@example.invalid
git -C "$work" config user.name test
mkdir -p "$work/.policy"
cp -R "$policy/." "$work/.policy/"
printf 'extends:\n  - .policy/lefthook-base.yml\n' >"$work/lefthook.yml"
git -C "$work" add -A
git -C "$work" commit -q -m 'chore: seed'
git -C "$work" push -q origin HEAD:refs/heads/seed
git -C "$tmp/remote.git" symbolic-ref HEAD refs/heads/seed
git -C "$work" fetch -q origin
git -C "$work" remote set-head origin -a >/dev/null
(cd "$work" && lefthook install >/dev/null 2>&1)

remote_has() { git -C "$tmp/remote.git" show-ref --verify --quiet "refs/heads/$1"; }
push_check() { (cd "$work" && git push -q origin "$@"); }

git -C "$work" checkout -q -b my-branch
git -C "$work" commit -q --allow-empty -m 'chore: probe'
expect 'pre-push: a badly named branch with only empty commits is rejected' 1 "$(status_of push_check my-branch)"
expect 'pre-push: the badly named branch did not reach the remote' 1 "$(status_of remote_has my-branch)"

echo change >"$work/change.txt"
git -C "$work" add change.txt
git -C "$work" commit -q -m 'chore: change a file'
expect 'pre-push: a badly named branch that changes a file is rejected' 1 "$(status_of push_check my-branch)"

git -C "$work" checkout -q -b chore/empty-only origin/seed
git -C "$work" commit -q --allow-empty -m 'chore: empty only'
expect 'pre-push: a well named branch with only empty commits is accepted' 0 "$(status_of push_check chore/empty-only)"
expect 'pre-push: the well named branch reached the remote' 0 "$(status_of remote_has chore/empty-only)"
expect 'pre-push: pushing to develop is rejected for empty commits' 1 \
  "$(status_of push_check HEAD:refs/heads/develop)"
expect 'pre-push: pushing to main is rejected for empty commits' 1 "$(status_of push_check HEAD:refs/heads/main)"
expect 'pre-push: develop did not reach the remote' 1 "$(status_of remote_has develop)"

# The commit-msg hook sees git's own merge subject.
git -C "$work" checkout -q -b chore/side origin/seed
git -C "$work" commit -q --allow-empty -m 'chore: side change'
git -C "$work" checkout -q chore/empty-only
merge_check() { (cd "$work" && git merge -q --no-ff --no-edit chore/side); }
expect 'commit-msg: git merge subject goes through the installed hook' 0 "$(status_of merge_check)"
git -C "$work" checkout -q -b chore/side-two origin/seed
git -C "$work" commit -q --allow-empty -m 'chore: second side change'
git -C "$work" checkout -q chore/empty-only
bad_merge_check() { (cd "$work" && git merge -q --no-ff -m 'Merge the second change' chore/side-two); }
expect 'commit-msg: a hand-written Merge subject is rejected by the installed hook' 1 "$(status_of bad_merge_check)"

if [[ $failures -gt 0 ]]; then
  printf '%d check(s) failed\n' "$failures" >&2
  exit 1
fi
