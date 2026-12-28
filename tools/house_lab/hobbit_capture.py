from __future__ import annotations

import argparse
import json
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
if not __package__:
    sys.path.insert(0, str(ROOT))

from bake.room_rules import model_doors
from tools import doorway_openings
from tools.house_lab import hobbit_view

STAND_INS = "data/render/model_stand_ins.json"
PARTS = "assets/house_parts/hobbit"
NEW = ("white-cottage", "wing-cottage")
HEAD, TAIL = '  "models": {\n', "\n  }\n}\n"


def rows_of(text):
    top, rest = text.split(HEAD)
    body = rest.removesuffix(TAIL)
    return top, {json.loads(line.strip().split(": ", 1)[0]): line.rstrip(",") for line in body.split("\n")}


def merged(committed, made):
    """The committed table plus the made rows of the new cottages, and the paths of every other row that came out different."""
    top, rows = rows_of(committed)
    fresh = rows_of(made)[1]
    added = {path: line for path, line in fresh.items() if path not in rows and Path(path).name.startswith(NEW)}
    other = sorted(path for path, line in fresh.items() if path not in added and rows.get(path) != line)
    order = list(rows)
    for path in sorted(added):
        order.insert(next((at for at, held in enumerate(order) if held > path), len(order)), path)
    rows.update(added)
    return top + HEAD + ",\n".join(rows[path] for path in order) + TAIL, sorted(added), other


def table_faults():
    faults = []
    doors = json.loads((ROOT / "data" / "model_doors.json").read_text(encoding="utf-8"))["models"]
    for path in sorted((ROOT / "data" / "house_kit" / "hobbit").glob("*.json")):
        plan = json.loads(path.read_text(encoding="utf-8"))
        if doors.get(model_doors.HOBBIT + path.name) != {field: plan[field] for field in ("size", "faces", "doorways")}:
            faults.append(f"model_doors: {path.name}")
    leaves = json.loads((ROOT / "data" / "doorway_openings.json").read_text(encoding="utf-8"))["leaves"]
    for path in sorted((ROOT / PARTS).glob("*-leaf.glb")):
        name = str(path.relative_to(ROOT / "assets").with_suffix(""))
        if leaves.get(name) != doorway_openings.leaf(str(path.relative_to(ROOT)), doorway_openings.LEAF_NODES.get(name, "")):
            faults.append(f"doorway_openings: {path.stem}")
    return faults


def run(log, *words):
    with log.open("w", encoding="utf-8") as to:
        return subprocess.run(words, cwd=ROOT, stdout=to, stderr=subprocess.STDOUT, check=False).returncode


def main():
    parser = argparse.ArgumentParser(description="On a machine with Godot: the import files, stand-in rows and pictures of the seven hobbit cottages")
    parser.add_argument("out", type=Path)
    out = parser.parse_args().out.resolve()
    back, shots = out / "back", out / "shots"
    (back / PARTS).mkdir(parents=True, exist_ok=True)
    shots.mkdir(exist_ok=True)
    said = {}

    said["import exit"] = run(out / "import-own.log", "./run.sh", "--headless", "--import")
    imports = [path for name in NEW for path in sorted((ROOT / PARTS).glob(f"{name}-*.glb.import"))]
    for path in imports:
        shutil.copy(path, back / PARTS / path.name)
    said["import files (want 16)"] = len(imports)

    committed = (ROOT / STAND_INS).read_bytes()
    said["stand-ins exit"] = run(out / "model_stand_ins.log", "./run.sh", "--headless", "--script", "tools/model_stand_ins.gd")
    text, added, other = merged(committed.decode(), (ROOT / STAND_INS).read_text(encoding="utf-8"))
    (ROOT / STAND_INS).write_bytes(committed)
    (back / STAND_INS).parent.mkdir(parents=True, exist_ok=True)
    (back / STAND_INS).write_text(text, encoding="utf-8")
    (out / "stand_ins_other_rows.txt").write_text("".join(f"{path}\n" for path in other), encoding="utf-8")
    said["stand-in rows added (want 16)"] = len(added)
    said["other rows that came out different (not taken)"] = len(other)

    said["hobbit table faults (want 0)"] = len(faults := table_faults())
    (out / "hobbit_tables.txt").write_text("".join(f"{fault}\n" for fault in faults), encoding="utf-8")
    for name in ("model_doors", "doorway_openings"):
        said[f"{name} --check exit"] = run(out / f"{name}.txt", "python3", f"tools/{name}.py", "--check")

    scene, views = hobbit_view.village_of_seven()
    (out / "seven.json").write_text(json.dumps(scene, separators=(",", ":")) + "\n", encoding="utf-8")
    said["picture run exit"] = run(out / "pictures.log", "tools/godot_slot.sh", "tools/headless_gpu_run.sh", f"--out={out}/run",
        "--method=forward_plus", "--gpu=auto", "--size=1280x800", "--timeout=600", "--done=CHECK ring_view done", "--",
        "--script", "res://tools/house_lab/ring_view.gd", "--", f"--scene={out}/seven.json", f"--out={shots}", *(f"--view={view}" for view in views))
    said[f"pictures (want {len(views)})"] = len(list(shots.glob("*.png")))

    (out / "status.txt").write_text("".join(f"{what}: {value}\n" for what, value in said.items()), encoding="utf-8")
    print((out / "status.txt").read_text(encoding="utf-8"))
    complete = len(imports) == len(added) == 16 and not faults and said[f"pictures (want {len(views)})"] == len(views)
    raise SystemExit(0 if complete else 1)


if __name__ == "__main__":
    main()
