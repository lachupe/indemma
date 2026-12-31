"""A side between a room the cave shell draws and a built room of the same frame, where the cave's face wears a kit of hewn stone, has two makers: the shell's rock
on the cave's side, the built room's own wall, arch, gate and lining on its own (fact side.rock_side, FIX.2246). A cave's face of any other kit stays: the game
draws the bare rock ones in the cave's own rock already (SideKitDraw.cave_faces(), WallKits.bare_rock(), which leaves hewn stone out). settle() writes it into the edge table once the shell's rooms are known (release step 7): the
edge's `rock_face` (the face the rock draws: side_kits.record() lays no kit there), the wall's owner, and, where the arch was of hewn rock, the built room's gate
with its way row. The shell closes its rock round that gate (cave_shell/mesh.py jambs())."""
from __future__ import annotations

import numpy as np

from bake.edges import doorway_openings, kit_face
from bake.room_rules import wall_kits
from bake.ways import way_records

FIELD = "rock_face"
BY = "rock"
HEWN = "hewn"
SIDES = ("north", "east", "south", "west")


def marked(e, rooms, watery):
    """`e`, with `rock_face` where one of its two walled rooms alone is of `rooms`, the shell's, and wears hewn stone there, and the other stands on no water
    (`watery`)."""
    mine = [f for f in ("a", "b") if e.get(f) and str(e[f]) in rooms]
    if len(mine) != 1 or not e.get("b") or e.get("dir_a") not in SIDES or not (e.get("kit_a") and e.get("kit_b")):
        return e
    if not hewn(kit_of(e["kit_" + mine[0]])):
        return e
    built = "b" if mine[0] == "a" else "a"
    return e if str(e[built]) in watery else {**e, FIELD: mine[0]}


def kit_of(face):
    return str(face.get("face_kit") or face.get("rock_kit") or "")


def hewn(kit):
    return wall_kits.row(kit).get("stone") == HEWN


def hewn_gates():
    return {wall_kits.kit_file(str(file)) for row in wall_kits.table()["kits"].values() if row.get("stone") == HEWN
            for piece, file in (row.get("files") or {}).items() if piece in ("gate", "gate_hewn")}


def own_gates(e, face):
    kit = str(face.get("kit") or face.get("rock_kit") or "")
    own = {"file": kit_face.model_file(wall_kits.path_of(kit, "gate")), "kit": kit, "own": True, "piece": "gate"} if wall_kits.has_piece(kit, "gate") else None
    held = kit_face.wall_gates(e, face) or ([own] if own else [])
    files = [(stands, kit_face.worn_file(e, stands)) for stands in held]
    return [(stands, file, opening) for stands, file in files if file not in hewn_gates() and (opening := doorway_openings.of(file))]


def own_doorway(e, face):
    """The doorway of way `e` in the built room's own wall `face`, where the one it has is of hewn rock and the wall is not: its kit's gate, the wide one where the
    way has no door. None where the doorway stays."""
    doorway = e.get("doorway") or {}
    if str(doorway.get("file", "")) not in hewn_gates() or hewn(kit_of(face)):
        return None
    gates = own_gates(e, face)
    if not gates:
        return None
    stands, file, opening = gates[0] if e.get("door") else max(gates, key=lambda gate: gate[2]["width"])
    return {**doorway, "piece": "gate", "file": file, "family": str(face.get("family", "")), "kit": stands["kit"], "arch": file, "of": stands["piece"],
            "opening": opening, "drawn": doorway_openings.drawn_file(file), "by": BY}


def gate_of(e):
    """What way_records.take_gate() writes on the way row of an edge whose doorway own_doorway() chose, None on any other."""
    doorway = e.get("doorway") or {}
    if doorway.get("by") != BY:
        return None
    door = e.get("door") or {}
    kit = str(doorway.get("kit", ""))
    own = wall_kits.leaf_of(kit, str(door.get("called") or door.get("named") or ""), str(doorway.get("of", ""))) if door and kit else None
    model = {"kit": kit, "file": wall_kits.leaf_path(own), "size": [kit_face.written(float(np.float32(v))) for v in own["size"]], "pair": bool(own.get("pair", False)),
             **({"finish": own["finish"]} if own.get("finish") else {})} if own else None
    return {"opening": dict(doorway["opening"]), "file": doorway["file"], "piece": doorway["piece"], **({"model": model} if model else {})}


def settle(table, rooms, told):
    """Gives every such side of the edge `table` its two makers: `rooms` the shell's, `told` {room: {"frame", "watery", "sky"}}, side_pieces.shell_take()
    the decision. The number of sides."""
    from bake.side_pieces import side_pieces
    take, rows, found = side_pieces.shell_take(rooms, told), way_records.sides(table), 0
    for e in table["edges"]:
        e.pop(FIELD, None)
        cave = marked(e, rooms, ()).get(FIELD)
        if not cave or take(e["key"], True, e.get("kind") not in ("closed", "void")) != side_pieces.TAKEN_ROCK_WALL:
            continue
        found += 1
        built = "b" if cave == "a" else "a"
        face = e["kit_" + built]
        e[FIELD] = cave
        if (e.get("owned_by") or {}).get("room") != str(e[built]):
            e["owned_by"] = {"room": str(e[built]), "by": BY}
            e["side_kit"] = kit_of(face)
        doorway = own_doorway(e, face)
        if doorway:
            e["doorway"] = doorway
            if e["key"] in rows:
                way_records.take_gate(rows[e["key"]], gate_of(e))
    return found
