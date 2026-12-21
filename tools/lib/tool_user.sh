TOOL_OWN_STATE=" vulkan warm_up_stamp.json start_record.json "

tool_user_view() {
  local player="$1" own="$2" entry name
  mkdir -p "$player" "$own/vulkan"
  find "$own" -maxdepth 1 -xtype l -delete
  for entry in "$player"/* "$player"/.[!.]*; do
    name="${entry##*/}"
    [[ -e "$entry" && "$TOOL_OWN_STATE" != *" $name "* ]] || continue
    [[ -e "$own/$name" && ! -L "$own/$name" ]] || ln -sfn "$entry" "$own/$name"
  done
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
