#!/usr/bin/env bash
# Starts the backend with the real GitHub sign-in (no stand-in) and the web app's built Worker on
# port 3000, for the owner's real sign-in check. Run it from a terminal on the machine that holds
# the GitHub OAuth App values; stop everything with owner-real-sign-in-stop.sh.
#
# Secret values are read from the environment or from a silent prompt, kept in unexported shell
# variables, handed only to the process that needs them, and never printed. Works with the bash
# 3.2 that ships with macOS.
set -euo pipefail
set +x

readonly API_PORT=18081
readonly WEB_PORT=3000
readonly APPHOST=src/AriadnevFeed.AppHost/AriadnevFeed.AppHost.csproj
readonly BACKEND_READY_SECONDS=900
readonly WEB_READY_SECONDS=120
readonly SECRET_NAMES="ARIADNEV_WEB_CLIENT_SECRET GITHUB_OAUTH_CLIENT_ID GITHUB_OAUTH_CLIENT_SECRET Parameters__web_client_secret Parameters__github_client_id Parameters__github_client_secret"

script_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
state_dir="${XDG_STATE_HOME:-$HOME/.local/state}/ariadnev-owner-sign-in"
stop_script="$script_dir/owner-real-sign-in-stop.sh"

usage() {
	cat <<'EOF'
Usage: owner-real-sign-in-start.sh [--backend DIR] [--frontend DIR]

Starts the AriadnevFeed backend with the real GitHub sign-in on http://localhost:18081 and the web
app on http://localhost:3000. Both checkouts must be on an up-to-date develop branch.

  --backend DIR    backend checkout (default: backend/ next to this workspace)
  --frontend DIR   frontend checkout (default: frontend/ next to this workspace)
  -h, --help       show this help

Secrets (never printed):
  GITHUB_OAUTH_CLIENT_ID, GITHUB_OAUTH_CLIENT_SECRET
      the local development GitHub OAuth App; asked for silently when not exported
  ARIADNEV_WEB_CLIENT_SECRET
      optional; when not exported a fresh random value is made for this run and given to both
      the backend and the web app

Stop with owner-real-sign-in-stop.sh in the same folder.
EOF
}

die() {
	printf 'start: %s\n' "$1" >&2
	exit "${2:-1}"
}

say() {
	printf '==> %s\n' "$1"
}

port_listeners() {
	lsof -nP -iTCP:"$1" -sTCP:LISTEN -t 2>/dev/null | sort -u || true
}

# Prints the last lines of a log with sign-in query values and dashboard login tokens masked.
show_log_tail() {
	[ -f "$1" ] || return 0
	printf -- '--- last lines of %s ---\n' "$1" >&2
	tail -n 40 "$1" | sed -E 's/([?&](code|state|t|token)=)[^&[:space:]]+/\1[hidden]/g' >&2
	printf -- '---\n' >&2
}

backend_dir=""
frontend_dir=""
while [ $# -gt 0 ]; do
	case "$1" in
	--backend)
		[ $# -ge 2 ] || die "--backend needs a directory" 2
		backend_dir=$2
		shift 2
		;;
	--frontend)
		[ $# -ge 2 ] || die "--frontend needs a directory" 2
		frontend_dir=$2
		shift 2
		;;
	-h | --help)
		usage
		exit 0
		;;
	*)
		usage >&2
		die "unknown argument: $1" 2
		;;
	esac
done

if [ -z "$backend_dir" ] || [ -z "$frontend_dir" ]; then
	workspace=$(git -C "$script_dir" rev-parse --show-toplevel 2>/dev/null) ||
		die "cannot find the workspace from $script_dir; pass --backend and --frontend" 2
	[ -n "$backend_dir" ] || backend_dir="$workspace/backend"
	[ -n "$frontend_dir" ] || frontend_dir="$workspace/frontend"
fi
[ -f "$backend_dir/$APPHOST" ] || die "no backend checkout at $backend_dir (missing $APPHOST)" 2
[ -f "$frontend_dir/wrangler.jsonc" ] || die "no frontend checkout at $frontend_dir (missing wrangler.jsonc)" 2
backend_dir=$(cd "$backend_dir" && pwd)
frontend_dir=$(cd "$frontend_dir" && pwd)
[ -f "$stop_script" ] || die "the stop script is missing: $stop_script"

# --- Preflight: nothing is started before every check passes -------------------------------------

if [ -e "$state_dir/backend.pgid" ] || [ -e "$state_dir/frontend.pgid" ] || [ -e "$state_dir/dev-vars.path" ]; then
	die "an earlier run is still recorded in $state_dir; run $stop_script first"
fi

for tool in git lsof curl docker dotnet node pnpm python3 od; do
	command -v "$tool" >/dev/null 2>&1 || die "missing tool: $tool"
done
if [ -x "$backend_dir/.local/aspire/aspire" ]; then
	aspire_bin="$backend_dir/.local/aspire/aspire"
elif command -v aspire >/dev/null 2>&1; then
	aspire_bin=$(command -v aspire)
else
	die "missing tool: aspire (see the backend README, section Set up)"
