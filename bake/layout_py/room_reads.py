"""The layout state read as the room rules read a map (bake/room_rules/room_facts): the catalogue's rooms, the overlay's sections and
the layout's neighbours, so that the one Python owner of a rule (the sky, the trees) answers for the layout step too."""
from __future__ import annotations

from bake.layout_py import map_layout
from bake.room_rules.room_facts import catalogue as catalogue_mod, sky as sky_mod, trees


class Catalogue:
    field = catalogue_mod.Catalogue.field
    name = catalogue_mod.Catalogue.name
    exits_of = catalogue_mod.Catalogue.exits_of
    targets = catalogue_mod.Catalogue.targets
    entry_targets = catalogue_mod.Catalogue.entry_targets
    deathtrap = catalogue_mod.Catalogue.deathtrap

    def __init__(self, state):
        self.state = state
        self.rooms = state.rooms
        self.discovery = None


class Overlay:
    def __init__(self, state):
        self.state = state
        self.data = state.data
        self.found = state.found

    def rooms(self):
        return self.data.get("rooms", {})


class Layout:
    WORLD = map_layout.WORLD

    def __init__(self, state, same_band=None):
        self.state = state
        self.same_band = same_band

    def beside(self, rid, side):
        return map_layout.beside(self.state, rid, side, self.same_band)


class Reads:
    def __init__(self, catalogue, overlay, layout, same_band=None):
        self.catalogue = Catalogue(catalogue)
        self.overlay = Overlay(overlay) if overlay is not None else None
        self.layout = Layout(layout, same_band)
        self.sky = sky_mod.Sky(self.catalogue, self.overlay, self.layout)

    def up_a_tree(self, rid):
        return trees.up_a_tree(self.catalogue, self.overlay, rid)
