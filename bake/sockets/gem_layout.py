"""Sockets S3: the kit layout of a composed gem's parts (docs/tasks/sockets/design.md, "Hints (S3, `bake/sockets/gem_layout.py`): tuning a hard case by hand").

A composed gem (a palisade ring with kit pieces inside, MAPEDIT.1089's orc camp) lists WHICH pieces and how many; this places them, once, in
the bake (socket_bed.lay(), after the ring's gates are decided) and in tools/gem_draft.py (to print the result). The game only stands what the
bake wrote (GemStand), so the rule lives in one place and a resize or a new gate lays the parts again without a hand edit.

The rule, in the gem's own frame (east, north units of its unscaled size, the ring's middle at 0, 0):
  - inside the ring: a part's footprint (its imported_pieces.json width and depth, times its scale, turned in 90-degree steps) keeps EDGE
    inside the footprint's edge (the ring's inset and its run's thickness);
  - off the lanes: a lane runs from each gate to the middle, `lane_width` wide (LANE_WIDTH); no footprint touches one;
  - no overlap: footprints keep GAP apart; none stands in a row's `keep_clear` box;
  - the central feature (a part of `role` centre, else the first piece with a `fire` in its record) stands nearest the middle off the lanes;
  - larger pieces (footprint over BIG square units) go toward the back corners (the corners away from the main gate) first, then the front
    ones; the smaller ones toward the ring's side middles and corners in turn;
  - each part faces the middle, in 90-degree steps plus a small turn of its own; the turns and the order of the anchors come from a hash of
    the gem id, never a random per bake: the same row gives the same layout.
Hints (a hard case tuned by hand; each is held to the same rules and a broken one is a fault naming it, R12):
  part `at` [east, north] (wins: the part stands there), `corner` ne/nw/se/sw, `near` north/east/south/west (that side's gate, else its
  middle) or middle, `turn` degrees; row `keep_clear` [[x0, y0, x1, y1]], `lane_width`, `drop` [piece] (a listed part left out), `add`
  [part] (an extra part, with hints). A part that no hint names and that finds no place is left out (`dropped`), not a fault.
A row whose parts all carry `at` and that names no hint is a hand layout: it is kept as written (the Dunlending village, the crown's blocks).
"""
from __future__ import annotations

import math
import zlib

from bake.shared import vocab
from bake.shared import keyed_table

PIECES = keyed_table.path_of(keyed_table.PIECES)
EDGE = 0.74             # units: the ring's inset 0.3 and its palisade run's thickness 0.44 (palisade_ring.gd INSET, LowWallRun "palisade")
LANE_WIDTH = 2.0        # units: a lane from each gate to the middle
GAP = 0.2               # units between two footprints
STEP = 0.25             # units: the grid the places are chosen on
BIG = 4.0               # square units: a footprint over this goes to the back corners first
PAD = 1.05              # a footprint's box grows by this for its own small turn
JITTER = 10             # degrees: the most a part turns off its 90-degree step
CORNERS = ("ne", "nw", "se", "sw")
NEAR = ("north", "east", "south", "west", "middle")
SIDE_OF = {"N": "north", "E": "east", "S": "south", "W": "west"}
OPPOSITE = vocab.opposite(4)    # directions.json

# The kit presets tools/gem_draft.py --kit writes into a row (`parts`), from the two composed rows of 2026-11-21 (their pieces, not their places).
KITS = {
    "orc-camp": {"told": 11.6, "enclosure": {"kind": "palisade", "culture": "orcish"}, "parts": [
        {"piece": "ks2_orc_tent_black", "count": 3, "scale": 0.85},     # (4.3 across: at 0.85 three fit an 11.6 ring off its lanes)
        {"piece": "orc_firepit", "role": "centre"},
        {"piece": "orc_cauldron"},
        {"piece": "orc_weapon_rack"},
        {"piece": "orc_skull_heap"},
        {"piece": "outpost_totem_skull_horns"},
        {"piece": "orc_banner"},
        {"piece": "desolation_models_tree_burned_trunk"}]},
    "dunlending-village": {"told": 14.4, "enclosure": {"kind": "palisade", "culture": "dunlending", "run": "urgent_palisade_run_village",
                                                       "corner": "next_palisade_ring_corner", "gate": "next_dunland_palisade_gate"}, "parts": [
        {"piece": "next_dunland_round_house"},
        {"piece": "instance_dunland_hide_tent", "count": 2},
        {"piece": "next_hut_hearth_fire_pit", "role": "centre"},
        {"piece": "next_dunland_cattle_byre", "scale": 0.45},
        {"piece": "next_post_rail_fence_run", "count": 4}]},
}

