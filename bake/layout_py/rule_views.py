"""The room rules' Python readers (room_facts: Catalogue, Sky, Maze, trees) over the catalogue, overlay and layout state of a boundary
dump, so that the layout port asks the one sky rule, the one maze rule and the one tree rule and keeps none of its own."""
from __future__ import annotations

from bake.layout_py import map_layout
from bake.room_rules.room_facts import catalogue as catalogue_mod, maze as maze_mod, sky as sky_mod, trees


class CatalogueView(catalogue_mod.Catalogue):
    def __init__(self, catalogue):
        self.state = catalogue
        self.rooms = {rid: dict(entry, coord=tuple(int(v) for v in entry["map_position_enu"])) for rid, entry in catalogue.rooms.items()}
        self.cells = catalogue.cells
        self.discovery = None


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


class Reads:
    def __init__(self, catalogue, overlay, layout):
        self.catalogue = CatalogueView(catalogue)
        self.overlay = OverlayView(overlay) if overlay is not None else None
        self.layout = LayoutBeside(layout)
        self.sky = sky_mod.Sky(self.catalogue, self.overlay, self.layout)

    def up_a_tree(self, rid):
        return trees.up_a_tree(self.catalogue, self.overlay, rid)


def sky_and_maze(catalogue, overlay, layout):
    reads = Reads(catalogue, overlay, layout)
    return reads.catalogue, reads.sky, maze_mod.Maze(reads.catalogue, reads.sky)
