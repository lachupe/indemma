gate_token=""
gate_tokens_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

gate_token_limit() {
  machine_resolve GATE_TOKENS
  if "$gate_tokens_root/godot_slot.sh" --package-status > /dev/null 2>&1; then
    echo 1
  else
    echo "$machine_value"
  fi
}

gate_token_ahead() {
  local t pid at ahead=0
  for t in "$gate_token_dir"/[0-9]*; do
    [[ -e "$t" ]] || continue
    [[ "$t" == "$gate_token" ]] && break
    { read -r pid at < "$t"; } 2> /dev/null || continue
    if [[ -n "$pid" && -n "$at" && "$(proc_start "$pid")" == "$at" ]]; then
      ahead=$((ahead + 1))
    else
      rm -f -- "$t"
    fi
  done
  echo "$ahead"
}

gate_token_take() {
  local now limit ahead said="" began=$SECONDS
  gate_token_dir="${GATE_TOKEN_DIR:-$(git rev-parse --path-format=absolute --git-common-dir)/gate-tokens}"
  mkdir -p "$gate_token_dir" || return 1
  {
    flock 7 || return 1
    now="${EPOCHREALTIME/[.,]/}"
    gate_token="$gate_token_dir/$(printf '%016d%08d' "$now" "$$")"
    echo "$$ $(proc_start $$)" > "$gate_token_dir/.new.$$" && mv "$gate_token_dir/.new.$$" "$gate_token" || return 1
  } 7> "$gate_token_dir.lock"
  while :; do
    limit="$(gate_token_limit)"
    ahead="$(gate_token_ahead)"
    if (( ahead < limit )); then
      [[ -z "$said" ]] || run_record started
      return 0
    fi
    if [[ "$said" != "$ahead $limit" ]]; then
      echo "quick_gate: waiting for a gate token: $ahead gate(s) ahead, $limit at once$( "$gate_tokens_root/godot_slot.sh" --package-status > /dev/null 2>&1 && echo ", a package runs")"
      said="$ahead $limit"
      run_record asked --kind=gate "--for=a gate token, $ahead ahead"
    fi
    if (( SECONDS - began >= ${GATE_TOKEN_WAIT:-7200} )); then
      gate_token_give
      return 75
    fi
    sleep "${GATE_TOKEN_POLL:-2}"
  done
}

gate_token_give() {
  [[ -z "$gate_token" ]] || rm -f -- "$gate_token"
  gate_token=""
}
