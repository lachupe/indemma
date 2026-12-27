#!/usr/bin/env python3
"""The standard pictures of a special place (a gem) from each of its ways in.

    python3 tools/gem_shots.py ID [--world DIR] [--out DIR] [--checkout DIR] [--plan-only]

For a two-road enclosure add --perimeter WEST_ROOM EAST_ROOM (or north and south).
This requires the baked openings and adds four lower views around the footprint.
For Bree use --perimeter 117097 117063.

ID is the gem's row in data/world/surface.json `sockets.list` (`gem.blackened-outpost`, or the part after `gem.`). The plan is
a VIEWS file for tools/verify_capture.sh (one #view spec a line, tools/lib/capture_console.gd), taken from the row alone (and the
plates, to know where each entering room stands):

  top            an orbit camera over the bed at a high pitch, aimed (the bearing of the vector room -> bed centre) so the bed
                 stands in the middle of the picture; where two entering rooms stand on opposite sides of the bed, the figure
                 is moved halfway between them (`TOWARD@0.5`), which is the bed's centre itself
  in-ROOM        for every approach: the eyes of the entering room facing the gem (`side:DIRECTION` when the way is along a
                 compass direction, else `eyes:BEARING`)
  gate-ROOM      for every approach: the eyes 2 units outside the gate, on its `out` side, looking back at the gate
                 (and gate-ROOM-far from 8 units: a hut of the entering room can stand where the near eyes would be inside it)
                 (`outside:DIRECTION:-DISTANCE`: the eyes stand off the entering room's centre toward the gem, facing it)

Then it runs `tools/job.sh start shots-ID -- tools/verify_capture.sh VIEWS OUT CHECKOUT` on the test machine (TEST_HOST of
tools/machine.sh, over ssh; here when it is empty), waits with tools/wait_for.sh and copies the pictures to
<storage>/tmp/gem-shots/ID/. The world and the checkout drawn are the test machine's main checkout unless --world / --checkout
say another (--world is then a local data/world folder). --plan-only prints the views and nothing else.

Bearings are the capture's own: 0 looks north (+y of the rows' cells), 90 east. The yaw of `orbit` follows the same convention
as `eyes` (the console: yaw = -bearing).
"""
import argparse
import json
import math
import os
import re
import shlex
import shutil
import subprocess
import sys
from pathlib import Path

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, ROOT)  # the project, for bake/

from bake.shared.grid import CELL_UNITS as CELL  # noqa: E402  (FIX.800: the one home; world units in one map cell (the plates' `part`))

GATE_STANDOFF = 2.0   # units outside the gate the near gate view stands
GATE_FAR = 8.0        # and the far one (an entering hut may stand 2-6 units off the palisade: the near eyes can be inside it)
TOP_PITCH = 1.2       # radians of the top view (1.57 is straight down)
COMPASS = {(0, 1): "north", (1, 0): "east", (0, -1): "south", (-1, 0): "west"}
REMOTE_DIR = "~/mume/indemma"  # the test machine's main checkout (remote_checkout(): or its old folder)


def remote_checkout(host):
    """REMOTE_DIR on `host`, else the same checkout under its old folder name where only that one is there."""
    old = REMOTE_DIR.replace("indemma", "mume3d")  # rename_repos: keep
    probe = subprocess.run(["ssh", host, "test -d %s || test ! -d %s || echo old" % (REMOTE_DIR, old)],
                           capture_output=True, text=True)
    return old if probe.stdout.strip() == "old" else REMOTE_DIR


def bearing(vx, vy):
    """Capture bearing in degrees (0 north, 90 east) of a vector in cells (x east, y north)."""
    return round(math.degrees(math.atan2(vx, vy)) % 360.0, 1)


def compass(vx, vy):
    """The compass word of a vector that lies along an axis (within a few degrees), else None."""
    n = math.hypot(vx, vy)
    if n == 0:
        return None
    key = (round(vx / n), round(vy / n))
    if key in COMPASS and abs(vx / n - key[0]) < 0.05 and abs(vy / n - key[1]) < 0.05:
        return COMPASS[key]
    return None


def short_id(gem_id):
    return gem_id[4:] if gem_id.startswith("gem.") else gem_id


def find_row(sockets, gem_id):
    """The sockets row of `gem_id` (with or without its `gem.` prefix)."""
    for row in sockets["list"]:
        if short_id(str(row.get("id"))) == short_id(gem_id):
            return row
    raise SystemExit("gem_shots: no sockets row %s (%d rows)" % (gem_id, len(sockets["list"])))


def room_cell(room, row, plates, out):
    """Where an entering room stands, in cells: its plate's middle, else one cell out from the bed centre."""
    plate = (plates or {}).get(str(room))
    if plate and plate.get("middle"):
        return float(plate["middle"][0]), float(plate["middle"][1])
    c = row["centre"]
    return c[0] + out[0], c[1] + out[1]


