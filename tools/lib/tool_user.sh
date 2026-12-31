TOOL_OWN_STATE=" vulkan warm_up_stamp.json warm_up_stamp_note.json start_record.json still-saving "

tool_user_view() {
  local player="$1" own="$2"
  mkdir -p "$player" "$own/vulkan"
  (
    flock 9
    find "$own" -ignore_readdir_race -maxdepth 1 -xtype l -delete
    for name in $TOOL_OWN_STATE; do
      [[ ! -L "$own/$name" ]] || rm "$own/$name"
    done
    for entry in "$player"/* "$player"/.[!.]*; do
      name="${entry##*/}"
      [[ -e "$entry" && "$TOOL_OWN_STATE" != *" $name "* ]] || continue
      [[ -e "$own/$name" ]] || ln -s "$entry" "$own/$name"
    done
  ) 9> "$own.lock"
}

draws_as_tool() {
  local argument previous="" script=0
  for argument in "$@"; do
    case "$argument" in
      --) break ;;
      --headless|--import|--editor|-e|--export-*) return 1 ;;
      --script=*) script=1 ;;
    esac
    case "$previous" in --script|-s) script=1 ;; esac
    previous="$argument"
  done
  (( script ))
}

runs_script() {
  local argument
  for argument in "$@"; do
    case "$argument" in
      --) break ;;
      --script|--script=*|-s) return 0 ;;
    esac
  done
  return 1
}

silent_audio() {
  local argument game_arguments=0
  audio=()
  for argument in "$@"; do
    case "$game_arguments|$argument" in
      "0|--") game_arguments=1 ;;
      "0|--audio-driver"|"0|--audio-driver="*|"1|--sound") return 0 ;;
    esac
  done
  audio=(--audio-driver Dummy)
}

enter_tool_user() {
  local data="${INDEMMA_TOOL_DATA:-$HOME/.local/share/indemma-tools/data}" name
  name="$(grep -oP '^config/name="\K[^"]+' project.godot)"
  tool_user_view "$HOME/.local/share/godot/app_userdata/$name" "$data/godot/app_userdata/$name"
  export XDG_DATA_HOME="$data" INDEMMA_PLAYERS_ROOT="$data/godot/app_userdata"
}
