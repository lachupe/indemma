"""Transformer `layout_rooms`: the layout facts a room rule reads, one `layout_room` piece a room key (bake/room_rules/room_facts/layout.py says the
fields), one `layout_space` piece a frame's space (its record, as the frames rules read it), the `layout_room` piece `meta` (what holds
for the whole map), one `layout_stair` piece a room with a front stair (fact way.front_stair: the placed ways of every space's front room
and entrance entered up or down), the settle sections (`layout_storey`, `layout_land`) and the raised pairs (`layout_elevation`); the
front stairs exported as front_stairs.json with its binary twin where --front-stairs names it. A frame's record that moves changes its own
piece only.

The producer is the layout port (FEAT.599), story off and no land: the map, the shipped layers with the props pieces and the people step's
record laid out (bake/layout_py: layers 1-8), the vertical seat (seat_vertical), then the emit (layout_emit, front_stairs) over the live
state, every float as Godot's JSON text gives it.

    python3 -m bake.layout_rooms.transform_layout_rooms --map=M --front-stairs=FILE --people=FILE [--store=P] [--readings=DIR] [--no-ingest]

A move inside a stable portal frame updates the views of that frame and its connections. A structural edit, unknown
history or code change rebuilds the full layout. An isolated storey in a pinned portal needs only the local frame."""
from __future__ import annotations

import json
import os
import sys

from bake.shared import godot_variant
from bake.shared.common import PROJECT
from bake.inputs import input_view, layout_members
from bake.inputs.transform import Step, WHOLE_MAP
from bake.layout_rooms.kinds import ELEVATION, LAND, META, NAME, OUTPUT, SCHEMA, SPACE, STAIR, STAIRS_SCHEMA, STOREY

INDEXES = {OUTPUT: layout_members.tokens}
REACH = WHOLE_MAP
SKIPPABLE = True
INPUTS = ("room", "exit", "cell", "entry", "people", "props_room")
PROPS_LAYER = "store:props_room"
RUN = {"map": None, "front_stairs": ""}


class LandFolderNotEmpty(RuntimeError):
    pass


def no_land():
    from bake.shared import paths
    folder = os.path.join(paths.scratch(), "layout_rooms", "no_land")
    os.makedirs(folder, exist_ok=True)
    if os.listdir(folder):
        raise LandFolderNotEmpty("layout_rooms reads no land, and %s is not empty" % folder)
    return folder


class Laid:
    def __init__(self, state, readers, emit, world, rooms, land, positions):
        self.state, self.readers, self.emit, self.world, self.rooms, self.land, self.positions = state, readers, emit, world, rooms, land, positions
        self.held, self.front = None, {}

    def stage_world(self):
        """A fresh World of the room rules over the layout this Laid laid out (its live views), with its catalogue, overlay and people:
        what the step's final way decisions read beside their LandLayout of the same stage."""
        from bake.layout_rooms import layout_emit
        from bake.room_rules.room_facts.world import World
        world = World(self.rooms, self.world.overlay, self.world.people, layout_emit.LiveLayout(self.emit))
        world.prepare()
        return world

    def stamp(self):
        from bake.layout_py import map_layout
        state = self.state
        return map_layout.version_stamp(state.layout), state.overlay.props["forgotten"], id(self.readers.world)

    def views(self):
        """The room rules' reads and the ground records of the live state, one pair a stamp (the layout version, the overlay's forgotten
        resolutions, the world the readers hold): kept while it holds, made again when any moves (the seat, its overlay reset, attach)."""
        from bake.layout_py import ground_records, rule_views
        stamp = self.stamp()
        if self.held is None or self.held[0] != stamp:
            state = self.state
            reads = rule_views.Reads(state.catalogue, state.overlay, state.layout)
            self.held = (stamp, reads, ground_records.Records(reads, state.layout))
        return self.held[1:]


def place(state, surface=None):
    """Layers 4-8 of a loaded state (LayoutPipeline._lay_out): the spaces, relief and elevation, the paths (on `surface`, a land step's
    WorldSurface, None where the load holds none) and the water."""
    from bake.layout_py import layout_land, layout_spaces, path_rules, relief_scale, space_elevation, water_flow
    from bake.layout_py import map_layout as ml
    catalogue, overlay, layout = state.catalogue, state.overlay, state.layout
    ml.put(layout, "_catalogue_ref", catalogue)
    settled = layout_spaces.settle_spaces(layout, state.extra["spaces"], state.rules, state.extra["positions"])
    layout_spaces.lay_out_spaces(layout, settled["holder"], state.rules, settled)
    relief_scale.apply(layout, overlay)
    layout_land.apply_elevation(layout, space_elevation.solve(catalogue, overlay, layout))
    path_rules.find_all(layout, catalogue, overlay, surface)
    water_flow.lay_water(catalogue, overlay, layout)
    return state