def plan(row, plates=None):
    """The VIEWS lines of one gem row: the top view, then an `in-` and a `gate-` view per approach."""
    centre = row["centre"]
    half = max(row.get("half", [7.0, 7.0]))
    approaches = row.get("approaches") or []
    if not approaches:
        raise SystemExit("gem_shots: %s has no approaches (no way in)" % row.get("id"))
    spots = []
    for ap in approaches:
        out = ap.get("out") or [0.0, 0.0]
        rx, ry = room_cell(ap["room"], row, plates, out)
        gate_at = ap.get("at") or [centre[0] + out[0] * half / CELL, centre[1] + out[1] * half / CELL]
        spots.append({"room": str(ap["room"]), "out": out, "room_xy": (rx, ry), "gate": gate_at})
    lines = []

    # The top view. An orbit looks at the figure, so the bed is centred when the figure stands on it: halfway between two
    # entering rooms that stand opposite each other, else on the carrier room with the bearing of the way to the bed.
    carrier = str(row.get("carrier") or spots[0]["room"])
    anchor = next((s for s in spots if s["room"] == carrier), spots[0])
    pair = None
    for i, a in enumerate(spots):
        for b in spots[i + 1:]:
            mx = (a["room_xy"][0] + b["room_xy"][0]) / 2.0
            my = (a["room_xy"][1] + b["room_xy"][1]) / 2.0
            miss = math.hypot(mx - centre[0], my - centre[1])
            if miss < 0.05 and (pair is None or miss < pair[0]):
                pair = (miss, a, b)
    vx, vy = centre[0] - anchor["room_xy"][0], centre[1] - anchor["room_xy"][1]
    if pair:
        a, b = pair[1], pair[2]
        vx, vy = b["room_xy"][0] - a["room_xy"][0], b["room_xy"][1] - a["room_xy"][1]
        size = 2.0 * half + 12.0
        lines.append("top:%s:orbit:%s:%.2f:%.0f:%s@0.5" % (a["room"], bearing(vx, vy), TOP_PITCH, size, b["room"]))
    else:
        reach = math.hypot(vx, vy) * CELL  # the bed centre stands this far ahead of the figure, shown up the picture
        size = 2.0 * (reach * math.sin(TOP_PITCH) + half) + 8.0
        lines.append("top:%s:orbit:%s:%.2f:%.0f" % (anchor["room"], bearing(vx, vy), TOP_PITCH, size))

    for s in spots:
        out = s["out"]
        rx, ry = s["room_xy"]
        face = (-out[0], -out[1])  # from the room into the gem
        toward = compass(*face)
        if toward:
            lines.append("in-%s:%s:side:%s" % (s["room"], s["room"], toward))
        else:
            lines.append("in-%s:%s:eyes:%s" % (s["room"], s["room"], bearing(*face)))
        side = compass(*out)
        if side:
            # eyes a few units outside the gate: off the room's centre toward the gem by (room -> gate distance - standoff)
            gate = s["gate"]
            room_to_gate = math.hypot(gate[0] - rx, gate[1] - ry) * CELL
            for suffix, standoff in (("", GATE_STANDOFF), ("-far", GATE_FAR)):
                lines.append("gate-%s%s:%s:outside:%s:%.1f" % (s["room"], suffix, s["room"], side, -(room_to_gate - standoff)))
    return lines


def perimeter(row, plates, pair):
    """Require both actual approaches before pictures can count as a two-road review."""
    if not row.get("drawn") or not row.get("laid"):
        raise ValueError("the exterior is not seated and drawn")
    a, b = map(str, pair)
    if a == b:
        raise ValueError("two different approach rooms required")
    enclosure = row.get("enclosure") or {}
    ditch = row.get("ditch") or {}
    points = []
    for room in (a, b):
        approaches = [ap for ap in row.get("approaches", []) if str(ap["room"]) == room]
        gates = [g for g in enclosure.get("gates", []) if str(g["room"]) == room]
        if len(approaches) != 1 or len(gates) != 1 or gates[0]["side"] != approaches[0]["side"]:
            raise ValueError(f"{room} needs one approach and its matching opening")
        gate = gates[0]
        sides = ditch.get("side", [])
        if gate["side"] in ([sides] if isinstance(sides, str) else sides) and not any(side == gate["side"] and lo < gate["offset"] < hi for side, lo, hi in ditch.get("gaps", [])):
            raise ValueError(f"{room} has no crossing at its opening")
        middle = plates.get(room, {}).get("middle")
        if not middle:
            raise ValueError(f"{room} has no measured approach position")
        points.append(middle)
    if math.dist([(x + y) / 2 for x, y in zip(*points, strict=False)], row["centre"]) >= .05:
        raise ValueError("approaches do not centre the orbit on this exterior")
    size = 2 * max(row["half"]) + 8
    return [f"ring-{angle}:{a}:orbit:{angle}:0.52:{size:.1f}:{b}@0.5" for angle in (0, 90, 180, 270)]


