set -e
f=src/runtime/rooms/room_ceiling.gd
cp "$f" probe_count/new.gd
trap 'cp probe_count/new.gd "$f"' EXIT
cp probe_count/before.gd "$f"
SHAPE_OUT="$OUT/before.txt" ./run.sh --headless --script probe_count/shape.gd > "$OUT/before.log" 2>&1 || true
cp probe_count/new.gd "$f"
SHAPE_OUT="$OUT/after.txt" ./run.sh --headless --script probe_count/shape.gd > "$OUT/after.log" 2>&1 || true
python3 - "$OUT" <<'PY'
import sys
out = sys.argv[1]
def read(n):
    return {l.split("|")[0]: l.strip().split("|")[1:] for l in open(out + "/" + n + ".txt")}
a, b = read("before"), read("after")
for n, d in (("before", a), ("after", b)):
    over = [k for k, v in d.items() if int(v[5]) > 0]
    thr = [k for k, v in d.items() if v[7] == "1"]
    print(n, "rooms", len(d), "in a shared vault", sum(1 for v in d.values() if v[4]), "with a room over", len(over),
          "lid through it", len(thr), "of them in a shared vault", sum(1 for k in thr if d[k][4]))
changed = [k for k in a if a[k][:5] != b[k][:5]]
print("changed", len(changed), "with a room over", sum(1 for k in changed if int(a[k][5]) > 0))
for k in sorted(changed, key=int):
    print("C", k, "|".join(a[k]), "->", "|".join(b[k]))
PY
