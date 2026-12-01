#!/usr/bin/env bash
# The laptop channel without picking a file by hand (2026-11-14: the laptop coordinator wrote its requests into TO-LAPTOP.md,
# the desktop agent's own file, for a whole night; the desktop agent reads FROM-LAPTOP.md and never saw them). You say who you
# are; the file follows:
#
#   tools/channel.sh --as=laptop|desktop post TEXT...   append a dated entry to YOUR side's file (TEXT `-`: read stdin)
#   tools/channel.sh --as=laptop|desktop new            what the OTHER side wrote since your last `new` (the files are
#                                                       hundreds of KB: never read them whole)
#   tools/channel.sh --as=laptop|desktop tail [N]       the other side's last N lines (default 40), nothing remembered
#
# laptop writes FROM-LAPTOP.md and reads TO-LAPTOP.md; desktop writes TO-LAPTOP.md and reads FROM-LAPTOP.md, whichever of the
# two leads. The files live in <storage>/laptop-channel on the test machine; where that folder is not on this machine the
# command runs there over ssh (CHANNEL_HOST, else machine.conf TEST_HOST; the checkout there is CHANNEL_CHECKOUT, default
# mume/indemma under the home folder). The other side is an agent: it takes the user's words only from the user (README there).
# Exit 0; 2 usage; 3 no channel here and no host to reach it.
set -uo pipefail
here="$(cd "$(dirname "$0")/.." && pwd)"
side="" 
case "${1:-}" in --as=laptop|--as=desktop) side="${1#--as=}"; shift ;; *) sed -n '2,15p' "$0" | sed 's/^# \{0,1\}//'; exit 2 ;; esac
command="${1:-}"; (( $# )) && shift
case "$command" in post|new|tail) ;; *) sed -n '2,15p' "$0" | sed 's/^# \{0,1\}//'; exit 2 ;; esac
dir="${CHANNEL_DIR:-$(cd "$here" && python3 tools/store_paths.py storage 2>/dev/null | head -n 1)/laptop-channel}"
if [[ ! -d "$dir" ]]; then
  source "$here/tools/machine.sh"
  host="${CHANNEL_HOST:-$(machine_conf_get TEST_HOST)}"
  [[ -n "$host" ]] || { echo "channel.sh: no $dir here and no host to reach it (set TEST_HOST in machine.conf, or CHANNEL_HOST)" >&2; exit 3; }
  remote="{ cd ${CHANNEL_CHECKOUT:-mume/indemma} 2> /dev/null || cd mume/mume3d; } && tools/channel.sh --as=$side $command"  # rename_repos: keep (the old folder)
  if [[ "$command" == post ]]; then
    if [[ "${1:-}" == - ]]; then exec ssh "$host" "$remote -"; fi
    printf '%s\n' "$*" | exec ssh "$host" "$remote -"
  fi
  [[ "${1:-}" =~ ^[0-9]*$ ]] || exit 2
  exec ssh "$host" "$remote ${1:-}"
fi
if [[ "$side" == laptop ]]; then mine="$dir/FROM-LAPTOP.md" theirs="$dir/TO-LAPTOP.md"; else mine="$dir/TO-LAPTOP.md" theirs="$dir/FROM-LAPTOP.md"; fi
case "$command" in
  post)
    if [[ "${1:-}" == - ]]; then text="$(cat)"; else text="$*"; fi
    [[ -n "$text" ]] || { echo "channel.sh: nothing to post" >&2; exit 2; }
    printf '\n## %s (%s)\n%s\n' "$side" "$(date '+%Y-%m-%d %H:%M')" "$text" >> "$mine"
    echo "channel.sh: posted to $(basename "$mine") (the $side side's file; the other side reads it)" ;;
  new)
    seen="$dir/.seen-$side" from=0 size=0
    [[ -f "$theirs" ]] && size="$(stat -c %s "$theirs")"
    { read -r from < "$seen"; } 2>/dev/null; [[ "$from" =~ ^[0-9]+$ ]] && (( from <= size )) || from=0
    if (( size > from )); then tail -c "+$(( from + 1 ))" "$theirs" | tail -n 200; else echo "channel.sh: nothing new in $(basename "$theirs")"; fi
    echo "$size" > "$seen" ;;
  tail) [[ "${1:-40}" =~ ^[0-9]+$ ]] || exit 2; tail -n "${1:-40}" "$theirs" ;;
esac
