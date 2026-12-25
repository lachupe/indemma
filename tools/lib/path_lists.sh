text_paths_re='(\.md$|^docs/)'
list_holds_code() {
  local answer
  grep -q -v -E "$text_paths_re" <(printf '%s\n' "$@")
  answer=$?
  (( answer <= 1 )) || { echo "list_holds_code: grep exit $answer, no answer" >&2; exit 70; }
  return "$answer"
}
