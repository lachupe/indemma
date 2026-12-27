"""The room rules' Python readers (room_facts: Catalogue, Sky, Maze, trees) over the catalogue, overlay and layout state of a boundary
dump, so that the layout port asks the one sky rule, the one maze rule and the one tree rule and keeps none of its own."""
from __future__ import annotations

from bake.layout_py import map_layout
from bake.room_rules.room_facts import catalogue as catalogue_mod, floor as floor_mod, maze as maze_mod, sky as sky_mod, trees


class CatalogueView(catalogue_mod.Catalogue):
    def __init__(self, catalogue):
        self.state = catalogue
        self.rooms = {rid: dict(entry, coord=tuple(int(v) for v in entry["map_position_enu"])) for rid, entry in catalogue.rooms.items()}
        self.cells = catalogue.cells
        self._room_servers = {rid: {"server": str(entry.get("server_id", ""))} for rid, entry in catalogue.rooms.items()}
        self._resolvers = {}
        self.discovery = None
        self.reads = None


class OverlayView:
    def __init__(self, overlay):
        self.data = overlay.data
        self.found = overlay.found

    def rooms(self):
        return self.data.get("rooms", {})


class LayoutBeside:
    def __init__(self, layout):
        self.layout = layout

    def beside(self, rid, side):
        return map_layout.beside(self.layout, rid, side)

    def beside_stamp(self):
        return map_layout.version_stamp(self.layout)

    WORLD = map_layout.WORLD

    def space_of(self, rid):
        return map_layout.space_of(self.layout, rid)

    def family_of(self, space):
        return str(map_layout.space(self.layout, space).get("family", ""))

    def space_rooms(self, space):
        cells = self.layout.frames.cells.get(space, {})
        return [str(room) for rooms in cells.values() for room in rooms]


class SpacesView:
    WORLD = map_layout.WORLD

    def __init__(self, layout):
        self.layout = layout

    def space_of(self, rid):
        return map_layout.space_of(self.layout, rid)

    def family_of(self, space):
        frames = self.layout.frames
        found = frames.spaces[space] if space in frames.spaces else frames.groups.get(space, {})
        return str(found.get("family", ""))

    def space_rooms(self, space):
        return [str(room) for rooms in self.layout.frames.cells.get(space, {}).values() for room in rooms]


def terrain_reader(catalogue, overlay, layout):
    """PlaceFloor.terrain_of() over the layout's state as it stands when first asked: the room rules' Floors, made on the first ask."""
    made = []

    def terrain_of(rid):
        if not made:
            made.append(floor_mod.Floors(CatalogueView(catalogue), OverlayView(overlay), SpacesView(layout)))
        return made[0].terrain_of(rid)
    return terrain_of


class Reads:
    def __init__(self, catalogue, overlay, layout):
        self.catalogue = CatalogueView(catalogue)
        self.overlay = OverlayView(overlay) if overlay is not None else None
        self.layout = LayoutBeside(layout)
        self.sky = sky_mod.Sky(self.catalogue, self.overlay, self.layout)
        self.catalogue.reads = self
        self.worked, self.folk, self.looks = {}, None, {}

    @property
    def floors(self):
        return floors_of(self.catalogue.state, self.layout.layout, self.catalogue)

    def up_a_tree(self, rid):
        return trees.up_a_tree(self.catalogue, self.overlay, rid)

    def resolve(self, rid):
        from bake.room_rules.room_facts import look, people
        if rid not in self.looks:
            if self.folk is None:
                self.folk = people.People.of_doc(self.catalogue, self.catalogue.state.meta["place_people"])
            self.looks[rid] = look.resolve(self.catalogue, self.overlay, self.folk, self.floors, self.sky, rid)
        return self.looks[rid]


def floors_of(catalogue, layout, view=None):
    """PlaceFloor's table of a catalogue (floor.Floors), made once and held where MapCatalogue holds it (place_floors)."""
    held = catalogue.props.get("place_floors")
    if isinstance(held, floor_mod.Floors):
        return held
    made = floor_mod.Floors.held(view or CatalogueView(catalogue), LayoutBeside(layout), catalogue.rock_floors, catalogue.open_skies,
                                 catalogue.laid_floors, catalogue.dry_rooms)
    catalogue.props["place_floors"] = made
    return made


def sky_and_maze(catalogue, overlay, layout):
    reads = Reads(catalogue, overlay, layout)
    return reads.catalogue, reads.sky, maze_mod.Maze(reads.catalogue, reads.sky)