def enclosure_of(row):
    own = row.get("enclosure")
    return own if isinstance(own, dict) else dict((KITS.get(row.get("kit")) or {}).get("enclosure") or {})


def pieces(path=PIECES):
    """{piece: its imported_pieces.json record} as a keyed table (bake/shared/keyed_table.py), {} where the file is missing."""
    try:
        return keyed_table.load(path)["pieces"]
    except OSError:
        return {}


def expand(parts, drop=(), add=()):
    """The row's parts one per piece (a `count` spread), less one listed part per `drop` name (the last of that piece), with `add`'s parts
    after them. Returns (parts, faults): a `drop` naming no listed part is a fault."""
    out, faults = [], []
    for p in list(parts or ()) + list(add or ()):
        for _n in range(int(p.get("count", 1))):
            out.append({k: v for k, v in p.items() if k != "count"})
    for name in drop or ():
        hit = [k for k, p in enumerate(out) if p.get("piece") == name]
        if not hit:
            faults.append(fault("drop", name, "no part %s to leave out" % name))
            continue
        out.pop(hit[-1])
    return out, faults


def wanted(parts, hints):
    """Whether a row's parts are laid by the rule: a part without `at`, or a layout hint (part `corner`, `near`; row `keep_clear`, `lane_width`,
    `drop`, `add`). A row of `at` parts only and no hint is a hand layout, kept as written."""
    return any("at" not in p or "corner" in p or "near" in p for p in parts) or any(hints.get(k) for k in ("keep_clear", "lane_width", "drop", "add"))


def fault(hint, part, detail):
    return {"hint": hint, "part": part, "detail": detail}


def footprint(record, scale, turn):
    """A part's half extents (east, north) turned to its nearest 90-degree step, PAD wider for the rest of its turn."""
    w, d = float(record.get("width", 1.0)) * scale, float(record.get("depth", record.get("width", 1.0))) * scale
    if int(round(turn / 90.0)) % 2:
        w, d = d, w
    return w * 0.5 * PAD, d * 0.5 * PAD


def gate_point(gate, half):
    """A gate's point on the footprint's edge (its `side` and `offset`, socket_bed.gates_of()'s)."""
    hx, hy = half
    o = float(gate.get("offset", 0.0))
    return {"east": (hx, o), "west": (-hx, o), "north": (o, hy), "south": (o, -hy)}[gate["side"]]


def seg_box(a, b, box):
    """The distance from segment a-b to the box (x0, y0, x1, y1) (0 when they meet)."""
    x0, y0, x1, y1 = box

    def pt_box(p):
        dx = max(x0 - p[0], 0.0, p[0] - x1)
        dy = max(y0 - p[1], 0.0, p[1] - y1)
        return math.hypot(dx, dy)

    def pt_seg(p, q, r):
        vx, vy = r[0] - q[0], r[1] - q[1]
        n = vx * vx + vy * vy
        t = 0.0 if n == 0 else max(0.0, min(1.0, ((p[0] - q[0]) * vx + (p[1] - q[1]) * vy) / n))
        return math.hypot(p[0] - q[0] - t * vx, p[1] - q[1] - t * vy)
    # the segment crosses the box: sample it (lanes are short, 1/16 unit is enough)
    n = max(1, int(math.hypot(b[0] - a[0], b[1] - a[1]) * 16))
    for k in range(n + 1):
        x, y = a[0] + (b[0] - a[0]) * k / n, a[1] + (b[1] - a[1]) * k / n
        if x0 <= x <= x1 and y0 <= y <= y1:
            return 0.0
    corners = ((x0, y0), (x0, y1), (x1, y0), (x1, y1))
    return min([pt_seg(c, a, b) for c in corners] + [pt_box(a), pt_box(b)])


