#!/usr/bin/env bash
# Sends commands to a running tools/live_play_driver.gd (on TEST_HOST or here) and prints what the driver noted for them
# (docs/manual/live-play.md). One argument is one driver command; each becomes one inbox file and the next is written
# only after the driver took the last one (it removes a taken .cmd file), so the order holds.
#
#   tools/live_play_cmd.sh "login" "wait 8" "send play Idwar" "wait 10" "where"
#   tools/live_play_cmd.sh "press Inventory" "wait 3" "shot 11-sheet-inventory" "key Escape"
#
#   LIVE_HOST   ssh name of the machine the driver runs on (default: machine.conf TEST_HOST; empty or "local" = here)
#   LIVE_DIR    the play folder on that host, relative to its home (default mume/storage/play-test)
#   LIVE_INBOX, LIVE_OUT   inbox and out folder names inside LIVE_DIR (default inbox, out: the names docs/manual/live-play.md starts the driver with)
#
# The command text goes through stdin, never through the ssh command line, so quotes and spaces arrive as typed.
# Prints the new lines of OUT/events.log; exit 1 when a command was not taken within 120 s (the driver is gone or busy).
set -u
cd "$(dirname "$0")/.." && source tools/machine.sh
HOST=${LIVE_HOST:-$(machine_conf_get TEST_HOST)}
HOST=${HOST:-local}
DIR=${LIVE_DIR:-mume/storage/play-test}
IN=$DIR/${LIVE_INBOX:-inbox}
OUT=$DIR/${LIVE_OUT:-out}

on_host() {
	if [ "$HOST" = local ]; then (cd ~ && bash -c "$1"); else ssh "$HOST" "$1"; fi
}

start=$(on_host "wc -l < $OUT/events.log") || { echo "no events.log in $OUT: is the driver running?" >&2; exit 1; }
for c in "$@"; do
	n=$(date +%s%N)
	if [ "$HOST" = local ]; then
		printf '%s' "$c" > ~/"$IN/$n.tmp" && mv ~/"$IN/$n.tmp" ~/"$IN/$n.cmd"
	else
		printf '%s' "$c" | ssh "$HOST" "cat > $IN/$n.tmp && mv $IN/$n.tmp $IN/$n.cmd"
	fi
	taken=0
	for _ in $(seq 1 120); do
		if ! on_host "test -e $IN/$n.cmd"; then taken=1; break; fi
		sleep 1
	done
	if [ $taken = 0 ]; then echo "not taken within 120 s: $c" >&2; exit 1; fi
done
sleep 2
on_host "tail -n +$((start + 1)) $OUT/events.log"