def lay_out(map_path, people, props, props_layer, project=PROJECT, land=None, state=None):
    """Layers 1-9 of the layout over the map seed: the load (layout_load.load; `land` a land step's inputs, land_input.of_step, None for
    3l's no land; `state` an already loaded state, the found tool's), place(), then the vertical seat over the way rules on the live
    state."""
    from bake.layout_py import layout_load
    if state is None:
        state = layout_load.load(map_path, project, people, props, props_layer, land=land)
    place(state, land.surface if land is not None else None)
    return seated(state, map_path, people, props, project, land)


def ways_laid(made):
    """The way rules' LandLayout over the live state of `made`, on its ground records of the layout version (Laid.views)."""
    from bake.layout import land_layout
    return land_layout.LandLayout.of_state(made.state.layout, made.land, made.positions, made.views()[1])


def rule_catalogue(catalogue):
    """The room rules use the seed in numeric order and share the parsed fields and exits with the layout."""
    from bake.room_rules.room_facts.catalogue import Catalogue
    from bake.shared import keys
    return Catalogue({
        rid: {"room_id": rid, "server_id": room["server_id"], "name": room["name"], "fields": room["fields"],
              "exits": room["exits"], "coord": tuple(room["map_position_enu"]),
              "key": keys.SERVER_PREFIX + room["server_id"] if room["server_id"] else keys.unserved_key(rid)}
        for rid, room in sorted(catalogue.rooms.items(), key=lambda item: int(item[0]))
    })


def seated(state, map_path, people, props, project=PROJECT, land=None):
    from bake.edges import land_ask
    from bake.layout import land_layout
    from bake.layout_rooms import layout_emit, seat_vertical
    from bake.room_rules.room_facts.overlay import Overlay
    from bake.room_rules.room_facts.people import People
    from bake.room_rules.room_facts.world import World
    from bake.ways import ground_placed, placed_ways
    catalogue, overlay, layout = state.catalogue, state.overlay, state.layout
    rooms = rule_catalogue(catalogue)
    readers = layout_emit.Readers(catalogue, overlay, layout)
    emit = layout_emit.Emit(catalogue, overlay, readers)
    world = World(rooms, Overlay.load(rooms, project, props=props), People.of_doc(rooms, people), layout_emit.LiveLayout(emit))
    world.prepare()
    positions = {rid: tuple(rooms.rooms[rid]["coord"]) for rid in rooms.keys}
    ground = land_layout.Land.of_surface(land.surface, land.source) if land is not None else land_layout.SampledLand(no_land())
    made = Laid(state, readers, emit, world, rooms, ground, positions)
    made.front = land.front if land is not None else {}
    shell = ()
    if land is not None and land.shell:
        from bake.layout_py import map_elevation
        shell = map_elevation.shell_store(catalogue).owned
    front, ends = (land.front, land.ends) if land is not None else ({}, None)
    seat_vertical.commit_seat(layout, overlay, placed_ways.Ways(world, land_ask.Live(layout), ways_laid(made), shell, ground_placed.Ground(), front, ends))
    return made


def baked(made):
    """The layout's records of itself after the seat (layout_facts.fill, LayoutFacts.fill) over the live state of `made`, then the state as
    BakedLayout keeps it (baked_layout.state_of): what a land step puts as its layout pieces."""
    from bake.layout import baked_layout
    from bake.layout_py import layout_facts
    from bake.ways import ground_asks
    state = made.state
    made.readers.attach(made.world)
    asks = ground_asks.GroundAsks(ways_laid(made))
    reads, records = made.views()
    layout_facts.fill(layout_facts.Facts(reads, made.world, state.catalogue, state.overlay, state.layout), asks, records.grounds)
    return baked_layout.state_of(state.catalogue, state.layout)


def baked_ways(made):
    """The layout slice the ways steps (6w, 8s) read through LandLayout: only the 13 ground record keys and 11 layout fields LandLayout reads."""
    from bake.layout import baked_layout
    from bake.layout_py import ground_records
    from bake.layout_py import map_layout as ml
    state = made.state
    made.readers.attach(made.world)
    reads, records = made.views()
    ml.put(state.layout, "grounds", ground_records.records(reads, state.layout, made.world, None, records.grounds, ground_records.WAY_KEYS))
    return baked_layout.way_state_of(state.catalogue, state.layout)


