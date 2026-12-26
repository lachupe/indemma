#!/usr/bin/env bash
source "$(dirname "${BASH_SOURCE[0]}")/lib/machine.sh"
[[ ! -f "$(dirname "${BASH_SOURCE[0]}")/env_names.sh" ]] || source "$(dirname "${BASH_SOURCE[0]}")/env_names.sh"
MACHINE_CONF="$(conf_path)"; machine_conf_file="$MACHINE_CONF"
machine_conf_get() { conf_get "$1"; }
machine_slots() { machine_resolve GODOT_SLOTS; echo "$machine_value"; }
machine_stagger() { machine_resolve STAGGER; echo "$machine_value"; }
if [[ "${BASH_SOURCE[0]}" == "$0" && "${1:-}" == --export ]]; then machine_export; exit 0; fi
if [[ "${BASH_SOURCE[0]}" == "$0" && "${1:-}" == --test-host ]]; then test_host; exit 0; fi
for machine_key in NICE GATE_JOBS PYTHON_JOBS BAKE_WORKERS BAKE_JOBS DEV_MODE SCRATCH; do
  machine_resolve "$machine_key"
  printf -v "$machine_key" '%s' "$machine_value"
  printf -v "from_$machine_key" '%s' "$machine_from"
done
mkdir -p "$SCRATCH" 2>/dev/null || true
export NICE SCRATCH TMPDIR="$SCRATCH" MACHINE_CONF
if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
  if [[ "${1:-}" == --show ]]; then
    echo "machine settings (file: ${MACHINE_CONF:-none}$([[ -f "$MACHINE_CONF" ]] || echo ", not there"))"
    for machine_key in GODOT_SLOTS GODOT_SLOT_GB GODOT_SLOT_LOAD GODOT_SLOT_PACKAGE_RESERVE PLAYER_RESERVE_GB PRESSURE_MAX WORK_SLICE WORK_CPU_WEIGHT WORK_IO_WEIGHT PLAYER_NICE DISK_FLOOR_GB VERIFY_TIMEOUT STAGGER GATE_JOBS GATE_TOKENS PYTHON_JOBS NICE SCRATCH BAKE_WORKERS BAKE_JOBS BAKE_STEPS DEV_MODE GODOT_BIN BLENDER_BIN SCREEN CAPTURES FAR_TILES ROLE TEST_HOST REHEARSAL_KEEPS; do
      machine_resolve "$machine_key"
      shown="$machine_value"
      case "$machine_key" in
        GATE_JOBS) [[ -n "$shown" ]] || shown="min(GODOT_SLOTS, 6)" ;;
        BAKE_WORKERS|BAKE_JOBS) [[ -n "$shown" ]] || shown="all cores" ;;
      esac
      printf '  %-17s %-40s %s\n' "$machine_key" "$shown" "$machine_from"
    done
  else echo "usage: tools/machine.sh --show | --export | --test-host (or source it)" >&2; exit 2; fi
fi