def breaks(box, inner, lanes, half_lane, placed, keep_clear):
    """Which rule a footprint box (x0, y0, x1, y1) breaks: "" for none."""
    if box[0] < -inner[0] - 1e-6 or box[2] > inner[0] + 1e-6 or box[1] < -inner[1] - 1e-6 or box[3] > inner[1] + 1e-6:
        return "outside the ring"
    for a, b in lanes:
        if seg_box(a, b, box) < half_lane - 1e-6:
            return "on a gate's lane"
    for other in placed:
        if box[0] < other[2] + GAP and other[0] < box[2] + GAP and box[1] < other[3] + GAP and other[1] < box[3] + GAP:
            return "over another part"
    for z in keep_clear:
        if box[0] < max(z[0], z[2]) and min(z[0], z[2]) < box[2] and box[1] < max(z[1], z[3]) and min(z[1], z[3]) < box[3]:
            return "in a keep_clear box"
    return ""


def facing(x, y, jitter):
    """A part's turn: its front (north at turn 0) toward the middle, in 90-degree steps, and its own small turn."""
    if abs(x) < 1e-6 and abs(y) < 1e-6:
        step = 0
    else:
        step = int(round((math.degrees(math.atan2(-y, -x)) - 90.0) / 90.0)) % 4 * 90
    return float((step + jitter) % 360)