def land_step(mode, map_path, folder, props, people, front, project=PROJECT, edges=None):
    """A land step's layout (6e, 6w, 8s) on its own in/ folder `folder` (land_input.of_step: the land, the story, the edge table where the
    mode reads one, the way records' ends, the front stairs and the people record), laid out through the seat."""
    from bake.layout_py import land_input
    land = land_input.of_step(mode, folder, edges=edges, people=people, front=front)
    return lay_out(map_path, land.people, props, PROPS_LAYER, project, land)


def prepared(map_path, tx, project):
    from bake.people import people_pieces
    from bake.props import pieces as props_pieces
    return lay_out(map_path, people_pieces.doc_of(tx), props_pieces.rooms_of(tx), PROPS_LAYER, project)


def produce(map_path, tx, project=PROJECT, say=print, made=None):
    from bake.edges import land_ask
    from bake.layout_py import map_layout as ml
    from bake.layout_rooms import front_stairs, layout_emit
    from bake.shared import plate_rim
    from bake.ways import ground_placed, placed_ways
    say("layout_rooms: the layout of the whole map")
    if made is None:
        made = prepared(map_path, tx, project)
    catalogue, overlay, layout = made.state.catalogue, made.state.overlay, made.state.layout
    stairs = front_stairs.made(placed_ways.Ways(made.world, land_ask.Asked({}), ways_laid(made), [], ground_placed.Ground(), {}), layout,
                               plate_rim.HOLE_MARGIN)
    made.readers.attach(made.world)
    views, spaces = made.emit.rooms()
    settle = layout_emit.settle_of(catalogue, layout)
    settle["land"]["river_cells"] = sorted(list(cell) for cell in layout.land.river_cells)
    return layout_emit.godot_json({"schema": SCHEMA, "paths_drawn": layout.paths_drawn, "has_elevation": ml.has_elevation(layout), "spaces": spaces,
                                   "rooms": views, "front_stairs": stairs, "settle": settle,
                                   "elevation": layout_emit.elevation_of(layout)})


def pieces(made, keys):
    out = {(OUTPUT, keys[mm_id]): view for mm_id, view in made["rooms"].items() if mm_id in keys}
    out[(OUTPUT, META)] = {"schema": SCHEMA, "paths_drawn": bool(made["paths_drawn"]), "has_elevation": bool(made["has_elevation"])}
    for space, record in made["spaces"].items():
        out[(SPACE, space)] = record
    for mm_id, ends in made["front_stairs"]["rooms"].items():
        out[(STAIR, keys[mm_id])] = ends
    for section, value in made["settle"]["storeys"].items():
        out[(STOREY, section)] = value
    for section, value in made["settle"]["land"].items():
        out[(LAND, section)] = value
    for rec in made["elevation"]:
        out[(ELEVATION, "%s|%s" % (rec["lower"], rec["upper"]))] = rec
    return out


def spaces_of(tx):
    return dict(tx.all(SPACE))


def all_calls(got):
    return set(got.keys.values()) | {META}


def moved_frames(changed, tx):
    seen = tx.step(NAME)["seen"]
    frames = {}
    for kind, key in changed:
        if kind != "entry" or not key.startswith(input_view.LAYOUT_ROOM) or tx.changed_fields(kind, key, seen) != {"local"}:
            return None
        before = tx.get(OUTPUT, input_view.room_named(key))
        if not before or before["realised"] or not before["frame"] or before["parents"] != [""]:
            return None
        frame = before["frame"]
        local = (tx.get(kind, key) or {}).get("local")
        if local is not None and (not isinstance(local, dict) or local.get("space") != frame):
            return None
        old = tx.get(SPACE, frame)
        if not old or old["display"] != "portal" or old["footprints"] or old["front_way"]["dir"] in ("up", "down"):
            return None
        frames[frame] = old
    return frames


def connected(made, frames):
    from bake.layout_py import map_layout as ml
    from bake.layout_rooms import layout_emit
    layout = made.state.layout
    ml.build_incoming(layout)
    selected = set()
    for frame, old in frames.items():
        if frame not in layout.frames.spaces or layout.frames.children.get(frame):
            return None
        if layout_emit.godot_json(layout_emit.frame_space(layout, frame)) != old:
            return None
        selected.add(old["front"])
        for rid in old["members"]:
            if ml.frame_of(layout, rid) != frame or ml.realised(layout, rid):
                return None
            selected.add(rid)
            selected.update(layout.frames.incoming.get(rid, ()))
            for way in layout.rooms[rid]["exits"].values():
                selected.update(way.get("outgoing", ()))
    return {str(rid) for rid in selected if str(rid) in layout.rooms}


