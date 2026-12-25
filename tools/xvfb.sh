#!/usr/bin/env bash
set -uo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$root/tools/machine.sh"
source "$root/tools/lib/x11_display.sh"
no_display=69
screen="-screen 0 1280x800x24"
usage='usage: tools/xvfb.sh [-s "-screen 0 WxHxDEPTH"] COMMAND...'
while (( $# )); do
  case "$1" in
    -s) (( $# > 1 )) || { echo "$usage" >&2; exit 2; }; screen="$2"; shift 2 ;;
    --) shift; break ;;
    -*) echo "$usage" >&2; exit 2 ;;
    *) break ;;
  esac
done
(( $# )) || { echo "$usage" >&2; exit 2; }
server="${XVFB_BIN:-Xvfb}"
command -v "$server" > /dev/null || { echo "xvfb.sh: the display could not start: $server is not installed" >&2; exit "$no_display"; }
work="$(mktemp -d "${TMPDIR:-/tmp}/xvfb.XXXXXX")" || exit "$no_display"
server_pid="" command_pid=""
stop() {
  local waited=0
  [[ -n "$1" ]] || return 0
  kill "$1" 2> /dev/null
  while kill -0 "$1" 2> /dev/null && (( waited < ${XVFB_STOP_S:-20} * 10 )); do sleep 0.1; waited=$(( waited + 1 )); done
  kill -KILL "$1" 2> /dev/null
  wait "$1" 2> /dev/null
}
finish() {
  stop "$command_pid"
  stop "$server_pid"
  rm -rf "$work"
}
trap finish EXIT
trap 'exit 143' TERM HUP
trap 'exit 130' INT
read -r -a words <<< "$screen"

serves() {
  local holder=""
  [[ -S "$x11_dir/.X11-unix/X$1" ]] && read -r holder < "$x11_dir/.X$1-lock" 2> /dev/null && [[ "$holder" == "$server_pid" ]]
}

start_server() {
  local waited=0
  "$server" ":$1" "${words[@]}" -nolisten tcp > "$work/server.log" 2>&1 &
  server_pid=$!
  while (( waited < ${XVFB_WAIT_S:-30} * 10 )); do
    serves "$1" && return 0
    kill -0 "$server_pid" 2> /dev/null || break
    sleep 0.1
    waited=$(( waited + 1 ))
  done
  stop "$server_pid"
  server_pid=""
  return 1
}

display="" from="" tried=0
while (( tried < 5 )); do
  from="$(pick_xvfb_display $from)" || break
  if start_server "$from"; then display="$from"; break; fi
  tried=$(( tried + 1 ))
  from=$(( from + 1 ))
done
if [[ -z "$display" ]]; then
  { echo "xvfb.sh: the display could not start; $server said:"; tail -n 20 "$work/server.log" 2> /dev/null; } >&2
  exit "$no_display"
fi
DISPLAY=":$display" INDEMMA_XVFB=":$display" "$@" <&0 &
command_pid=$!
wait "$command_pid"
status=$?
command_pid=""
exit "$status"
