"""The room rules' Python readers (room_facts: Catalogue, Sky, Maze) over the catalogue and overlay state of a boundary dump, so
that the layout port asks the one sky rule and the one maze rule and keeps none of its own."""
from __future__ import annotations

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


def sky_and_maze(catalogue, overlay, reads):
    view = CatalogueView(catalogue)
    sky = sky_mod.Sky(view, OverlayView(overlay), reads)
    return view, sky, maze_mod.Maze(view, sky)