def wakes(changed, tx, got):
    from bake.layout_py import map_layout as ml
    frames = moved_frames(changed, tx)
    if not frames:
        return None
    if len(changed) == 1:
        from bake.layout_rooms import portal_move
        frame, space = next(iter(frames.items()))
        key = input_view.room_named(next(iter(changed))[1])
        local = portal_move.move(tx, got, key, frame, space)
        if local:
            print("layout_rooms: isolated storey in", frame)
            got.notes["local"] = local
            return {key for kind, key in local}
    made = prepared(RUN["map"], tx, got.project)
    got.notes[NAME] = made
    selected = connected(made, frames)
    if not selected:
        print("layout_rooms: the shape or membership of a frame changed")
        return None
    by_id = {rid: made.rooms.keys[rid] for rid in selected}
    for rid, key in by_id.items():
        old = tx.get(OUTPUT, key)
        if not old or old["realised"] or old["frame"] != ml.frame_of(made.state.layout, rid) or tx.get(STAIR, key) is not None:
            print("layout_rooms: the frame reaches a stair or a room seated on land", rid)
            return None
    got.notes["selected"] = by_id
    return set(by_id.values())


def compute(calls, tx, got):
    notes = got.notes
    if "local" in notes:
        return notes["local"]
    state = notes.get(NAME)
    if state is not None and "selected" in notes:
        from bake.layout_rooms import layout_emit
        state.readers.attach(state.world)
        ids = notes["selected"]
        views, _ = state.emit.rooms(sorted(ids))
        return {(OUTPUT, ids[rid]): layout_emit.godot_json(view) for rid, view in views.items()}
    made = produce(RUN["map"], tx, got.project, made=state)
    keys = {str(i): k for i, k in got.keys.items()}
    return {piece: value for piece, value in pieces(made, keys).items() if calls.intersection(makers(piece[0], piece[1], value))}


def makers(kind, key, value):
    return (META,) if kind in (SPACE, STAIR, STOREY, LAND, ELEVATION) else (key,)


def stairs_text(stairs, keys):
    ids = {key: str(mm_id) for mm_id, key in keys.items()}
    rooms = {ids[key]: ends for key, ends in stairs.items()}
    return json.dumps({"schema": STAIRS_SCHEMA, "rooms": rooms}, sort_keys=True, separators=(",", ":"), ensure_ascii=False).encode("utf-8")


def write_stairs(data, out):
    os.makedirs(os.path.dirname(os.path.abspath(out)), exist_ok=True)
    if os.path.islink(out):
        os.unlink(out)
    temporary = out + ".part"
    with open(temporary, "wb") as handle:
        handle.write(data)
    os.replace(temporary, out)
    godot_variant.write_twin(out)


def export(tx, got, say=print):
    stairs = dict(tx.all(STAIR))
    out = RUN.get("front_stairs") or ""
    if out:
        made = got.notes.get(NAME)
        keys = {made.rooms.ids[key]: key for key in stairs} if made else {tx.get("room", key)["map_id"]: key for key in stairs}
        write_stairs(stairs_text(stairs, keys), out)
    say("layout_rooms: the front stairs of %d rooms -> %s" % (len(stairs), out))
    return len(stairs)


def seeded(argv):
    """A layout step's command run again under PYTHONHASHSEED=0 (the layout's sets in one order every run), unless called with words."""
    if argv is None and os.environ.get("PYTHONHASHSEED") != "0":
        os.execve(sys.executable, [sys.executable] + sys.orig_argv[1:], dict(os.environ, PYTHONHASHSEED="0"))


def words(argv=None):
    from bake.inputs import transform
    parser = transform.arguments("The layout facts the room rules read, one layout_room piece a room.")
    parser.add_argument("--front-stairs", default=None, help="where front_stairs.json and its twin are written: the step's out/front_stairs.json (required)")
    taken = parser.parse_args(argv)
    if not taken.front_stairs:
        parser.error("--front-stairs=FILE is required: the step writes its out/")
    return taken


STEP = Step(NAME, INPUTS, REACH, all_calls, compute, makers, export,
            wakes=wakes, SKIPPABLE=SKIPPABLE, INDEXES=INDEXES)


def main(argv=None):
    from bake.inputs import transform
    from bake.shared import paths
    from bake.shared.store import Store, store_path
    seeded(argv)
    a = words(argv)
    RUN.update(map=a.map or paths.map_path(), front_stairs=a.front_stairs or "")
    store = Store(a.store or store_path())
    try:
        transform.run(STEP, store, RUN["map"], a.readings, ingest=not a.no_ingest)
    finally:
        store.close()
    return 0


if __name__ == "__main__":
    sys.exit(main())
