"""Everything one bake's room rules read, made once: the map, the layers, the people, the layout pieces, and the rules that need
an index over the whole map before they answer for one room (the floors' table, the water bodies of the sky, the maze)."""
from __future__ import annotations

import functools
import json
import os

from bake.common import PROJECT
from bake.room_facts import floor, look, maze, overlay as overlay_mod, people as people_mod, sky as sky_mod

PROP_RULES = "data/props/rules.json"


@functools.lru_cache(maxsize=None)
def prop_rules(project=PROJECT):
    with open(os.path.join(project, PROP_RULES), encoding="utf-8") as handle:
        return json.load(handle)


def kind_of(name):
    return name.split("@", 1)[0].split(":", 1)[0]


def side_of(name):
    return name.split("@", 1)[1].split("@", 1)[0] if "@" in name else ""


def is_span(kind):
    return str((prop_rules()["kinds"].get(kind) or {}).get("place", "")) == "span"


class World:
    def __init__(self, catalogue, overlay, people, layout, facts=None):
        from bake.room_facts import reads
        self.catalogue, self.overlay, self.people, self.layout = catalogue, overlay, people, layout
        self.facts = reads.Poured() if facts is None else facts
        self.floors = floor.Floors(catalogue, overlay, layout, self.facts)
        self.sky = sky_mod.Sky(catalogue, overlay, layout, self.facts)
        self.maze = maze.Maze(catalogue, self.sky, self.facts)
        self._looks = {}
        self._trees = None

    def climbed_into_tree(self, rid):
        from bake.room_facts import words
        from bake.room_facts import reads
        if self._trees is None:
            self._trees = Trees(self.catalogue)
        reads.touch(rid)
        reads.touch_all(self._trees.sources.get(rid, ()))
        if rid not in self._trees.found:
            return False
        name = words.room_words(self.catalogue, rid)["name"]
        if words.rx("room_facts.LAND_RISE_NAME").search(name) or words.rx("room_facts.NOT_UP_A_TREE").search(name):
            return False
        return words.rx("room_facts.FOREST_GROUND_NAME").search(name) is None or words.rx("room_facts.ALOFT_NAME").search(name) is not None

    def look_on(self, rid, side):
        from bake.sides import boundary
        return boundary.door_look(self, rid, side)

    def encloses(self, rid):
        stated = self.resolve(rid).get("building")
        if isinstance(stated, bool):
            return stated
        return self.sky.look_sky(rid) == "roofed"

    def prepare(self):
        self.floors.table()
        self.sky.prepare()
        self._trees = Trees(self.catalogue)

    def resolve(self, rid):
        from bake.room_facts import reads
        return reads.memo(self._looks, rid, lambda: look.resolve(self.catalogue, self.overlay, self.people, self.floors, rid))

    def room_props(self, rid):
        return [name for name, _ in self.room_items(rid)]

    def room_items(self, rid):
        patch = self.resolve(rid)
        items = []
        if "props" in patch:
            items = [("list", entry_name(v), "listed", None, v) for v in patch["props"]]
        else:
            items = [("baked", str(v["prop"]), str(v.get("origin", "") or ""), v, v) for v in patch.get("baked_props", [])]
        for added in patch.get("add", []):
            name = entry_name(added)
            kind = kind_of(name)
            items = [i for i in items if not (kind_of(i[1]) == kind or (is_span(kind) and is_span(kind_of(i[1])))) or i[0] == "reading"]
            evidence = dict(added) if isinstance(added, dict) else {"prop": name}
            note = str(patch.get("note", ""))
            if "evidence" not in evidence and note and not note.startswith("props: "):
                evidence["evidence"] = note
            items.append(("reading", name, str(evidence.get("origin", "reading")), evidence, added))
        items.extend(("hand", entry_name(v), str(v.get("origin", "hand")) if isinstance(v, dict) else "hand", None, v) for v in patch.get("hand", []))
        removed = patch.get("remove", [])
        suppressed = patch.get("suppress", [])
        prints = patch.get("fingerprints", {})
        counted = {}
        shown = []
        for list_name, name, origin, entry, value in items:
            ordinal = counted.get((list_name, name), 0)
            counted[(list_name, name)] = ordinal + 1
            item_id = "%s:%s#%d" % (list_name, name, ordinal)
            if origin == "seeded":
                continue
            hand = origin == "hand"
            stale = item_id in prints and entry is not None and str(prints[item_id]) != fingerprint(name, entry, origin)
            if not hand and ((item_id in removed and not stale) or name in suppressed or kind_of(name) in suppressed):
                continue
            shown.append((name, value if isinstance(value, dict) else {}))
        return shown


def fingerprint(name, entry, origin):
    import hashlib
    where = str(entry.get("at", [])) if origin == "seeded" else ""
    return hashlib.md5(("%s|%s|%s" % (name, entry.get("evidence", ""), where)).encode("utf-8")).hexdigest()[:8]


def entry_name(value):
    return str(value["prop"]) if isinstance(value, dict) else str(value)


class Trees:
    def __init__(self, catalogue):
        self.found, self.sources = set(), {}
        for rid in catalogue.rooms:
            for target in catalogue.targets(rid, "up"):
                self.sources.setdefault(target, []).append(rid)
                if catalogue.field(rid, "terrain") == "FOREST" and catalogue.field(target, "terrain") == "FOREST":
                    self.found.add(target)
