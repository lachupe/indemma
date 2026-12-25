"""A way into a space whose outside is a gem (MAPEDIT.1089; the sockets design note, section 1 "One system: what it replaces"): the gem
draws that side, so the way gets no doorway piece and no portal piece.

The rule, one place: an edge of the table whose Portal leads into space S (the edge bake's `portal.space`) from a room of a gem row whose
`space` is S (gems_hand.json, an instance front or a miniature: the Blackened Outpost's three ways from 111503, 111659 and 112378, the
Dunlending camp's from 12998) keeps its kind and its faces, but
  - its `doorway` (KitFace.doorway(): the kit's arch in the way through, `dungeonkit/gate`) is a bare gap: piece and file "", its family
    and kit kept (side_kits reads a way through as before, nothing stands in it);
  - its `portal.piece` (the way-in model: a hut front, the town, a waymark) is "", and `portal.gem` names the gem.
The old values ride on the portal (`gem_old_piece`, `gem_old_doorway`), so restore() puts them back.

Stage order: the Python writer of the shipped edge table is coarse_bodies.extras() (world_bake.fine_field_stage), which runs BEFORE the
surface stage lays the sockets and runs the fit check (bake/sockets/socket_fit.py). So the rule decides from the hand rows as the surface will
read them: hand_layers.gems() and socket_bed.resolve() (a row resolve() refuses keeps the old pieces). The fit check's verdict comes later
(surface.json `sockets`): the bake's own readers after the surface (mouth_land.edges_of(): the building fronts; side_pieces.extras())
call restore() with that file's rows, so a gem that failed keeps the old pieces (socket_fit.FAILED_KEEPS_OLD); the game reads the row's
fallback itself (GemStand.fronts(), LocalSpaceRoot.configure_portal())."""
from __future__ import annotations

from bake.sockets import socket_bed, socket_fit, waterway
from bake.inputs import hand_layers

FRONTING = ("instance_front", "miniature")      # the gem kinds that are a space's outside (GemSchema: their row names the `space`)


def fronts_of(rows):
    """{space: (gem id, {room ids})} of resolved gem rows (socket_bed.resolve()'s, or surface.json `sockets` rows) that are a space's
    outside: a row with a `space` and a kind of FRONTING."""
    out = {}
    for row in rows or ():
        space = row.get("space")
        if space and row.get("gem") in FRONTING:
            for one in [space] + list(row.get("also") or ()):      # (`also`: the other spaces the one model is the outside of)
                rooms = {str(r) for r in (row.get("rooms") or {})}
                rooms.update(waterway.portals(row.get("waterway")))
                ways = {(str(w["room"]), str(w["direction"])): w for w in row.get("door_ways") or ()}
                out[str(one)] = (str(row.get("id", "")), rooms, ways)
    return out


def hand_fronts(map_path, gems_path=None, pieces=None):
    """fronts_of() the hand's rows as the surface stage resolves them (surface_io: hand_layers.gems(), socket_bed.resolve() with the
    map's portable room keys): rows resolve() refuses are not in it."""
    from bake.shared import keys, mapxml
    id_of = keys.room_index({r.id: {"server": r.server} for r in mapxml.rooms_of(map_path or mapxml.default_map())})
    rows, _refused = socket_bed.resolve(hand_layers.gems(gems_path), id_of, socket_bed.gem_pieces() if pieces is None else pieces)
    return fronts_of(rows)


def fronted(e, fronts):
    """The gem id fronting edge `e`'s way in (its portal's space has a gem row and one of its faces is a room of that row), else ""."""
    p = e.get("portal")
    if not isinstance(p, dict) or not p.get("space"):
        return ""
    hit = fronts.get(str(p["space"]))
    if hit is None or not ({str(e.get("a", "")), str(e.get("b", ""))} & hit[1]):
        return ""
    return hit[0]


def leaf_opening(opening, way):
    """`opening` (a doorway's: width, height, depth, shape) cut to the model: its door way's `scale`, and never higher than the lowest wall."""
    width, height = float(opening["width"]) * way["scale"], float(opening["height"]) * way["scale"]
    if way["wall"] > 0.0:
        height = min(height, way["wall"])
    return dict(opening, width=round(min(width, float(opening["width"])), 3), height=round(height, 3))


