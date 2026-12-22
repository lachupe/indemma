"""The angle of an unwalked side's face (planes_region.side_kinds_step(), moved here with FEAT.226's hill rule).

A hand `slope` line (sides_hand.json) is a slope whatever the words say; else the steepest the words or the side facts give; a word-rock or ledge drops off sheer (84) but the hand's gentle side climbs; a CLIMB exit
60; a cut bank over water and a hill's side the earth cliff (planes_faces.ANGLE_EARTH, 78: letter C); stony land 75; elsewhere a steep
natural slope (40). An abrupt face (a closed side between different land with an owner: bake/planes/abrupt_face.py) is at least its owner's
angle whatever gentler angle comes first, so it reads impassable by itself (the user's rule 1, 2026-11-12); a sheer word still wins
(abrupt_face.angle()).

    from bake.planes import side_angle
    ang, why = side_angle.choose(ctx, hi, lo, letter_of, pr, bank, owner=None)
"""
from bake.planes import abrupt_face
from bake.side_plan import side_hand

STONY = ("mountains", "rock")


def choose(ctx, hi, lo, letter_of, pr, bank, owner=None):
    """(angle in degrees, why) of the face between `hi` and `lo` (room ids of the region `ctx`; `letter_of` {room: its side's letter},
    `pr` the pair's record, `bank` whether it is a cut bank over water, `owner` the abrupt face's owner (abrupt_face.OWNERS) or None)."""
    from bake.planes import planes_faces as pf
    words, rooms, klass, prim_rooms = ctx.words, ctx.rooms, ctx.klass, ctx.prim_rooms
    line = side_hand.slope_line(ctx.pc.hand_slopes, hi, letter_of[hi], lo)
    if line:
        return abrupt_face.angle(owner, pf.ANGLE_SLOPE, "hand line %s" % line) if owner else (pf.ANGLE_SLOPE, "hand line %s" % line)
    ang, src = None, None
    for i in (hi, lo):
        fw = words[i][0]
        v = max(fw.get(letter_of[i], 0.0), fw.get("*", 0.0))
        if v and (ang is None or v > ang):
            ang, src = v, "words of %s" % i
    for i in (hi, lo):
        f_ = ctx.pc.side_facts.get(i, {}).get(letter_of[i])
        if f_ and (ang is None or f_["angle"] > ang):
            ang, src = f_["angle"], "side fact of %s" % i
    if prim_rooms.get(hi) or prim_rooms.get(lo):
        ang, src = 84.0, "primitive %s" % (prim_rooms.get(hi) or prim_rooms.get(lo))
        for i in (hi, lo):
            word = (ctx.pc.rock_edges.get(i) or {}).get("gentle", "")
            if prim_rooms.get(i) and word and pf.COMPASS_LETTER.get(word) == letter_of[i]:
                ang, src = pf.ROCK_EDGE_GENTLE_ANGLE, "primitive %s, the hand's gentle %s" % (prim_rooms.get(i), word)
    if ang is None and pr["climb"]:
        ang, src = 60.0, "CLIMB exit"
    if ang is None and bank:
        ang, src = pf.ANGLE_EARTH, "a cut bank over water, no walk"
    if ang is None:
        plain = any(rooms[i]["cls"] in ("field", "city", "water") or klass[i] == "built" for i in (hi, lo))
        hi_stony = rooms[hi]["cls"] in STONY or (words[hi][4]["stony"] and rooms[hi]["cls"] in ("hills", "forest"))
        if not plain and hi_stony:
            ang, src = pf.ANGLE_STONY, "stony land, no walk"
        elif rooms[hi]["cls"] == "hills":
            ang, src = pf.ANGLE_EARTH, "a hill's earth cliff, no walk"
        else:
            ang, src = pf.ANGLE_SLOPE, "steep slope (plains, fields, towns, or soft land)"
    return abrupt_face.angle(owner, ang, src) if owner else (ang, src)


def letter(sk):
    """A side record's letter as heights.json's `sides` takes it from the planes: C a cliff (75 and over), T a steeper face or a stair,
    S a slope, F flat (under 0.3), W a walk (planes_faces._write_world())."""
    if sk["kind"] == "face":
        return "C" if sk["angle"] >= 75.0 else "T"
    if sk["kind"] == "walk":
        return "W"
    return "F" if sk["drop"] < 0.3 else "S"

