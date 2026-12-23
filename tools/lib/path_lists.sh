text_paths_re='(\.md$|^docs/)'
list_holds_code() { grep -q -v -E "$text_paths_re" <(printf '%s\n' "$@"); }
