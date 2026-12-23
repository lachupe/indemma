x11_dir="${HEADLESS_GPU_X11_DIR:-/tmp}"
proc_unix="${HEADLESS_GPU_PROC_UNIX:-/proc/net/unix}"
caller_x_display=""
if [[ "${DISPLAY:-}" =~ :([0-9]+) ]]; then
  caller_x_display="${BASH_REMATCH[1]}"
fi

x11_display_busy() {
  local n="$1"
  [[ -n "$caller_x_display" && "$n" == "$caller_x_display" ]] && return 0
  [[ -e "$x11_dir/.X${n}-lock" || -e "$x11_dir/.X11-unix/X${n}" ]] && return 0
  if [[ -r "$proc_unix" ]] && grep -qE "(^|[[:space:]])@?${x11_dir}/\.X11-unix/X${n}$" "$proc_unix" 2>/dev/null; then
    return 0
  fi
  return 1
}

pick_xvfb_display() {
  local start="${HEADLESS_GPU_XVFB_MIN:-$(machine_conf_get XVFB_DISPLAY_MIN)}"
  [[ "$start" =~ ^[1-9][0-9]*$ ]] || start=200
  local n="${1:-$start}" max=$(( start + 1000 ))
  while (( n <= max )); do
    if ! x11_display_busy "$n"; then
      echo "$n"
      return 0
    fi
    n=$(( n + 1 ))
  done
  echo "x11_display: no free Xvfb display in ${start}..${max}" >&2
  return 2
}
