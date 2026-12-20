#!/usr/bin/env bash
set -uo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
source "$root/tools/machine.sh"
[[ -n "${GODOT_SLOT_HELD:-}" ]] || { echo "headless_gpu_run: no slot held: run through tools/godot_slot.sh" >&2; exit 75; }

x11_dir="${HEADLESS_GPU_X11_DIR:-/tmp}"
proc_unix="${HEADLESS_GPU_PROC_UNIX:-/proc/net/unix}"
caller_x_display=""
if [[ "${DISPLAY:-}" =~ :([0-9]+) ]]; then
  caller_x_display="${BASH_REMATCH[1]}"
fi

x11_display_busy() {
  local n="$1"
  [[ -n "$caller_x_display" && "$n" == "$caller_x_display" ]] && return 0
  [[ -e "$x11_dir/.X${n}-lock" || -e "$x11_dir/.X11-unix/X${n}" ]] && return 0
  if [[ -r "$proc_unix" ]] && grep -qE "(^|[[:space:]])@?${x11_dir}/\.X11-unix/X${n}$" "$proc_unix" 2>/dev/null; then
    return 0
  fi
  return 1
}

pick_xvfb_display() {
  local start="${HEADLESS_GPU_XVFB_MIN:-$(machine_conf_get XVFB_DISPLAY_MIN)}"
  [[ "$start" =~ ^[1-9][0-9]*$ ]] || start=200
  local n="$start" max=$(( start + 1000 ))
  while (( n <= max )); do
    if ! x11_display_busy "$n"; then
      echo "$n"
      return 0
    fi
    n=$(( n + 1 ))
  done
  echo "headless_gpu_run: no free Xvfb display in ${start}..${max}" >&2
  return 2
}

out="" method="" node="/dev/dri/renderD128" icd="/usr/share/vulkan/icd.d/intel_icd.json"
egl="/usr/share/glvnd/egl_vendor.d/50_mesa.json" prime="" size="1920x1080" deco=37 data="" cache=""
done_re="shader cache writes seen|PERF cache_end_pipeline_kb|^CHECK "
xvfb_number="" display=cage project="$root" godot="$(engine_path)" limit=900 expect="" igpu_extra=0
while [[ $# -gt 0 ]]; do
  case "$1" in
    --out=*) out="${1#*=}" ;;
    --method=*) method="${1#*=}" ;;
    --render-node=*) node="${1#*=}" ;;
    --vk-icd=*) icd="${1#*=}" ;;
    --egl-vendor=*) egl="${1#*=}" ;;
    --dri-prime=*) prime="${1#*=}" ;;
    --size=*) size="${1#*=}" ;;
    --deco=*) deco="${1#*=}" ;;
    --data=*) data="${1#*=}" ;;
    --cache=*) cache="${1#*=}" ;;
    --project=*) project="${1#*=}" ;;
    --godot=*) godot="${1#*=}" ;;
    --timeout=*) limit="${1#*=}" ;;
    --expect=*) expect="${1#*=}" ;;
    --done=*) done_re="${1#*=}" ;;
    --display=*) display="${1#*=}" ;;
    --xvfb-number=*) xvfb_number="${1#*=}" ;;
    --gpu=auto)
      if [[ -f /usr/share/vulkan/icd.d/nvidia_icd.json ]]; then
        icd=/usr/share/vulkan/icd.d/nvidia_icd.json egl=/usr/share/glvnd/egl_vendor.d/10_nvidia.json expect=NVIDIA
      else
        expect=Intel cache="${cache:-$SCRATCH/capture-mesa-cache}" igpu_extra="${CAPTURE_IGPU_BOOT_S:-660}"
      fi
      if command -v cage >/dev/null && command -v wlr-randr >/dev/null; then display=cage; else display=xvfb; fi ;;
    --) shift; break ;;
    *) echo "headless_gpu_run: unknown option $1" >&2; exit 2 ;;
  esac
  shift
done
case "$method" in
  forward_plus|mobile) driver=vulkan ;;
  gl_compatibility) driver=opengl3 ;;
  *) echo "headless_gpu_run: --method=forward_plus|mobile|gl_compatibility is needed" >&2; exit 2 ;;
