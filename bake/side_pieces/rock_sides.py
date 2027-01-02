"""A side between a room the cave shell draws and a built room of the same frame, where the cave's face wears a kit of hewn stone or of a dwarven hall, has two makers: the shell's rock
on the cave's side, the built room's own wall, arch, gate and lining on its own (fact side.rock_side, FIX.2246). A cave's face of any other kit stays: the game
draws the bare rock ones in the cave's own rock already (SideKitDraw.cave_faces(), WallKits.bare_rock(), which leaves hewn stone out), and so does, in a frame the
pilot's `hewn_kept` names, one of a room whose words tell of worked walls (worked()). settle() writes it into the edge table once the shell's rooms are known (release step 7): the
edge's `rock_face` (the face the rock draws: side_kits.record() lays no kit there), the wall's owner, and, where the arch was of hewn rock, the built room's gate
with its way row. The shell closes its rock round that gate (cave_shell/mesh.py jambs())."""
from __future__ import annotations

import re

import numpy as np

from bake.cave_shell import tone
from bake.edges import door_look, doorway_openings, kit_face, way_opening
from bake.room_rules import wall_kits
from bake.ways import way_records

FIELD = "rock_face"
BY = "rock"
HEWN = "hewn"
HALLS = frozenset(("dwarven_hall", "dwarven_hall_ruined"))
SIDES = ("north", "east", "south", "west")
FLOOR_OF = re.compile(r"\b(floors?|ground) of (?:the|this|a|an) \w+")
ORNAMENT = re.compile(r"\b(?:ornament|decorat)\w*[^.;]{0,40}?\bwalls?\b|\bwalls?\b[^.;]{0,40}?\b(?:ornament|decorat)\w*")


def worked(fact):
    """Whether the baked `fact` of a cave room tells of worked walls: its words make them smooth (tone.mark_of_text(); a smooth floor of the cavern is the floor's), or,
    where they do not call them rough, dwarves built it and its words state what the walls are of or put ornament on them."""
    text = FLOOR_OF.sub(r"\1", str(fact.get("text", "")))
    mark = tone.mark_of_text("", text)
    if mark:
        return mark == "smooth"
    made = (fact.get("look") or {}).get("materials") or {}
    return made.get("culture") == "dwarven" and ((made.get("how") or {}).get("walls") == "stated" or bool(ORNAMENT.search(text)))


def marked(e, rooms, watery, made):
    """`e`, with `rock_face` where one of its two walled rooms alone is of `rooms`, the shell's, and wears hewn stone or a hall's there, and the other stands on no water
    (`watery`). A cave room of `made` (`worked` of side_pieces.told_of()) keeps its face."""
    mine = [f for f in ("a", "b") if e.get(f) and str(e[f]) in rooms]
    if len(mine) != 1 or not e.get("b") or e.get("dir_a") not in SIDES or not (e.get("kit_a") and e.get("kit_b")):
        return e
    if str(e[mine[0]]) in made or not panelled(kit_of(e["kit_" + mine[0]])):
        return e
    built = "b" if mine[0] == "a" else "a"
    return e if str(e[built]) in watery else {**e, FIELD: mine[0]}


def kit_of(face):
    return str(face.get("face_kit") or face.get("rock_kit") or "")


def hewn(kit):
    return wall_kits.row(kit).get("stone") == HEWN


def panelled(kit):
    return hewn(kit) or kit in HALLS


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
    way has no door, one its leaf fits where it has (leaf_fits()). None where the doorway stays."""
    doorway = e.get("doorway") or {}
    if str(doorway.get("file", "")) not in hewn_gates() or hewn(kit_of(face)):
        return None
    door = e.get("door")
    gates = [gate for gate in own_gates(e, face) if not door or leaf_fits(door, gate)]
    if not gates:
        return None
    stands, file, opening = gates[0] if door else max(gates, key=lambda gate: gate[2]["width"])
    return {**doorway, "piece": "gate", "file": file, "family": str(face.get("family", "")), "kit": stands["kit"], "arch": file, "of": stands["piece"],
            "opening": opening, "drawn": doorway_openings.drawn_file(file), "by": BY}


def leaf_of(door, kit, piece):
    return wall_kits.leaf_of(kit, str(door.get("called") or door.get("named") or ""), piece) if kit else None


def leaf_fits(door, gate):
    """Whether the leaf of `door` hangs in `gate` (own_gates()) in its own form and shape: a kit's leaf the kit's own, any other as it is."""
    stands, _file, opening = gate
    kind = str(door.get("leaf", "none"))
    got = way_opening.fitted_leaf(kind, opening, [leaf_of(door, stands["kit"], stands["piece"])])
    return got["own"] if kind in (way_opening.ARCHED_LEAF, way_opening.PAIR_LEAF) else not got["why"]


def gate_of(e):
    """What way_records.take_gate() writes on the way row of an edge whose doorway own_doorway() chose, None on any other."""
    doorway = e.get("doorway") or {}
    if doorway.get("by") != BY:
        return None
    door = e.get("door") or {}
    kit = str(doorway.get("kit", ""))
    own = leaf_of(door, kit, str(doorway.get("of", ""))) if door else None
    model = {"kit": kit, "file": wall_kits.leaf_path(own), "size": [kit_face.written(float(np.float32(v))) for v in own["size"]], "pair": bool(own.get("pair", False)),
             **({"finish": own["finish"]} if own.get("finish") else {})} if own else None
    return {"opening": dict(doorway["opening"]), "file": doorway["file"], "piece": doorway["piece"], **({"model": model} if model else {}),
            **({"material": door["material"]} if door.get("material") else {})}


def rehung(door, face):
    """`door` with its leaf's material read for the built room's wall `face` its new gate stands in: a leaf of the cave's rock is none in a wall of boards."""
    by = dict(door.get("by") or {})
    return {**door, "material": door_look.material_of({"door": door, "kit": face}, str(door.get("leaf", "none")), by), "by": by}


def settle(table, rooms, told):
    """Gives every such side of the edge `table` its two makers: `rooms` the shell's, `told` {room: {"frame", "watery", "sky", "worked"}}, side_pieces.shell_take()
    the decision. The number of sides."""
    from bake.side_pieces import side_pieces
    take, rows, found = side_pieces.shell_take(rooms, told), way_records.sides(table), 0
    made = frozenset(rid for rid, said in told.items() if said.get("worked"))
    for e in table["edges"]:
        e.pop(FIELD, None)
        cave = marked(e, rooms, (), made).get(FIELD)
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
            if e.get("door"):
                e["door"] = rehung(e["door"], face)
            if e["key"] in rows:
                way_records.take_gate(rows[e["key"]], gate_of(e))
    return found
