"""Room placement and vertical seating shared by the dry layout and the land steps."""
from __future__ import annotations

import os
import sys

from bake.shared.common import PROJECT

PROPS_LAYER = "store:props_room"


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
    layout_spaces.lay_out_spaces(layout, settled["holder"], state.rules, settled, state.space_types)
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
              "key": keys.room_key(rid, room["server_id"])}
        for rid, room in sorted(catalogue.rooms.items(), key=lambda item: int(item[0]))
    })


def seated(state, map_path, people, props, project=PROJECT, land=None):
    from bake.edges import land_ask
    from bake.layout import land_layout
    from bake.layout_rooms import layout_emit, seat_vertical
    from bake.room_rules.room_facts.overlay import Overlay
    from bake.room_rules.room_facts.people import People
    from bake.room_rules.room_facts.world import World
    from bake.shared.overlay_defaults import LAYOUT
    from bake.ways import ground_placed, placed_ways
    catalogue, overlay, layout = state.catalogue, state.overlay, state.layout
    rooms = rule_catalogue(catalogue)
    readers = layout_emit.Readers(catalogue, overlay, layout)
    emit = layout_emit.Emit(catalogue, overlay, readers)
    world = World(rooms, Overlay.load(rooms, project, LAYOUT, props), People.of_doc(rooms, people), layout_emit.LiveLayout(emit))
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


def land_step(mode, map_path, folder, props, people, front, project=PROJECT, edges=None):
    """A land step's layout (6e, 6w, 8s) on its own in/ folder `folder` (land_input.of_step: the land, the story, the edge table where the
    mode reads one, the way records' ends, the front stairs and the people record), laid out through the seat."""
    from bake.layout_py import land_input
    land = land_input.of_step(mode, folder, edges=edges, people=people, front=front)
    return lay_out(map_path, land.people, props, PROPS_LAYER, project, land)


def seeded(argv):
    """A layout step's command run again under PYTHONHASHSEED=0 (the layout's sets in one order every run), unless called with words."""
    if argv is None and os.environ.get("PYTHONHASHSEED") != "0":
        os.execve(sys.executable, [sys.executable] + sys.orig_argv[1:], dict(os.environ, PYTHONHASHSEED="0"))