fi
docker info >/dev/null 2>&1 || die "Docker is not running"

node_major=$(node -p 'process.versions.node.split(".")[0]')
[ "$node_major" = "24" ] || die "Node.js 24 is needed (frontend .nvmrc); found $(node --version)"

for port in "$WEB_PORT" "$API_PORT"; do
	held=$(port_listeners "$port")
	if [ -n "$held" ]; then
		for pid in $held; do
			printf '  port %s is held by pid %s: %s\n' "$port" "$pid" "$(ps -o command= -p "$pid" 2>/dev/null | cut -c1-120)" >&2
		done
		die "port $port is in use; stop that process yourself (this script never stops it)"
	fi
done

for repo in "$backend_dir" "$frontend_dir"; do
	branch=$(git -C "$repo" rev-parse --abbrev-ref HEAD)
	[ "$branch" = "develop" ] || die "$repo is on '$branch'; check out develop"
	if ! GIT_TERMINAL_PROMPT=0 git -C "$repo" fetch --quiet origin develop </dev/null 2>/dev/null; then
		printf 'start: warning: could not fetch origin in %s; using the local develop\n' "$repo" >&2
	elif [ "$(git -C "$repo" rev-parse HEAD)" != "$(git -C "$repo" rev-parse origin/develop)" ]; then
		die "$repo is not at origin/develop; run: git -C '$repo' pull --ff-only"
	fi
done

[ ! -e "$frontend_dir/.dev.vars" ] ||
	die "$frontend_dir/.dev.vars already exists; move it aside (this run writes its own and removes it at stop)"

# A value an earlier dashboard prompt stored under ~/.aspire/secrets wins over the exported
# variables, so the backend would not use this run's values.
stale=$(python3 -c '
import json, pathlib
keys = {"Parameters:web-client-secret", "Parameters:github-client-id", "Parameters:github-client-secret"}
for folder in sorted((pathlib.Path.home() / ".aspire/secrets").glob("apphost-*")):
    for f in folder.glob("*.json"):
        try:
            data = json.loads(f.read_text(encoding="utf-8"))
        except (OSError, ValueError):
            continue
        if isinstance(data, dict) and keys.intersection(data):
            print(folder)
            break
')
if [ -n "$stale" ]; then
	printf '  %s\n' "$stale" >&2
	die "Aspire keeps stored values for this backend in the folder(s) above; run $stop_script once (it removes them), then start again"
fi

# --- Secrets: environment or silent prompt, never printed -----------------------------------------

have_tty() { # true only when a controlling terminal can really be opened
	(: </dev/tty) 2>/dev/null
}

read_secret() { # name, prompt; sets the shell variable named by $1 without exporting it
	local name=$1 prompt=$2 value=""
	value=$(printenv "$name" 2>/dev/null || true)
	if [ -z "$value" ]; then
		have_tty || die "$name is not set and there is no terminal to ask for it" 2
		printf '%s (input hidden): ' "$prompt" >/dev/tty
		IFS= read -r -s value </dev/tty || true
		printf '\n' >/dev/tty
	fi
	[ -n "$value" ] || die "$name is empty" 2
	case "$value" in
	*[[:space:]]*) die "$name contains white space; check the value you pasted" 2 ;;
	esac
	printf -v "$name" '%s' "$value"
}

restore_tty() {
	if have_tty; then stty echo </dev/tty 2>/dev/null || true; fi
}
trap restore_tty EXIT

read_secret GITHUB_OAUTH_CLIENT_ID "GitHub OAuth App client ID"
read_secret GITHUB_OAUTH_CLIENT_SECRET "GitHub OAuth App client secret"
web_secret_source="exported"
if [ -z "$(printenv ARIADNEV_WEB_CLIENT_SECRET 2>/dev/null || true)" ]; then
	ARIADNEV_WEB_CLIENT_SECRET=$(od -An -N32 -tx1 /dev/urandom | tr -d ' \n')
	web_secret_source="made for this run"
fi
case "$ARIADNEV_WEB_CLIENT_SECRET" in
*[!A-Za-z0-9._~-]* | "")
	die "ARIADNEV_WEB_CLIENT_SECRET may hold only letters, digits and . _ ~ -; unset it to let this script make one" 2
	;;
esac
# From here on the values live only in unexported shell variables.
for name in $SECRET_NAMES; do
	declare +x "$name" 2>/dev/null || true
done

# --- Start ------------------------------------------------------------------------------------------

umask 077
mkdir -p "$state_dir"
printf '%s\n' "$backend_dir" >"$state_dir/backend.dir"
printf '%s\n' "$frontend_dir" >"$state_dir/frontend.dir"

started_ok=0
on_exit() {
	restore_tty
	if [ "$started_ok" -ne 1 ]; then
		printf 'start: failed; stopping what this run started\n' >&2
		bash "$stop_script" || true
	fi
}
trap on_exit EXIT
trap 'exit 130' INT TERM