def vlines(lines):
    return "".join(line + "\n" for line in lines)


def machine(key):
    p = subprocess.run(["bash", os.path.join(HERE, "machine.sh"), "--export"], capture_output=True, text=True)
    for entry in p.stdout.splitlines():
        if entry.startswith(key + "="):
            return entry.split("=", 1)[1].strip().strip("'\"")
    return ""


def ssh_out(host, command):
    return subprocess.run(["ssh", host, command], capture_output=True, text=True)


def remote_word(word):
    if word.startswith("~/"):
        return '"$HOME"/' + shlex.quote(word[2:])
    return shlex.quote(word)


def load_world(world, host, checkout):
    """(sockets, plates) from a local data/world folder, or from the test machine's checkout."""
    if world:
        with open(os.path.join(world, "surface.json")) as handle:
            surface = json.load(handle)
    elif host:
        p = ssh_out(host, "cat -- " + remote_word(checkout + "/data/world/surface.json"))
        if p.returncode:
            raise SystemExit("gem_shots: cannot read surface.json on %s:%s: %s" % (host, checkout, p.stderr.strip()))
        surface = json.loads(p.stdout)
    else:
        with open(os.path.join(checkout, "data/world/surface.json")) as handle:
            surface = json.load(handle)
    return surface["sockets"], surface.get("plates", {})


def run(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    ap.add_argument("id")
    ap.add_argument("--world", help="a local data/world folder to read surface.json from")
    ap.add_argument("--out", help="where the pictures are copied (default <storage>/tmp/gem-shots/ID)")
    ap.add_argument("--checkout", help="the test machine's checkout whose world is drawn (default %s)" % REMOTE_DIR)
    ap.add_argument("--plan-only", action="store_true")
    ap.add_argument("--perimeter", nargs=2, metavar=("ROOM_A", "ROOM_B"))
    args = ap.parse_args(argv)
    host = machine("TEST_HOST")
    default = remote_checkout(host) if host else ROOT
    checkout = args.checkout or default
    if not host:
        checkout = os.path.abspath(os.path.expanduser(checkout))
    sockets, plates = load_world(args.world, host, checkout)
    row = find_row(sockets, args.id)
    lines = plan(row, plates)
    if args.perimeter:
        try:
            lines.extend(perimeter(row, plates, args.perimeter))
        except ValueError as exc:
            ap.error(str(exc))
    if args.plan_only:
        sys.stdout.write(vlines(lines))
        return 0
    name = short_id(args.id)
    if not re.fullmatch(r"[a-zA-Z0-9._-]+", name) or name in (".", ".."):
        ap.error("the gem id must be a job name")
    storage = subprocess.run([sys.executable, os.path.join(HERE, "store_paths.py"), "storage"], capture_output=True,
                             text=True).stdout.strip()
    out = args.out or os.path.join(storage, "tmp", "gem-shots", name)
    os.makedirs(out, exist_ok=True)
    job = "shots-" + name
    here = host == ""
    rwork = "%s/../storage/gem-shots/%s" % (default, name)
    sent = ["_warm" + lines[0][lines[0].index(":"):]] + lines
    views = rwork + "/views.txt"
    if here:
        os.makedirs(rwork, exist_ok=True)
        Path(views).write_text(vlines(sent))
    else:
        start = "mkdir -p -- %s && cat > %s" % (remote_word(rwork), remote_word(views))
        subprocess.run(["ssh", host, start], input=vlines(sent), text=True, check=True)

    def runner(words):
        if here:
            return subprocess.run(words, cwd=ROOT)
        command = "cd " + remote_word(default) + " && " + " ".join(map(remote_word, words))
        return subprocess.run(["ssh", host, command])

    print("gem_shots: %d views of %s -> job %s on %s" % (len(lines), args.id, job, host or "this machine"))
    if runner(["tools/job.sh", "start", job, "--", "tools/verify_capture.sh", views, rwork + "/raw", checkout]).returncode:
        return 1
    waited = runner(["tools/wait_for.sh", "--appear=120", "--timeout=9000", job]).returncode
    if here:
        for image in Path(rwork, "raw").glob("*.png"):
            shutil.copy2(image, out)
    else:
        subprocess.run(["rsync", "-a", "--", "%s:%s/raw/*.png" % (host, rwork), out + "/"], check=True)
    warm_png = os.path.join(out, "_warm.png")
    if os.path.exists(warm_png):
        os.remove(warm_png)
    pictures = sorted(f for f in os.listdir(out) if f.endswith(".png"))
    for f in pictures:
        print(os.path.join(out, f))
    print("gem_shots: wait rc=%d, %d of %d pictures" % (waited, len(pictures), len(lines)))
    return 0 if waited == 0 and len(pictures) >= len(lines) else 1


if __name__ == "__main__":
    sys.exit(run())