def lay_parts(gem_id, size, gates, front, parts, hints=None, records=None):
    """The parts of a composed gem placed by the rule (the module's docstring): `size` [east, north] its frame's footprint, `gates`
    [{side, offset}] in its own frame, `front` the main gate's side (east, north, ...; None: south), `parts` [{piece[, at, turn, scale, corner,
    near, role]}] one per piece (expand()), `hints` the row's {keep_clear, lane_width}, `records` {piece: imported_pieces record}.
    Returns {"parts": [{piece, at, turn[, scale]}], "dropped": [piece], "faults": [fault]}."""
    hints = hints or {}
    records = pieces() if records is None else records
    half = (float(size[0]) / 2.0, float(size[1]) / 2.0)
    inner = (half[0] - EDGE, half[1] - EDGE)
    lane_width = float(hints.get("lane_width", LANE_WIDTH))
    lanes = [(gate_point(g, half), (0.0, 0.0)) for g in gates]
    keep_clear = [tuple(float(v) for v in z) for z in hints.get("keep_clear") or ()]
    seed = zlib.crc32(str(gem_id).encode("utf-8"))
    front = front if front in OPPOSITE else "south"
    back = OPPOSITE[front]
    sign = {"north": (0, 1), "south": (0, -1), "east": (1, 0), "west": (-1, 0)}

    def corner_point(name):
        return (inner[0] if "e" in name else -inner[0], inner[1] if "n" in name else -inner[1])
    bx, by = sign[back]
    if bx:
        back_corners = ["%s%s" % (n, "e" if bx > 0 else "w") for n in ("n", "s")]
    else:
        back_corners = ["%s%s" % ("n" if by > 0 else "s", e) for e in ("e", "w")]
    front_corners = [c for c in CORNERS if c not in back_corners]
    big_anchors = [corner_point(c) for c in back_corners + front_corners]
    gate_sides = {g["side"] for g in gates}
    small_anchors = [(sign[s][0] * inner[0], sign[s][1] * inner[1]) for s in ("north", "east", "south", "west") if s not in gate_sides]
    small_anchors += [corner_point(c) for c in front_corners + back_corners]
    turn_of = seed % len(small_anchors) if small_anchors else 0
    small_anchors = small_anchors[turn_of:] + small_anchors[:turn_of]
    out, dropped, faults, placed = [None] * len(parts), [], [], []
    xs = [k * STEP for k in range(int(-inner[0] / STEP), int(inner[0] / STEP) + 1)]
    ys = [k * STEP for k in range(int(-inner[1] / STEP), int(inner[1] / STEP) + 1)]

    def record_of(p):
        return records.get(p["piece"]) or {}

    def jitter(k):
        return (zlib.crc32(("%s/%d" % (gem_id, k)).encode("utf-8")) % (2 * JITTER + 1)) - JITTER

    def box_at(p, k, x, y):
        turn = float(p["turn"]) if "turn" in p else facing(x, y, jitter(k))
        hx, hy = footprint(record_of(p), float(p.get("scale", 1.0)), turn)
        return turn, (x - hx, y - hy, x + hx, y + hy)

    def place(k, p, target):
        best = None
        for x in xs:
            for y in ys:
                turn, box = box_at(p, k, x, y)
                if breaks(box, inner, lanes, lane_width / 2.0, placed, keep_clear):
                    continue
                key = (round(math.hypot(x - target[0], y - target[1]), 6), x, y)
                if best is None or key < best[0]:
                    best = (key, x, y, turn, box)
        return best

    def put(k, p, x, y, turn, box):
        placed.append(box)
        e = {"piece": p["piece"], "at": [round(x, 3), round(y, 3)], "turn": round(turn, 1)}
        if "scale" in p:
            e["scale"] = p["scale"]
        out[k] = e

    for k, p in enumerate(parts):
        if p["piece"] not in records:
            faults.append(fault("piece", p["piece"], "not an installed piece (imported_pieces.json)"))
    if faults:
        return {"parts": [], "dropped": [], "faults": faults}
    # 1 the parts the hand placed (`at` wins, held to the rules)
    for k, p in enumerate(parts):
        if "at" in p:
            x, y = float(p["at"][0]), float(p["at"][1])
            turn, box = box_at(p, k, x, y)
            why = breaks(box, inner, lanes, lane_width / 2.0, placed, keep_clear)
            if why:
                faults.append(fault("at", p["piece"], "at %s is %s" % (p["at"], why)))
            put(k, p, x, y, turn, box)
    # 2 the central feature, 3 the hinted parts, 4 the rest by size (largest first)
    centre = next((k for k, p in enumerate(parts) if out[k] is None and p.get("role") == "centre"), None)
    if centre is None:
        centre = next((k for k, p in enumerate(parts) if out[k] is None and "corner" not in p and "near" not in p
                       and isinstance(record_of(p).get("fire"), dict)), None)
    order = ([centre] if centre is not None else []) + [k for k, p in enumerate(parts) if out[k] is None and k != centre and (
        "corner" in p or "near" in p)]
    rest = [k for k, p in enumerate(parts) if out[k] is None and k not in order]
    rest.sort(key=lambda k: (-float(record_of(parts[k]).get("width", 1.0)) * float(record_of(parts[k]).get("depth", 1.0))
                             * float(parts[k].get("scale", 1.0)) ** 2, k))
    big_n = small_n = 0
    for k in order + rest:
        p = parts[k]
        hint = None
        if "corner" in p:
            hint, target = "corner", corner_point(p["corner"])
        elif "near" in p:
            hint = "near"
            if p["near"] == "middle":
                target = (0.0, 0.0)
            else:
                g = next((g for g in gates if g["side"] == p["near"]), None)
                target = gate_point(g, half) if g else (sign[p["near"]][0] * inner[0], sign[p["near"]][1] * inner[1])
        elif k == centre:
            target = (0.0, 0.0)
        else:
            area = float(record_of(p).get("width", 1.0)) * float(record_of(p).get("depth", 1.0)) * float(p.get("scale", 1.0)) ** 2
            if area > BIG:
                target = big_anchors[big_n % len(big_anchors)]
                big_n += 1
            else:
                target = small_anchors[small_n % len(small_anchors)] if small_anchors else (0.0, 0.0)
                small_n += 1
        best = place(k, p, target)
        if best is None:
            if hint or "turn" in p:
                faults.append(fault(hint or "turn", p["piece"], "no place inside the ring, off the lanes and clear of the other parts"))
            else:
                dropped.append(p["piece"])
            continue
        _key, x, y, turn, box = best
        put(k, p, x, y, turn, box)
    return {"parts": [e for e in out if e is not None], "dropped": dropped, "faults": faults}


def gates_from_table(exits, turn=0.0):
    """The gates of a composed gem from its exit table (tools/gem_draft.py, before a bake): one at the middle of each compass side an exit
    arrives at, in the gem's own frame (turned back by `turn`, a multiple of 90), and the main exit's side."""
    names = ["east", "north", "west", "south"]
    steps = int(round(float(turn) / 90.0)) % 4
    gates, front = [], None
    for e in exits or ():
        world = SIDE_OF.get(e.get("side"))
        if world is None:
            continue
        own = names[(names.index(world) - steps) % 4]
        if not any(g["side"] == own for g in gates):
            gates.append({"side": own, "offset": 0.0})
        if e.get("main"):
            front = own
    return gates, front