# The Worker reads its settings from .dev.vars only; shell variables do not reach it.
dev_vars="$frontend_dir/.dev.vars"
printf '%s\n' "$dev_vars" >"$state_dir/dev-vars.path"
{
	printf 'API_BASE_URL=http://localhost:%s\n' "$API_PORT"
	printf 'PUBLIC_ORIGIN=http://localhost:%s\n' "$WEB_PORT"
	printf 'OIDC_ISSUER=http://localhost:%s/v1/\n' "$API_PORT"
	printf 'OIDC_CLIENT_ID=ariadnev-feed-web\n'
	printf 'OIDC_CLIENT_SECRET=%s\n' "$ARIADNEV_WEB_CLIENT_SECRET"
} >"$dev_vars"
say "wrote $dev_vars (mode 600, removed by the stop script)"

say "installing and building the web app (log: $state_dir/frontend-build.log)"
if ! (
	cd "$frontend_dir"
	for name in $SECRET_NAMES; do unset "$name"; done
	pnpm install --frozen-lockfile && pnpm build
) </dev/null >"$state_dir/frontend-build.log" 2>&1; then
	show_log_tail "$state_dir/frontend-build.log"
	die "the web app did not build"
fi

# Records a started group: its id, then its leader's start time, so the stop script can tell a
# reused id from the process this run started.
record_group() { # variable holding the pid, file
	local pid=${!1}
	{
		printf '%s\n' "$pid"
		ps -o lstart= -p "$pid" 2>/dev/null || true
	} >"$2"
}

# Each background job is forked with job control on, so it gets its own process group (its pid is
# the group id) and SIGINT is not ignored; the stop script stops that group and nothing else.
say "starting the backend with the real GitHub sign-in (log: $state_dir/backend.log)"
set -m
(
	trap '' HUP
	cd "$backend_dir"
	export ARIADNEV_WEB_CLIENT_SECRET GITHUB_OAUTH_CLIENT_ID GITHUB_OAUTH_CLIENT_SECRET
	unset Parameters__web_client_secret Parameters__github_client_id Parameters__github_client_secret
	exec "$aspire_bin" run --non-interactive --nologo --apphost "$APPHOST"
) </dev/null >"$state_dir/backend.log" 2>&1 &
set +m
backend_pgid=$!
record_group "backend_pgid" "$state_dir/backend.pgid"
unset GITHUB_OAUTH_CLIENT_ID GITHUB_OAUTH_CLIENT_SECRET

say "waiting for http://localhost:$API_PORT/v1 (the first run builds and pulls images; up to $((BACKEND_READY_SECONDS / 60)) minutes)"
waited=0
until curl -fsS -o /dev/null -H 'Accept: application/prs.hal-forms+json' "http://localhost:$API_PORT/v1" 2>/dev/null &&
	curl -fsS -o /dev/null "http://localhost:$API_PORT/v1/.well-known/openid-configuration" 2>/dev/null; do
	if ! kill -0 "$backend_pgid" 2>/dev/null; then
		show_log_tail "$state_dir/backend.log"
		die "the backend stopped before it answered"
	fi
	[ "$waited" -lt "$BACKEND_READY_SECONDS" ] || {
		show_log_tail "$state_dir/backend.log"
		die "the backend did not answer within $BACKEND_READY_SECONDS seconds"
	}
	sleep 5
	waited=$((waited + 5))
done
port_listeners "$API_PORT" >"$state_dir/api-listener.pids"

say "starting the web app on http://localhost:$WEB_PORT (log: $state_dir/frontend.log)"
set -m
(
	trap '' HUP
	cd "$frontend_dir"
	for name in $SECRET_NAMES; do unset "$name"; done
	exec pnpm exec vite preview --port "$WEB_PORT" --strictPort
) </dev/null >"$state_dir/frontend.log" 2>&1 &
set +m
frontend_pgid=$!
record_group "frontend_pgid" "$state_dir/frontend.pgid"
unset ARIADNEV_WEB_CLIENT_SECRET

waited=0
until curl -fsS -o /dev/null "http://localhost:$WEB_PORT/" 2>/dev/null; do
	if ! kill -0 "$frontend_pgid" 2>/dev/null; then
		show_log_tail "$state_dir/frontend.log"
		die "the web app stopped before it answered"
	fi
	[ "$waited" -lt "$WEB_READY_SECONDS" ] || {
		show_log_tail "$state_dir/frontend.log"
		die "the web app did not answer within $WEB_READY_SECONDS seconds"
	}
	sleep 2
	waited=$((waited + 2))
done
port_listeners "$WEB_PORT" >"$state_dir/web-listener.pids"

started_ok=1
cat <<EOF

Ready. For record line 1:
  started   $(date '+%Y-%m-%d %H:%M %Z')
  backend   develop $(git -C "$backend_dir" rev-parse --short HEAD), real GitHub sign-in (no stand-in)
  frontend  develop $(git -C "$frontend_dir" rev-parse --short HEAD), built Worker on port $WEB_PORT
  web client secret: $web_secret_source (not shown)

Open http://localhost:$WEB_PORT/sign-in in a new private window of Chrome or Firefox (not Safari).
When you are done: bash "$stop_script"
Do not paste these logs anywhere: $state_dir
EOF
