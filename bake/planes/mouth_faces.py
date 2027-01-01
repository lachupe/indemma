"""The faces of the mouths hidden on their face (FIX.2069, beside bake/planes/mouth_patch.py): faces.bin and heights.json's `faces` stay
those of the plain land; what bake/planes/face_kinds.py reads differently over one hidden mouth's found land, its side a mouth's
(mouth_family()), is stored in that mouth's patch of mouth_seats.json: `f`, faces.bin's texels "t:u=R/G,...", and `fw`, {room id: the
changed sides' chunks of its `faces` word, "e--" for a side that has none then}. One mouth at a time over a window round it, so no patch
tells of another."""
from __future__ import annotations

import numpy as np

from bake.planes import face_kinds, mouth_patch, small_seats
from bake.shared import vocab
from bake.side_plan.side_record import FAMILY_LETTER, SIDE_ORDER

CELL = face_kinds.PER
TEXEL = face_kinds.PER // face_kinds.TEXELS_PER_CELL
AROUND = 2
BEYOND = 3
ABSENT = "--"


def windows(shape, patch, footprint):
    """(compared, tagged): the windows (j0, j1, i0, i1), on cell lines, of one hidden mouth's patch and footprint runs: the points whose
    texels and whose rooms are compared, and the wider one point_kinds() reads. None where the mouth has neither."""
    rows, columns = [], []
    for run in (footprint or "").split():
        j, span = run.split(":")
        first, past = (int(v) for v in span.split("-"))
        rows.append([int(j), int(j)])
        columns.append([first, past - 1])
    for part in ("h", "c"):
        j, i, _v = mouth_patch.points(patch.get(part))
        rows.append(j)
        columns.append(i)
    j, i = [np.concatenate(v).astype(int) if v else np.zeros(0, int) for v in (rows, columns)]
    if not j.size:
        return None

    def grown(by):
        return (max(int(j.min()) // CELL - by, 0) * CELL, min((int(j.max()) // CELL + 1 + by) * CELL, shape[0]),
                max(int(i.min()) // CELL - by, 0) * CELL, min((int(i.max()) // CELL + 1 + by) * CELL, shape[1]))
    return grown(AROUND), grown(AROUND + BEYOND)


def chunks(by_side):
    return {letter: FAMILY_LETTER[by_side[letter][0]] + str(by_side[letter][1]) for letter in SIDE_ORDER if letter in by_side}


def part_of(fine, bits, patch, compared, tagged, mouths, kinds_of, cells):
    """(texels, room faces) over `compared` with the patch's `h` and `c` written in: faces.bin's texels of that window and {room id:
    {letter: [family, variant, ...]}} of the rooms whose cells lie in it. `fine` and `bits` are left as they were."""
    held = [(grid, mouth_patch.points(patch.get(part))) for grid, part in ((fine, "h"), (bits, "c"))]
    before = [grid[j, i].copy() for grid, (j, i, _v) in held]
    try:
        for part, grid in (("h", fine), ("c", bits)):
            mouth_patch.write(grid, patch.get(part))
        faces, room_faces, _census = kinds_of(fine, bits, mouths=mouths, window=tagged)
    finally:
        for (grid, (j, i, _v)), was in zip(held, before, strict=True):
            grid[j, i] = was
    j0, j1, i0, i1 = compared
    t0, t1, u0, u1 = tagged
    texels = face_kinds.faces_map(faces)[(j0 - t0) // TEXEL:(j1 - t0) // TEXEL, (i0 - u0) // TEXEL:(i1 - u0) // TEXEL]
    inside = {cells[x, y] for x in range(i0 // CELL, i1 // CELL) for y in range(j0 // CELL, j1 // CELL) if (x, y) in cells}
    return texels, {rid: room_faces.get(rid) or {} for rid in inside}


def write(world, fine, bits, plain, plain_faces, mouths, kinds_of, cells):
    """`f` and `fw` of every hidden mouth into mouth_seats.json: `plain` faces.bin's texels and `plain_faces` the rooms' face sides of the
    plain land, `mouths` its mouths' sides, `kinds_of(fine, bits, mouths=, window=)` face_kinds.point_kinds() with the world's inputs.
    Returns {mouths, texels, rooms}: the hidden mouths read and those with each part."""
    if not world.exists("mouth_seats.json"):
        return {}
    doc = world.load("mouth_seats.json")
    footprints = doc.get(mouth_patch.apart("laid")) or {}
    patches = doc.get(mouth_patch.KEY) or {}
    if not footprints and not patches:
        return {}
    letters = dict(vocab.letters(4))
    knobs = small_seats.knob_sides(doc)
    fine, bits = np.array(fine), np.array(bits)
    report = {"mouths": 0, "texels": 0, "rooms": 0}
    for name in sorted(set(footprints) | set(patches)):
        patch = {key: value for key, value in (patches.get(name) or {}).items() if key not in ("f", "fw")}
        both = windows(fine.shape, patch, footprints.get(name))
        if both is None:
            continue
        compared, tagged = both
        room, word = name.split(":")
        texels, rooms = part_of(fine, bits, patch, compared, tagged, mouths | ({(room, letters.get(word, word))} - knobs if name in footprints else set()), kinds_of, cells)
        report["mouths"] += 1
        j0, j1, i0, i1 = compared
        was = plain[j0 // TEXEL:j1 // TEXEL, i0 // TEXEL:i1 // TEXEL]
        changed = (texels != was).any(axis=2)
        if changed.any():
            patch["f"] = mouth_patch.texts(changed, texels, j0 // TEXEL, i0 // TEXEL)
            report["texels"] += 1
        words = {}
        for rid, by_side in sorted(rooms.items()):
            found, hill = chunks(by_side), chunks(plain_faces.get(rid) or {})
            said = "".join(letter + found.get(letter, ABSENT) for letter in SIDE_ORDER if found.get(letter) != hill.get(letter))
            if said:
                words[rid] = said
        if words:
            patch["fw"] = words
            report["rooms"] += 1
        if patch:
            patches[name] = patch
        else:
            patches.pop(name, None)
    doc[mouth_patch.KEY] = dict(sorted(patches.items()))
    world.dump("mouth_seats.json", doc, end="\n", indent="\t", ensure_ascii=False)
    return report
