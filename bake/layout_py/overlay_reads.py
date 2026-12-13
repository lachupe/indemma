"""What the overlay says of one room that paths read (MapOverlay.resolve's path_course and boundaries, room_props), over the overlay
state a boundary dump holds: each field laid through the room's terrain, region and own patch as RoomLook lays them (room_facts
overlay.Inheritance, the one resolver)."""
from __future__ import annotations

import hashlib

from bake.room_rules.room_facts.overlay import Inheritance
from bake.room_rules.room_facts.world import is_span, kind_of, side_of

FIELDS = ("path_course", "boundaries", "props", "baked_props", "add", "hand", "note", "remove", "suppress", "place", "fingerprints")
DOORWAY_KINDS = ("archway", "portcullis")
LISTED = "listed"
NOTE_PREFIX = "props: "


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

    @staticmethod
    def listed_items(origin_list, values, default_origin):
        result, counted = [], {}
        for value in values:
            item = dict(value) if isinstance(value, dict) else {"prop": str(value)}
            ordinal = counted.get(str(item["prop"]), 0)
            counted[str(item["prop"])] = ordinal + 1
            item["id"] = "%s:%s#%d" % (origin_list, item["prop"], ordinal)
            if "origin" not in item:
                item["origin"] = default_origin
            item["authored"] = origin_list in ("list", "hand")
            result.append(item)
        return result

    def baked_items(self, rid, patch):
        items, counted = [], {}
        for value in patch.get("baked_props", ()):
            item = dict(value)
            ordinal = counted.get(str(item["prop"]), 0)
            counted[str(item["prop"])] = ordinal + 1
            item["id"] = "baked:%s#%d" % (item["prop"], ordinal)
            item["authored"] = False
            if self.place_draws_doorway(rid, str(item["prop"])):
                item["by_place"] = True
            items.append(item)
        return items

    @staticmethod
    def fingerprint(item):
        where = str(item.get("at", [])) if item.get("origin") == "seeded" else ""
        return hashlib.md5(("%s|%s|%s" % (item["prop"], item.get("evidence", ""), where)).encode("utf-8")).hexdigest()[:8]

    def collect_items(self, rid, patch):
        if "props" in patch:
            items = self.listed_items("list", patch["props"], LISTED)
        else:
            items = self.baked_items(rid, patch)
        note = str(patch.get("note", ""))
        listed = []
        for added in self.listed_items("reading", patch.get("add", ()), "reading"):
            kind = kind_of(added["prop"])
            kept = []
            for item in items:
                other = kind_of(item["prop"])
                if (other == kind or (is_span(kind) and is_span(other))) and item not in listed:
                    continue
                kept.append(item)
            items = kept
            if "evidence" not in added and note and not note.startswith(NOTE_PREFIX):
                added["evidence"] = note
            items.append(added)
            listed.append(added)
        items.extend(self.listed_items("hand", patch.get("hand", ()), "hand"))
        named = {}
        for item in items:
            ordinal = named.get(str(item["prop"]), 0)
            named[str(item["prop"])] = ordinal + 1
            item["place_key"] = "%s#%d" % (item["prop"], ordinal)
            if not item["authored"]:
                item["print"] = self.fingerprint(item)
        return items

    def room_props(self, rid):
        patch = self.patch_of(rid)
        removed = patch.get("remove", ())
        suppressed = patch.get("suppress", ())
        places = patch.get("place", self.empty)
        prints = patch.get("fingerprints", self.empty)
        names = []
        for item in self.collect_items(rid, patch):
            name = item["prop"]
            stale = item["id"] in prints and str(prints[item["id"]]) != str(item.get("print", ""))
            hand = item.get("origin") == "hand"
            if not hand and ((item["id"] in removed and not stale) or name in suppressed or kind_of(name) in suppressed):
                continue
            if bool(item.get("by_place", False)):
                continue
            if not item["authored"]:
                item.update({} if stale else places.get(item["id"], {}))
            if item["origin"] != "seeded":
                names.append(str(name))
        return names