esac
[[ -n "$out" ]] || { echo "headless_gpu_run: --out=DIR is needed" >&2; exit 2; }
limit=$(( limit + igpu_extra ))
cage_wrap=()
case "$display" in
  cage)
    cage_masks=()
    if [[ -n "${HEADLESS_GPU_XWAYLAND_BIN+x}" ]]; then
      xwayland_candidates=("$HEADLESS_GPU_XWAYLAND_BIN")
    else
      xwayland_candidates=(/usr/bin/Xwayland "$(command -v Xwayland 2>/dev/null || true)")
    fi
    for xw in "${xwayland_candidates[@]}"; do
      [[ -n "$xw" && -x "$xw" ]] || continue
      seen=0
      for prev in "${cage_masks[@]}"; do
        [[ "$prev" == "$xw" ]] && seen=1
      done
      (( seen )) || cage_masks+=("$xw")
    done
    if [[ ${#cage_masks[@]} -gt 0 ]]; then
      tools_needed="cage wlr-randr bwrap python3"
      cage_wrap=(bwrap --dev-bind / /)
      for xw in "${cage_masks[@]}"; do
        cage_wrap+=(--ro-bind /dev/null "$xw")
      done
      cage_wrap+=(--)
    else
      tools_needed="cage wlr-randr python3"
    fi ;;
  xvfb) tools_needed="xvfb-run python3" ;;
  window) tools_needed="python3"
    [[ -n "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ]] || { echo "headless_gpu_run: --display=window needs DISPLAY or WAYLAND_DISPLAY" >&2; exit 2; } ;;
  *) echo "headless_gpu_run: --display=cage|xvfb|window" >&2; exit 2 ;;
esac
for tool in $tools_needed; do
  command -v "$tool" >/dev/null || { echo "headless_gpu_run: $tool is not installed" >&2; exit 2; }
done
[[ -e "$node" && -f "$icd" && -f "$egl" && -x "$godot" ]] || { echo "headless_gpu_run: missing $node, $icd, $egl or $godot" >&2; exit 2; }
mkdir -p "$out"
out="$(cd "$out" && pwd)"
data="${data:-$out/data}" cache="${cache:-$out/cache}"
mkdir -p "$data" "$cache/mesa" "$cache/nv"
project_name="$(sed -n 's/^config\/name="\(.*\)"$/\1/p' "$project/project.godot" | head -1)"
user_spaces="$HOME/.local/share/godot/app_userdata/$project_name/cache/spaces"
seeded="$data/godot/app_userdata/$project_name/cache"
if [[ -n "$project_name" && -d "$user_spaces" && ! -d "$seeded/spaces" ]]; then
  mkdir -p "$seeded" && cp -a "$user_spaces" "$seeded/"
fi
width="${size%x*}" height="${size#*x}"
mode="${width}x$((height + deco))@1000Hz"

cat > "$out/inner.sh" <<EOF
#!/usr/bin/env bash
wlr-randr --output HEADLESS-1 --custom-mode $mode || exit 4
exec "\$@"
EOF
chmod +x "$out/inner.sh"

card=""
for candidate in /sys/class/drm/card[0-9]*; do
  [[ "$candidate" == *-* ]] && continue
  if [[ "$(readlink -f "$candidate/device")" == "$(readlink -f "/sys/class/drm/$(basename "$node")/device")" ]]; then
    card="$candidate"
  fi
done
python3 - "$out/gpu.csv" "$card" <<'EOF' &
import os, sys, time
path, card = sys.argv[1], sys.argv[2]
busy_file = os.path.join(card, "device/gpu_busy_percent") if card else ""
rc6_file = os.path.join(card, "gt/gt0/rc6_residency_ms") if card else ""
freq_file = os.path.join(card, "gt_act_freq_mhz") if card else ""
throttle_file = os.path.join(card, "gt/gt0/throttle_reason_status") if card else ""
def read(p):
    try:
        with open(p) as f: return f.read().strip()
    except OSError: return ""
def clients():
    seen = {}
    for pid in os.listdir("/proc"):
        if not pid.isdigit(): continue
        try:
            comm = read(f"/proc/{pid}/comm")
            for fd in os.listdir(f"/proc/{pid}/fdinfo"):
                text = read(f"/proc/{pid}/fdinfo/{fd}")
                if "drm-client-id" not in text: continue
                cid = ns = None
                for line in text.splitlines():
                    if line.startswith("drm-client-id:"): cid = line.split()[1]
                    elif line.startswith("drm-engine-render:") or line.startswith("drm-engine-gfx:"): ns = int(line.split()[1])
                if cid and ns is not None: seen[cid] = (comm, ns)
        except OSError: continue
    return seen
with open(path, "w") as out:
    out.write("t,load1,gpu_busy_pct,freq_mhz,throttle,clients_busy\n")
    last_t, last_rc6, last_c = time.time(), read(rc6_file), clients()
    while True:
        time.sleep(0.5)
        t, rc6, c = time.time(), read(rc6_file), clients()
        dt = t - last_t
        busy = read(busy_file)
        if not busy and rc6 and last_rc6:
            busy = "%.0f" % max(0.0, min(100.0, 100.0 * (1.0 - (int(rc6) - int(last_rc6)) / 1000.0 / dt)))
        parts = []
        for cid, (comm, ns) in sorted(c.items()):
            if cid in last_c:
                share = (ns - last_c[cid][1]) / 1e9 / dt * 100.0
                if share >= 0.5: parts.append("%s:%.0f" % (comm.replace(" ", "_"), share))
        out.write("%.1f,%s,%s,%s,%s,%s\n" % (t, read("/proc/loadavg").split()[0], busy, read(freq_file), read(throttle_file), " ".join(parts)))
        out.flush()
        last_t, last_rc6, last_c = t, rc6, c
EOF
sampler=$!
trap 'kill $sampler 2>/dev/null' EXIT

if [[ $display == xvfb && -z "$xvfb_number" ]]; then
  xvfb_number="$(pick_xvfb_display)" || exit 2
fi

{
  echo "date $(date --iso-8601=seconds)"
  echo "commit $(git -C "$project" rev-parse --short HEAD 2>/dev/null)"
  echo "display $display"
  [[ $display == xvfb ]] && echo "xvfb_display :$xvfb_number"
  echo "method $method driver $driver node $node icd $icd egl $egl prime ${prime:-none} output $mode size $size"
  echo "data $data cache $cache"
  echo "loadavg $(cat /proc/loadavg)"
  echo "godots_running $(godot_count)"
  echo "perf_event_paranoid $(cat /proc/sys/kernel/perf_event_paranoid 2>/dev/null)"
  echo "args $*"
} > "$out/meta.txt"

if [[ $display == cage ]]; then
  launch=("${cage_wrap[@]}" cage -- "$out/inner.sh" "$godot" --path "$project" --display-driver wayland)
elif [[ $display == window ]]; then
  launch=("$godot" --path "$project" --fullscreen)
else
  launch=(xvfb-run -n "$xvfb_number" -s "-screen 0 ${width}x${height}x24" "$godot" --path "$project" --display-driver x11 --resolution "$size")
fi
"$root/tools/class_cache.sh" check "$project" || { echo "headless_gpu_run: refused: run tools/class_cache.sh ensure $project" >&2; exit 3; }
started=$(date +%s.%N)
keep_display=()
if [[ $display == window ]]; then keep_display=(INDEMMA_TOUR_FULLSCREEN=1); else keep_display=(-u WAYLAND_DISPLAY -u DISPLAY -u WLR_XWAYLAND); fi
setsid env "${keep_display[@]}" \
  WLR_BACKENDS=headless WLR_RENDER_DRM_DEVICE="$node" WLR_HEADLESS_OUTPUTS=1 WLR_LIBINPUT_NO_DEVICES=1 \
  VK_DRIVER_FILES="$icd" VK_ICD_FILENAMES="$icd" __EGL_VENDOR_LIBRARY_FILENAMES="$egl" ${prime:+DRI_PRIME=$prime} \
  MESA_VK_WSI_PRESENT_MODE=mailbox \
  XDG_DATA_HOME="$data" XDG_CACHE_HOME="$cache" MESA_SHADER_CACHE_DIR="$cache/mesa" __GL_SHADER_DISK_CACHE_PATH="$cache/nv" \
  timeout "$limit" nice -n "$NICE" "${launch[@]}" \
    --rendering-method "$method" --rendering-driver "$driver" --disable-vsync "$@" > "$out/godot.log" 2>&1 &
runner=$!
stop_runner() {
  pkill -TERM -s $runner 2>/dev/null
  sleep 3
  pkill -KILL -s $runner 2>/dev/null
}
trap 'stop_runner; kill $sampler 2>/dev/null; exit 143' TERM INT HUP
done_at=0 hung=0
while kill -0 $runner 2>/dev/null; do
  sleep 2
  if [[ $done_at -eq 0 ]] && grep -qE "$done_re" "$out/godot.log" 2>/dev/null; then done_at=$SECONDS; fi
  if [[ $done_at -gt 0 && $((SECONDS - done_at)) -ge 20 ]]; then
    hung=1
    stop_runner
    break
  fi
done
wait $runner
status=$?
if [[ $hung -eq 1 ]]; then
  echo "exit_hang: the probe finished but Godot did not exit within 20 s; killed" >> "$out/meta.txt"
  status=0
fi
echo "exit $status wall_s $(awk "BEGIN{printf \"%.1f\", $(date +%s.%N) - $started}") loadavg_end $(cat /proc/loadavg)" >> "$out/meta.txt"
kill $sampler 2>/dev/null

grep -E "^(Vulkan|OpenGL) .* - Using Device|RP .*(adapter|renderer:)|PERF (adapter|rendering_)" "$out/godot.log" | head -6
adapter="$(grep -m1 -E "^(Vulkan|OpenGL) .* - Using Device" "$out/godot.log")"
if [[ -z "$adapter" ]] || grep -qiE "llvmpipe|lavapipe|swiftshader" <<<"$adapter" || { [[ -n "$expect" ]] && ! grep -qi "$expect" <<<"$adapter"; }; then
  echo "headless_gpu_run: wrong or no adapter (${adapter:-none}): throw this run away" >&2
  exit 3
fi
case "$method" in
  forward_plus) grep -q -- "- Forward+ -" <<<"$adapter" ;;
  mobile) grep -q -- "- Forward Mobile -" <<<"$adapter" ;;
  gl_compatibility) grep -q -- "- Compatibility -" <<<"$adapter" ;;
esac || { echo "headless_gpu_run: the run's renderer is not $method: $adapter" >&2; exit 3; }
echo "shader_errors $(grep -c -E 'SHADER ERROR|Shader compilation failed|ERROR: .*shader' "$out/godot.log")" >> "$out/meta.txt"
exit $status
