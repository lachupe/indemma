#!/usr/bin/env bash
# Runs a Godot probe of Indemma on a chosen GPU inside a headless Wayland compositor: it draws into memory on that
# GPU and shows nothing on the user's screen (TODO P.10, archive: perf/igpu-2026-09-30.md (git tag docs-archive-2026-10-21)). WAYLAND_DISPLAY and DISPLAY
# are unset for the compositor and everything in it, so nothing can reach the user's display.
#
#   tools/headless_gpu_run.sh --out=DIR --method=forward_plus|mobile|gl_compatibility \
#       [--render-node=/dev/dri/renderD128] [--vk-icd=/usr/share/vulkan/icd.d/intel_icd.json] \
#       [--egl-vendor=/usr/share/glvnd/egl_vendor.d/50_mesa.json] [--dri-prime=pci-0000_0c_00_0] \
#       [--size=1920x1080] [--deco=37] [--data=DIR] [--cache=DIR] [--project=PATH] [--godot=BIN] \
#       [--timeout=900] [--expect=Intel] [--done=REGEX] [--display=cage|xvfb|window] [--xvfb-number=N] [--gpu=auto] -- --script res://tools/render_probe.gd -- --map=... --mode=igpu ...
#
# --gpu=auto (every off-screen run: pictures, perf_tour.sh, perf_quick.sh): this machine's GPU and display, chosen here
# and nowhere else (FIX.958). The display: cage wherever cage and wlr-randr are installed, else Xvfb; meta.txt's
# "display" line says which ran. With the NVIDIA driver (nvidia_icd.json): the NVIDIA ICD and EGL vendor,
# --expect=NVIDIA. Without it (an Intel iGPU on Mesa): the Intel defaults, --expect=Intel, Mesa's shader cache kept between
# runs in SCRATCH/capture-mesa-cache unless --cache names one, and --timeout raised by CAPTURE_IGPU_BOOT_S (default 660):
# the iGPU's boot took about 200 s with that cache warm and 600 s cold (2026-11-28). Options after --gpu=auto win.
#
# What it does (--display=xvfb instead: Xvfb and Godot's x11 driver at --resolution --size, no compositor; for a
# machine without cage, e.g. the NVIDIA desktop, where the GL/Vulkan driver renders off screen into Xvfb's window):
# --display=window (the user's yes per run: it SHOWS on the user's screen): a full-screen window on the desktop the caller's
# DISPLAY / WAYLAND_DISPLAY name, the way the game is played (no --display-driver, as run.sh). For a machine whose
# off-screen path costs time of its own: on arch Xvfb makes the NVIDIA driver copy every frame back to memory, a ceiling
# near 50 fps with the GPU at 5 ms a frame (PERF.1, 2026-11-21). Nothing may cover the window while it runs.
# - cage (a one-window wlroots compositor) on the headless backend, its renderer on --render-node; wlr-randr gives
#   the headless output --size plus --deco rows, because Godot's own title bar (drawn where the compositor draws no
#   decorations) takes 37 rows of the window, so the 3D viewport comes out exactly --size (the probe logs the real
#   window and viewport size; check it);
# - Vulkan sees only --vk-icd (VK_DRIVER_FILES), EGL only --egl-vendor (__EGL_VENDOR_LIBRARY_FILENAMES), and
#   DRI_PRIME is set when --dri-prime is given (a machine with two GPUs, e.g. the Radeon next to an NVIDIA card:
#   radeon_icd.x86_64.json, 50_mesa.json, renderD129; NVIDIA: nvidia_icd.json, 10_nvidia.json, renderD128 --
#   untested here);
# - V-Sync off: Godot's --disable-vsync (OpenGL: swap interval 0), and MESA_VK_WSI_PRESENT_MODE=mailbox for Mesa's
#   Vulkan, whose Wayland swapchain in this compositor offers no IMMEDIATE mode (Godot then logs "Falling back to
#   V-Sync mode Enabled" and Mesa presents MAILBOX all the same: frames are not paced by the compositor);
# - the caches in --data (XDG_DATA_HOME: Godot's user://, its shader_cache and vulkan/pipelines.*) and --cache
#   (XDG_CACHE_HOME, MESA_SHADER_CACHE_DIR, __GL_SHADER_DISK_CACHE_PATH): an empty folder is a cold start, the same
#   folder again a warm one. The user's own ~/.cache and ~/.local/share are never touched. For a cold start copy
#   user://cache/spaces into --data/godot/app_userdata/<project>/cache/ first, or the space rules run again (4-5 s);
# - beside the run, DIR/gpu.csv every 500 ms: load average, the GPU's busy share (amdgpu gpu_busy_percent, or on
#   i915 the share of the interval out of RC6), its clock, its throttle reasons, and the render-engine share of every
#   other DRM client this user can read (/proc/*/fdinfo), which names the other GPU users (the game, a browser);
# - Godot at NICE under `timeout`; its log in DIR/godot.log, the adapter and renderer lines echoed. A run whose
#   adapter is llvmpipe, lavapipe or SwiftShader, or not --expect, exits 3: throw it away. Godot 4.7.2 may hang in
#   quit() here; when the log matches --done (by default the last line of render_probe.gd and perf_probe.gd) the run
#   gets 20 s to exit and is then killed, and meta.txt says so.
# - FIX.556: --data gets the user's cache/spaces copied in when it has none; the speed probes wait for the shader warm-up to end
#   and for visible draws (HeadlessWorld.await_drawn_view) or exit 3 with the reason.
set -uo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
source "$root/tools/machine.sh"
# No Godot without a slot (AGT.7): tools/godot_slot.sh sets GODOT_SLOT_HELD for its command, so that every session's
# Godots together stay within the machine's limit. Run: tools/godot_slot.sh tools/headless_gpu_run.sh --out=...
[[ -n "${GODOT_SLOT_HELD:-}" ]] || { echo "headless_gpu_run: no slot held: run through tools/godot_slot.sh" >&2; exit 75; }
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
        expect=Intel cache="${cache:-${SCRATCH:-${TMPDIR:-/tmp}}/capture-mesa-cache}" igpu_extra="${CAPTURE_IGPU_BOOT_S:-660}"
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
case "$display" in
  cage) tools_needed="cage wlr-randr python3" ;;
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
# FIX.556: a fresh data folder gets the user's space-rules cache (user://cache/spaces), as the client's normal start has
# it: without it the load took 305 s instead of 32 s. Only where --data has none yet; the user's folder is only read.
project_name="$(sed -n 's/^config\/name="\(.*\)"$/\1/p' "$project/project.godot" | head -1)"
user_spaces="$HOME/.local/share/godot/app_userdata/$project_name/cache/spaces"
seeded="$data/godot/app_userdata/$project_name/cache"
if [[ -n "$project_name" && -d "$user_spaces" && ! -d "$seeded/spaces" ]]; then
  mkdir -p "$seeded" && cp -a "$user_spaces" "$seeded/"
