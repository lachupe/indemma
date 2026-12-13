"""The room rules' Python readers (room_facts: Catalogue, Sky, Maze) over the catalogue and overlay state of a boundary dump, so
that the layout port asks the one sky rule and the one maze rule and keeps none of its own."""
from __future__ import annotations

from bake.layout_py import map_layout
from bake.room_rules.room_facts import catalogue as catalogue_mod, maze as maze_mod, sky as sky_mod


class CatalogueView(catalogue_mod.Catalogue):
    def __init__(self, catalogue):
        self.rooms = {rid: dict(entry, coord=tuple(int(v) for v in entry["map_position_enu"])) for rid, entry in catalogue.rooms.items()}
        self.cells = catalogue.cells
        self.discovery = None


class OverlayView:
    def __init__(self, overlay):
        self.data = overlay.data

    def rooms(self):
        return self.data.get("rooms", {})


class LayoutBeside:
    def __init__(self, layout):
        self.layout = layout

    def beside(self, rid, side):
        return map_layout.beside(self.layout, rid, side)


def sky_and_maze(catalogue, overlay, layout):
    view = CatalogueView(catalogue)
    sky = sky_mod.Sky(view, OverlayView(overlay), LayoutBeside(layout))
    return view, sky, maze_mod.Maze(view, sky)
