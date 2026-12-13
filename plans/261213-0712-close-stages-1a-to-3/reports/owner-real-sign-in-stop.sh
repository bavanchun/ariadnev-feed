#!/usr/bin/env bash
# Stops what owner-real-sign-in-start.sh started, and only that: the process groups it recorded,
# the port listeners that appeared on ports it had found free, and the .dev.vars it wrote. Then it
# removes the copies of the run's values Aspire keeps on disk and reports whether ports 3000 and
# 18081 are free. It never stops a process the start script did not launch.
set -euo pipefail
set +x

readonly API_PORT=18081
readonly WEB_PORT=3000
state_dir="${XDG_STATE_HOME:-$HOME/.local/state}/ariadnev-owner-sign-in"

case "${1:-}" in
"") ;;
-h | --help)
	printf 'Usage: owner-real-sign-in-stop.sh\n\nStops what owner-real-sign-in-start.sh started (recorded in %s)\nand reports whether ports %s and %s are free.\n' "$state_dir" "$WEB_PORT" "$API_PORT"
	exit 0
	;;
*)
	printf 'stop: unknown argument: %s\n' "$1" >&2
	exit 2
	;;
esac

say() {
	printf '==> %s\n' "$1"
}

port_listeners() {
	lsof -nP -iTCP:"$1" -sTCP:LISTEN -t 2>/dev/null | sort -u || true
}

group_alive() {
	kill -0 -- "-$1" 2>/dev/null
}

# Sends SIGINT (like Ctrl-C), then SIGTERM, then SIGKILL to one recorded process group, waiting
# between steps. A group whose leader now has another start time is a reused id and is left alone;
# a group whose leader has exited can only hold processes the start run launched.
stop_group() { # name, group file, seconds to wait after SIGINT
	local name=$1 file=$2 grace=$3 pgid recorded_start current_start waited signal
	[ -f "$file" ] || return 0
	pgid=$(sed -n 1p "$file" | tr -cd '0-9')
	recorded_start=$(sed -n 2p "$file")
	if [ -z "$pgid" ] || ! group_alive "$pgid"; then
		say "$name: already stopped"
		rm -f "$file"
		return 0
	fi
	current_start=$(ps -o lstart= -p "$pgid" 2>/dev/null || true)
	if [ -n "$current_start" ] && [ "$current_start" != "$recorded_start" ]; then
		printf 'stop: %s: process %s is now another program; left alone\n' "$name" "$pgid" >&2
		rm -f "$file"
		return 0
	fi
	for signal in INT TERM KILL; do
		say "$name: sending SIG$signal to process group $pgid"
		kill -s "$signal" -- "-$pgid" 2>/dev/null || true
		waited=0
		while group_alive "$pgid" && [ "$waited" -lt "$grace" ]; do
			sleep 1
			waited=$((waited + 1))
		done
		if ! group_alive "$pgid"; then
			say "$name: stopped"
			rm -f "$file"
			return 0
		fi
		grace=15
	done
	printf 'stop: %s: process group %s is still running\n' "$name" "$pgid" >&2
	return 1
}

# Stops a listener the start script recorded on its port, if that same process still holds it.
stop_recorded_listeners() { # port, pid file
	local port=$1 file=$2 pid waited
	[ -f "$file" ] || return 0
	for pid in $(tr -cs '0-9' ' ' <"$file"); do
		if port_listeners "$port" | grep -qx "$pid"; then
			say "port $port: stopping leftover process $pid that the start run left listening"
			kill -s TERM "$pid" 2>/dev/null || true
			waited=0
			while kill -0 "$pid" 2>/dev/null && [ "$waited" -lt 15 ]; do
				sleep 1
				waited=$((waited + 1))
			done
			if kill -0 "$pid" 2>/dev/null; then kill -s KILL "$pid" 2>/dev/null || true; fi
		fi
	done
	rm -f "$file"
}

wait_port_free() { # port, seconds
	local waited=0
	while [ -n "$(port_listeners "$1")" ] && [ "$waited" -lt "$2" ]; do
		sleep 1
		waited=$((waited + 1))
	done
}

failed=0
if [ -d "$state_dir" ]; then
	stop_group "web app" "$state_dir/frontend.pgid" 15 || failed=1
	stop_group "backend" "$state_dir/backend.pgid" 90 || failed=1
	wait_port_free "$WEB_PORT" 10
	wait_port_free "$API_PORT" 30
	stop_recorded_listeners "$WEB_PORT" "$state_dir/web-listener.pids"
	stop_recorded_listeners "$API_PORT" "$state_dir/api-listener.pids"

	if [ -f "$state_dir/dev-vars.path" ]; then
		dev_vars=$(cat "$state_dir/dev-vars.path")
		case "$dev_vars" in
		*/.dev.vars)
			rm -f "$dev_vars"
			say "removed $dev_vars"
			;;
		*) printf 'stop: unexpected .dev.vars path recorded; not removed: %s\n' "$dev_vars" >&2 ;;
		esac
		rm -f "$state_dir/dev-vars.path"
	fi
else
	say "no run recorded in $state_dir; nothing to stop"
fi

# Aspire keeps plain copies of the run's values on disk (backend README, "Local disk persistence
# and cleanup"): dashboard run folders of this backend, and stored parameter values of this AppHost.
# Remove only those, printing no value.
removed=$(python3 -c '
import json, pathlib, shutil
home = pathlib.Path.home()
count = 0
for marker in (home / ".aspire/dashboard/runs").glob("*/AriadnevFeed-*"):
    if marker.parent.exists():
        shutil.rmtree(marker.parent, ignore_errors=True)
        count += 1
keys = {"Parameters:web-client-secret", "Parameters:github-client-id", "Parameters:github-client-secret"}
for folder in (home / ".aspire/secrets").glob("apphost-*"):
    for f in folder.glob("*.json"):
        try:
            data = json.loads(f.read_text(encoding="utf-8"))
        except (OSError, ValueError):
            continue
        if isinstance(data, dict) and keys.intersection(data):
            shutil.rmtree(folder, ignore_errors=True)
            count += 1
            break
print(count)
')
say "removed $removed Aspire folder(s) holding this backend's run data"

if [ "$failed" -eq 0 ] && [ -d "$state_dir" ]; then
	rm -f "$state_dir"/*.log "$state_dir"/*.dir
	rmdir "$state_dir" 2>/dev/null || true
fi

for port in "$WEB_PORT" "$API_PORT"; do
	held=$(port_listeners "$port")
	if [ -z "$held" ]; then
		printf 'port %s: free\n' "$port"
	else
		failed=1
		for pid in $held; do
			printf 'port %s: held by pid %s, not started by the start script, left running: %s\n' \
				"$port" "$pid" "$(ps -o command= -p "$pid" 2>/dev/null | cut -c1-120)"
		done
	fi
done

if [ "$failed" -ne 0 ]; then
	printf 'stop: not everything is stopped (see above). If the backend is still running, run in the backend folder:\n  aspire stop --apphost src/AriadnevFeed.AppHost/AriadnevFeed.AppHost.csproj\n' >&2
	exit 1
fi