def way_of(e, front):
    """The door way (gem_doors.door_ways()) of the front `front` that edge `e` is a face of, else None."""
    ways = front[2] if len(front) > 2 else {}
    for room, direction in ((str(e.get("a", "")), str(e.get("dir_a", ""))), (str(e.get("b", "")), str(e.get("dir_b", "")))):
        if (room, direction) in ways:
            return ways[(room, direction)]
    return None


def restore(edges, keep=None):
    n = 0
    for e in edges:
        p = e.get("portal")
        if not isinstance(p, dict) or "gem" not in p or (keep is not None and p["gem"] in keep):
            continue
        p["piece"] = p.pop("gem_old_piece", p.get("piece", ""))
        old = p.pop("gem_old_doorway", None)
        if old is not None:
            e["doorway"] = old
        e.update(p.pop("gem_old_halves", {}))
        del p["gem"]
        n += 1
    return n


def apply(edges, fronts):
    restore(edges)
    out = {}
    for e in edges:
        gem = fronted(e, fronts)
        if not gem:
            continue
        p = e["portal"]
        p["gem_old_piece"] = p.get("piece", "")
        p["piece"] = ""
        p["gem"] = gem
        if isinstance(e.get("doorway"), dict):
            p["gem_old_doorway"] = e["doorway"]
            e["doorway"] = dict(e["doorway"], piece="", file="")
        way = way_of(e, fronts[str(p["space"])])
        if way is not None and not way["owned"] and isinstance(e.get("doorway"), dict) and isinstance(e["doorway"].get("opening"), dict):
            e["doorway"]["opening"] = leaf_opening(e["doorway"]["opening"], way)
        halves = {name: e.pop(name) for name in ("doorway_a", "doorway_b") if name in e}
        if halves:
            p["gem_old_halves"] = halves
        out[gem] = out.get(gem, 0) + 1
    return out


def drawn_gems(surface):
    """The ids of the gems laid and drawn in surface.json `sockets` (`surface`, the file's document: the fit check passed), or None
    without the document or its sockets (the surface has not run: keep what apply() decided)."""
    sockets = surface.get("sockets") if isinstance(surface, dict) else None
    if not isinstance(sockets, dict):
        return None
    return {str(r.get("id")) for r in sockets.get("list") or () if r.get("laid") and r.get("drawn")}


def after_fit(edges, surface):
    """The fit check's verdict on the edges of `edges` (in place), for the bake's readers after the surface (`surface`: surface.json's
    document, bake.shared.world_io.surface_of()): a gem the check failed keeps the old pieces where socket_fit.FAILED_KEEPS_OLD says so. Returns how many
    edges were given back."""
    drawn = drawn_gems(surface)
    if drawn is None or not socket_fit.FAILED_KEEPS_OLD:
        return 0
    return restore(edges, keep=drawn)


def fitted(edges, surface):
    """`edges` after after_fit() (a gem the fit check failed keeps its old front, FAILED_KEEPS_OLD): mouth_land.edges_of()'s."""
    after_fit(edges, surface)
    return edges


def mark_doors(doors, fronts):
    """The portals' doors (bake/edges/door_sites.py doors_of()) whose way is drawn by a gem (fronted(): its space a gem row's, its room one of the
    row's) get `gem` (in place): past the side line the land is the gem's bed, so the door's threshold stops at the line (doors.threshold())
    and the way climbs from it to the gem's door on the bed (landing s1122h, 2026-11-22: 3373, 87 and 15759's thresholds reached 5 units
    into their beds, held 0.5 to 2.0 over the rooms' floors, and the verify failed them). Returns how many."""
    n = 0
    for d in doors or ():
        hit = fronts.get(str(d.get("space", "")))
        if hit is not None and str(d.get("room", "")) in hit[1]:
            d["gem"] = hit[0]
            n += 1
    return n


def marked(doors, map_path=None):
    """`doors` after mark_doors() with the hand's fronts (hand_fronts(map_path)): the list itself."""
    mark_doors(doors, hand_fronts(map_path))
    return doors
