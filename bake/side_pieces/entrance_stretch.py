def entrance_off(uc, width, length, ent, rooms, cell):
    """T7's place rules for an entrance (FIX.417): its gap [uc - width/2, uc + width/2] lies on its edge's stretch [0, length] (side_pieces.geo_of():
    the stretch the two rooms share, never a wider room's whole side), and each face's `along` (side_compose.along_of(), the leaf's place in that
    room) is the entrance's plan point from the middle of that room's own side. `rooms` {id: room} (a cell's x, y or a frame's `rect`), `cell` the
    units of a cell. Returns the reasons it fails, [] where it stands right."""
    from bake.coarse_plan import plan_world as pw
    out = []
    if uc - width / 2 < -1e-6 or uc + width / 2 > length + 1e-6:
        out.append("entrance off the stretch")
    for face in (ent.get("faces") or {}).values():
        room = rooms.get(face.get("room"))
        if room is None or "along" not in face or face.get("side") not in pw.SIDES:
            continue
        p, q = pw.corners_of(room, face["side"])
        k = 0 if face["side"] in ("north", "south") else 1
        if abs(ent["at"][k] - (p[k] + q[k]) / 2.0 * cell - face["along"]) > 0.01:
            out.append("along off its room's side")
    return out
