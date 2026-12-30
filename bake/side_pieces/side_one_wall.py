"""One wall a side (T11; the user, 2026-12-09: "broken walls (mixed type)"): the kit pieces laid on one side's line are one wear's.

A side's wall has one owner (the edge step's `owned_by`, bake/edges/kit_face.py one_wall()) and both faces read its wear. A kit's line is the
kit with the variants the kit table gives it (under a roof, beside a roof, its outside, its ruin); a kit and the inside partner its row names
are one wall too; a pack's module stands
in for a kit of the pack's family; a look's modelled gate is the look's. What may differ across one line is named here and nowhere else: a
wear that states a kit and a look (the look its panels, the kit its arch and posts), a building's look inside with its kit outside
(`inside_out`), and the inner surface a walled room that states its own wear keeps on a wall another room owns (the face's `inner`,
`two_insides`: two buildings' party wall, a building against a cave), and the arch of the rock across a walled room's lone wall (the face's
`across`): the way keeps the rock's opening where the room's own arch is narrower, its wall stays the room's."""
from __future__ import annotations

from bake.room_rules import wall_kits
from bake.shared import code_ran
from bake.side_pieces.ruined_kits import RUINED_KITS

LOOK = "look/"
KIT = "kit:"
TWO_KITS, TWO_LOOKS, OTHER_PACK, KIT_AND_LOOK = "two kits", "two looks", "another family's pack", "a kit and a look"


@code_ran.memo()
def lines():
    table = wall_kits.table()
    kits = table["kits"]
    root = {kit: kit for kit in kits}

    def find(kit):
        while root[kit] != kit:
            root[kit] = root[root[kit]]
            kit = root[kit]
        return kit

    def join(a, b):
        if a in root and b in root:
            first, second = sorted((find(a), find(b)))
            root[second] = first

    for bare, roofed in table["roofed"].items():
        join(bare, roofed)
    for kit, row in kits.items():
        join(kit, str(row.get("beside_roof", "")))
        join(kit, str(row.get("outside", "")))
    for whole, ruined in RUINED_KITS.items():
        join(whole, ruined)
    return {kit: find(kit) for kit in kits}


def line_of(kit):
    return lines().get(kit, kit)


@code_ran.memo()
def by_file():
    line = lines()
    out = {}
    for kit, row in wall_kits.table()["kits"].items():
        owns = list((row.get("files") or {}).values()) + [f for held in (row.get("variants") or {}).values() for f in held]
        for own in owns:
            out.setdefault(wall_kits.kit_file(str(own)), set()).add(line[kit])
    return out


@code_ran.memo()
def families():
    line = lines()
    out = {}
    for kit, row in wall_kits.table()["kits"].items():
        out.setdefault(line[kit], set()).add(str(row.get("base", "")))
    return out


def file_of(mesh):
    return mesh[len(KIT):].split(":")[0] if mesh.startswith(KIT) else ""


def wear_of(file, files=None):
    table = wall_kits.table()
    if file.startswith(LOOK):
        return ("look", file[len(LOOK):].split("/")[0])
    files = by_file() if files is None else files
    for look, model in table["look_gates"]["models"].items():
        if file == model:
            return ("gate", look, frozenset(files.get(file, ())))
    for family, pack in table["packs"].items():
        if file.startswith(pack + "/"):
            return ("pack", family)
    held = (by_file() if files is None else files).get(file)
    return ("kit", frozenset(held)) if held else None


def worn(meshes):
    files = by_file()
    out = {"kit": [], "look": set(), "pack": set()}
    gates, stood_in = [], []
    stand_ins = wall_kits.stand_in_walls()
    for mesh in meshes:
        wear = wear_of(file_of(mesh), files) if file_of(mesh) else None
        if wear is None:
            continue
        if wear[0] == "kit" and file_of(mesh) in stand_ins:
            stood_in.append((wear[1], stand_ins[file_of(mesh)]))
        elif wear[0] == "gate":
            gates.append(wear[1:])
        elif wear[0] == "kit":
            out["kit"].append(wear[1])
        else:
            out[wear[0]].add(wear[1])
    for look, held in gates:
        if look in out["look"] or not held:
            out["look"].add(look)
        else:
            out["kit"].append(held)
    owned = out["kit"] or ([] if out["look"] else [kits for kits, _family in stood_in])
    shared = frozenset.intersection(*owned) if owned else frozenset()
    for kits, family in stood_in:
        if shared & kits:
            out["kit"].append(kits)
        else:
            out["pack"].add(family)
    return out


def mixed(meshes):
    found = worn(meshes)
    common = frozenset.intersection(*found["kit"]) if found["kit"] else frozenset()
    if found["kit"] and not common:
        return TWO_KITS
    if len(found["look"]) > 1:
        return TWO_LOOKS
    based = families()
    if common and any(not any(family in based[line] for line in common) for family in found["pack"]):
        return OTHER_PACK
    if common and found["look"]:
        return KIT_AND_LOOK
    return ""


def inside_out(faces):
    stated = [face for face in faces if isinstance(face, dict) and isinstance(face.get("look"), list)]
    looks = {str(face["look"][2]) for face in stated} - {""}
    kits = {line_of(str(face["kit"])) for face in stated if face.get("kit")}
    return len(looks) == 1 and len(kits) == 1


def two_insides(faces):
    return any(isinstance(face, dict) and face.get("inner") for face in faces)


def arches_across(faces):
    packs, files = wall_kits.packs(), wall_kits.way_files().values()
    across = {"%s/%s" % (packs[face["across"]], file) for face in faces if isinstance(face, dict) and face.get("across") for file in files}
    return across | wall_kits.natural_gates()


def paired(faces, meshes):
    kits = {str(face.get("kit", "")) for face in faces if isinstance(face, dict) and face.get("kit")}
    if len(kits) != 2 or not any(wall_kits.inside_kit(kit) in kits for kit in kits):
        return False
    lines = {line_of(kit) for kit in kits}
    for mesh in meshes:
        file = file_of(mesh)
        wear = wear_of(file) if file else None
        if wear is None:
            continue
        if wear[0] == "gate":
            wear = ("kit", wear[2])
        if wear[0] != "kit" or not wear[1] & lines:
            return False
    return True


def failing(meshes, faces):
    across = arches_across(faces)
    usable = [mesh for mesh in meshes if file_of(mesh) not in across]
    found = mixed(usable)
    if found == KIT_AND_LOOK and inside_out(faces):
        return ""
    if found and paired(faces, usable):
        return ""
    if found and two_insides(faces):
        return ""
    return found