fi
width="${size%x*}" height="${size#*x}"
mode="${width}x$((height + deco))@1000Hz"

# The output's mode is set from inside the compositor, before Godot starts.
cat > "$out/inner.sh" <<EOF
#!/usr/bin/env bash
wlr-randr --output HEADLESS-1 --custom-mode $mode || exit 4
exec "\$@"
EOF
chmod +x "$out/inner.sh"

# The GPU sampler.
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

{
  echo "date $(date --iso-8601=seconds)"
  echo "commit $(git -C "$project" rev-parse --short HEAD 2>/dev/null)"
  echo "display $display"
  echo "method $method driver $driver node $node icd $icd egl $egl prime ${prime:-none} output $mode size $size"
  echo "data $data cache $cache"
  echo "loadavg $(cat /proc/loadavg)"
  echo "godots_running $(godot_count)"
  echo "perf_event_paranoid $(cat /proc/sys/kernel/perf_event_paranoid 2>/dev/null)"
  echo "args $*"
} > "$out/meta.txt"

if [[ $display == cage ]]; then
  launch=(cage -- "$out/inner.sh" "$godot" --path "$project" --display-driver wayland)
elif [[ $display == window ]]; then
  launch=("$godot" --path "$project" --fullscreen)
else
  # --xvfb-number=N: that X display (:N) rather than the first free one, so parallel sessions keep to their own.
  launch=(xvfb-run $([[ -n $xvfb_number ]] && echo "-n $xvfb_number" || echo -a) -s "-screen 0 ${width}x${height}x24" "$godot" --path "$project" --display-driver x11 --resolution "$size")
fi
# Godot starts here directly, not through run.sh: a stale class cache would draw a broken world (no textures, no
# terrain: 2026-11-21) and still give numbers. Refused: exit 3, throw away; tools/class_cache.sh ensure brings it up.
"$root/tools/class_cache.sh" check "$project" || { echo "headless_gpu_run: refused: run tools/class_cache.sh ensure $project" >&2; exit 3; }
started=$(date +%s.%N)
keep_display=()
if [[ $display == window ]]; then keep_display=(INDEMMA_TOUR_FULLSCREEN=1); else keep_display=(-u WAYLAND_DISPLAY -u DISPLAY); fi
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
# Godot 4.7.2 can hang in quit() under this compositor (every thread in a futex wait, seen with Forward+ and with
# Compatibility): once the log shows the probe's last line (--done), it gets 20 s to exit and is then killed.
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
