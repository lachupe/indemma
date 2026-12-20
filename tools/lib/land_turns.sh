#!/usr/bin/env bash
land_turns_dir() {
  if [[ -n "${LAND_TURN_DIR:-}" ]]; then
    echo "$LAND_TURN_DIR"
    return 0
  fi
  local root="${1:-.}" common
  common="$(cd "$root" && cd "$(git rev-parse --git-common-dir)" && pwd)"
  echo "$common/landing-turns"
}

land_turn_stamp() {
  local raw="${1:-}"
  if [[ -z "$raw" || ! "$raw" =~ ^[0-9]+$ ]]; then
    raw="$(date +%s%N)"
  fi
  printf '%020d' "$(( 10#$raw ))"
}

land_turn_take() {
  local kind="$1" root="${2:-.}" queued_at="${3:-}" dir stamp ticket tmp
  if [[ -n "${LAND_TURN_TICKET:-}" && -e "$LAND_TURN_TICKET" ]]; then
    return 0
  fi
  dir="$(land_turns_dir "$root")"
  mkdir -p "$dir" || return 1
  stamp="$(land_turn_stamp "$queued_at")"
  ticket="$dir/${stamp}-${kind}-$$"
  tmp="$dir/.tmp-${kind}-$$"
  exec 8>>"$tmp" || return 1
  flock -x 8 || { exec 8>&-; rm -f "$tmp"; return 1; }
  mv -f "$tmp" "$ticket" || { exec 8>&-; rm -f "$tmp"; return 1; }
  export LAND_TURN_TICKET="$ticket"
}

land_turn_release() {
  if [[ -n "${LAND_TURN_TICKET:-}" ]]; then
    rm -f "$LAND_TURN_TICKET"
    exec 8>&- 2>/dev/null || true
    unset LAND_TURN_TICKET
  fi
}

land_turn_live() {
  local ticket="$1" probe
  [[ -f "$ticket" ]] || return 1
  exec {probe}< "$ticket" 2>/dev/null || return 1
  if flock -s -n "$probe"; then
    exec {probe}>&-
    rm -f "$ticket" 2>/dev/null || true
    return 1
  fi
  exec {probe}>&-
  return 0
}

land_turn_older() {
  local other_kind="$1" mine="$2" dir my_base f base
  [[ -n "$mine" ]] || return 1
  dir="$(dirname "$mine")"
  my_base="${mine##*/}"
  for f in "$dir"/*-"${other_kind}"-*; do
    [[ -f "$f" ]] || continue
    base="${f##*/}"
    [[ "$base" < "$my_base" ]] || continue
    if land_turn_live "$f"; then
      echo "$base"
      return 0
    fi
  done
  return 1
}
