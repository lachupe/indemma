"""What the overlay says of one room that paths read (MapOverlay.resolve's path_course and boundaries, room_props), over the overlay
state a boundary dump holds: each field laid through the room's terrain, region and own patch as RoomLook lays them (room_facts
overlay.Inheritance, the one resolver)."""
from __future__ import annotations

from bake.room_rules.room_facts import props_shown
from bake.room_rules.room_facts.overlay import Inheritance
from bake.room_rules.room_facts.world import kind_of, side_of

FIELDS = ("path_course", "boundaries", "props", "baked_props", "add", "hand", "note", "remove", "suppress", "place", "fingerprints")
DOORWAY_KINDS = ("archway", "portcullis")


class OverlayReads:
    def __init__(self, layout, overlay, view, terrain_of):
        """`view` the room rules' catalogue over the layout's (rule_views.CatalogueView), `terrain_of` PlaceFloor.terrain_of()."""
        self.layout = layout
        self.empty = {}
        self.inherit = Inheritance(overlay.data, FIELDS, lambda rid: view.field(rid, "area"), terrain_of)

    def patch_of(self, rid):
        return self.inherit.of(rid)

    def path_course(self, rid):
        return self.patch_of(rid).get("path_course", self.empty)

    def boundaries(self, rid):
        return self.patch_of(rid).get("boundaries", self.empty)

    def place_draws_doorway(self, rid, name):
        side = side_of(name)
        if not side or kind_of(name) not in DOORWAY_KINDS:
            return False
        for portal in self.layout.doors.portals_from.get(rid, ()):
            if str(portal.get("dir", "")) == side and str(portal.get("look", "")) == "model" and str(portal.get("icon", "")) != "path":
                return True
        return False

    def room_props(self, rid):
        return props_shown.shown_names(rid, self.patch_of(rid), self.place_draws_doorway)
