set -u
out=$1
mkdir -p "$out/pics"
map="${MUME_MAP:-$(python3 tools/store_paths.py map)}"
./run.sh --headless --import > "$out/import.log" 2>&1
timeout 1500 tools/xvfb.sh -s "-screen 0 1920x1200x24" env -u WAYLAND_DISPLAY tools/godot_slot.sh ./run.sh --display-driver x11 \
  --script tools/probe_corner_shots.gd -- --map="$map" --out="$out/pics" --toolbox --limit=900 --size=1920x1163 > "$out/probe.log" 2>&1
code=$?
grep -E 'CORNER|SCRIPT ERROR|Parse Error|ERROR:' "$out/probe.log" | head -90
ls "$out/pics" | wc -l
exit $code
