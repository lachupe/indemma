# tier: probe
import json
import os
import sys

sys.path[:0] = [os.getcwd()]
from tools import model_doors  # noqa: E402

path = os.path.join(os.getcwd(), model_doors.OUT)
kept = model_doors.kept_models(path)
recorded = model_doors.record_faces()
with open(path) as handle:
    by = json.load(handle)["by"]
for key in sorted(k for k in kept if not k.startswith("res://") and "inside" not in kept[k]):
    file = os.path.join(os.getcwd(), "assets", key + ".glb")
    if not os.path.exists(file):
        print("absent", key)
        continue
    made = model_doors.measure(file, recorded.get(key, ()))
    rest = json.loads(json.dumps({k: v for k, v in made.items() if k != "inside"}))
    print("filled" if rest == kept[key] else "differs", key, made.get("inside"), "" if rest == kept[key] else (kept[key], rest))
    if rest == kept[key]:
        kept[key] = made
model_doors.write(path, by, kept)
