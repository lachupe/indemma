# shellcheck shell=bash
detach_scope() {
  grep -q -- --expand-environment <(systemd-run --help 2> /dev/null) || return 0
  [[ "$(loginctl show-user "$(id -un)" -p Linger --value 2> /dev/null)" == yes ]] || return 0
  systemctl --user show-environment > /dev/null 2>&1 || return 0
  printf '%s\n' systemd-run --user --scope --quiet --collect --expand-environment=no --
}
detach() {
  local scope=()
  mapfile -t scope < <(detach_scope)
  ( setsid "${scope[@]}" bash -c '
      for fd in /proc/$$/fd/*; do n="${fd##*/}"; (( n > 2 )) && eval "exec $n>&-"; done 2>/dev/null
      exec env --default-signal "$@"' detach "$@" < /dev/null & )
}
