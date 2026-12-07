reads_world() {
  local name="$1" tests="${GATE_PHASE_TESTS:-tests}"
  if [[ "$name" == tests.* ]]; then grep -qxF '# reads: world' "$tests/${name#tests.}.py" 2>/dev/null; return; fi
  case "$name" in scripts_compile_smoke) return 1 ;; esac
  ! awk -v n="$name" '$1 == n && $2 == "fast" { found = 1 } END { exit !found }' "$tests/tiers.txt"
}
in_phase() {
  [[ -z "$phase" ]] && return 0
  if reads_world "$1"; then [[ "$phase" == after ]]; else [[ "$phase" == before ]]; fi
}
