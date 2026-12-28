from __future__ import annotations

from functools import cached_property

from bake.edges import accents, checks, doors as door_rules, exits, frames, houses, kinds, kit_face, land_ask, land_if, one_way, portal_look, portals as portal_rules, records, runs, way_sides
from bake.inputs import reading_rows
from bake.shared.common import PROJECT
from bake.room_rules import wall_kits
from bake.room_rules.room_facts import presentation as p, reads, words
from bake.room_rules.room_facts.catalogue import OPPOSITE, SIDES, Catalogue
from bake.room_rules.room_facts.layout import Layout
from bake.room_rules.room_facts.overlay import Overlay
from bake.room_rules.room_facts.people import People
from bake.room_rules.room_facts.secrets_hidden import SecretsHidden
from bake.room_rules.room_facts.world import World
from bake.room_rules.side_records import boundary



class Step(World):
    def __init__(self, catalogue, overlay, people, layout, project=PROJECT):
        super().__init__(catalogue, overlay, people, layout, reads.Valued())
        self.project = project
        self.land = land_ask.Asked()
        self.records = None

    @cached_property
    def instance_readings(self):
        return reading_rows.instance_readings(self.project)

    def look_on(self, rid, side):
        return SecretsHidden.known(self.catalogue, lambda: self.found_look(rid, side))

    def found_look(self, rid, side):
        held = self.records.doors.door(rid, SIDES[side])
        if held:
            return str(held["look"])
        return reads.memo(self.records.loose, (rid, side), lambda: boundary.door_look(self, rid, side))

    @classmethod
    def of_seed(cls, map_folder, layout, people, props=None):
        catalogue = Catalogue.read(map_folder)
        step = cls(catalogue, Overlay.load(catalogue, props=props), People.read(catalogue, people), Layout(layout["rooms"], bool(layout.get("paths_drawn", True)), bool(layout.get("has_elevation", False)),
                                                                                      layout.get("spaces")))
        step.prepare()
        return step

    def portal_way(self, rid, side):
        direction = SIDES[side]
        layout = self.layout
        if direction in layout.portal_dirs(rid) or side in layout.side_models(rid):
            return True
        far = p.far_end(self, rid, direction)
        if not far:
            return False
        if layout.space_of(far) != layout.space_of(rid) or layout.frame_of(far) != layout.frame_of(rid):
            return True
        back = OPPOSITE[direction]
        across = p.far_end(self, far, back)
        if across and across != rid:
            return False
        return back in layout.portal_dirs(far) or (side + 2) % 4 in layout.side_models(far)

    def through(self, edge):
        if edge["passage"] == "water":
            return True
        for rid, direction, leads in ((edge["a"], edge["dir_a"], edge["exit_a"]), (edge["b"], edge["dir_b"], edge["exit_b"])):
            if not leads:
                continue
            flags = self.catalogue.exits_of(rid).get(direction, {}).get("flags", ())
            if "ROAD" in flags or "RANDOM" in flags or p.road(self, rid, direction):
                return True
            if direction in SIDES and boundary.edge_of_space(self, rid, SIDES.index(direction)) and boundary.open_space_edge(self, rid):
                return True
        return False

    def vertical_way(self, edge):
        c = self.catalogue
        origin, direction = (edge["a"], edge["dir_a"]) if edge["exit_a"] else (edge["b"], edge["dir_b"])
        said = self.layout.way(origin, direction)
        higher = edge["b"] if edge["dir_a"] == "up" else edge["a"]
        return {"kind": str(said.get("kind", "")), "material": str(said.get("material", "")), "origin": str(said.get("origin", "")),
                "mine": portal_look.mine_of(words.joined(c, higher) if higher in c.rooms else "")}

    def decide(self, edge, own, doors, portals):
        c = self.catalogue
        vertical = edge["dir_a"] not in SIDES
        if edge["one_way"]:
            edge["high_face"] = "a" if edge["exit_a"] else "b"
            origin, direction, to = (edge["a"], edge["dir_a"], edge["b"]) if edge["exit_a"] else (edge["b"], edge["dir_b"], edge["a"])
            said = one_way.of(self, origin, direction, to)
            edge["one_way_kind"], edge["cue"] = said["kind"], said["cue"]
        portal_a = water = False
        if vertical:
            edge["passage"] = "vertical"
            edge["way"] = self.vertical_way(edge)
            edge["door"] = doors.vertical(edge)
            edge["way_kind"] = "door" if edge["door"] else edge["way"]["kind"]
            edge["portal"] = portals.of(edge, not own)
        else:
            side_a = SIDES.index(edge["dir_a"])
            edge["closure_a"] = accents.closure(self, edge["a"], side_a)
            edge["closure_b"] = accents.closure(self, edge["b"], SIDES.index(edge["dir_b"]))
            portal_a = self.portal_way(edge["a"], side_a)
            water = kinds.crosses_water(self.floors.terrain_of(edge["a"]), self.floors.terrain_of(edge["b"]))
            edge["passage"] = "into-space" if portal_a else "water" if water else "climb" if p.climb_side(self, edge["a"], side_a) else "level"
            edge["door"] = doors.door(edge["a"], edge["dir_a"])
            edge["doorway_prop"] = doors.doorway_prop(edge)
            edge["portal"] = portals.of(edge, not own)
            if portal_rules.unmodelled(edge):
                portal_a = False
                edge["passage"] = "water" if water else "climb" if p.climb_side(self, edge["a"], side_a) else "level"
            accent = str(edge["closure_a"].get("accent", "")) or str(edge["closure_b"].get("accent", ""))
            door_class = ("hidden" if str(edge["door"].get("cover", "")) else "door") if edge["door"] else ""
            doorway = bool(edge["doorway_prop"])
            edge["way_kind"] = kinds.way_kind_of(accent, water, door_class, portal_a, doorway) or "open"
            if edge["way_kind"] == "open" and not edge["door"] and edge["passage"] != "water":
                edge["way_kind"] = door_rules.arch_named(self, edge, doorway and not portal_a) or "open"
        hidden = secret = False
        for rid, direction in ((edge["a"], edge["dir_a"]), (edge["b"], edge["dir_b"])):
            entry = c.exits_of(rid).get(direction, {})
            hidden = hidden or "HIDDEN" in entry.get("door_flags", ())
            secret = secret or p.secret_door(entry)
        edge["discovery"] = {"secret": secret, "hidden": hidden, "secret_a": secret and doors.face_secret(edge["a"], edge["dir_a"]),
                             "secret_b": secret and bool(edge["b"]) and doors.face_secret(edge["b"], edge["dir_b"])}
        edge["class_pair"] = "%s>%s/%s" % (kinds.group(c.field(edge["a"], "terrain", "")), kinds.group(c.field(edge["b"], "terrain", "")),
                                          edge["passage"])
        leads = edge["exit_a"] or edge["exit_b"]
        named = any(bool(x.get("named", False)) or bool(x.get("named_opening", "")) for x in (edge["closure_a"], edge["closure_b"]))
        barred = bool(edge["door"]) or named or bool(edge["doorway_prop"]) or edge["way_kind"] in ("ford", "hidden")
        edge["through"] = not vertical and leads and self.through(edge)
        hand = ""
        if not vertical and not leads:
            side_a = SIDES.index(edge["dir_a"])
            if boundary.hand_none(self, edge["a"], side_a, self.layout.beside(edge["a"], side_a)):
                hand = "none"
        edge["kind"], edge["kind_by"] = kinds.kind_from(hand=hand, vertical=vertical, drawn=(edge["passage"] == "into-space" or bool(edge["portal"])) and not portal_rules.unmodelled(edge),
                                                        through=edge["through"] and not barred,
                                                        opening=bool(edge["way_kind"]) and edge["way_kind"] != "open", exit=leads)

    def decide_void(self, edge, doors):
        vertical = edge["dir_a"] not in SIDES
        if not vertical:
            edge["closure_a"] = accents.closure(self, edge["a"], SIDES.index(edge["dir_a"]))
            edge["door"] = doors.door(edge["a"], edge["dir_a"])
            if edge["door"]:
                edge["way_kind"] = "hidden" if str(edge["door"].get("cover", "")) else "door"
            entry = self.catalogue.exits_of(edge["a"]).get(edge["dir_a"], {})
            secret = p.secret_door(entry)
            edge["discovery"] = {"secret": secret, "hidden": "HIDDEN" in entry.get("door_flags", ()), "secret_a": secret and doors.face_secret(edge["a"], edge["dir_a"]),
                                 "secret_b": False}
        edge["class_pair"] = "%s>/%s" % (kinds.group(self.catalogue.field(edge["a"], "terrain", "")), edge["passage"])
        edge["kind"], edge["kind_by"] = kinds.kind_from(vertical=vertical, void=True)

    def decide_closed(self, edge, doors):
        side = SIDES.index(edge["dir_a"])
        edge["closure_a"] = accents.closure(self, edge["a"], side)
        if edge["b"]:
            edge["closure_b"] = accents.closure(self, edge["b"], SIDES.index(edge["dir_b"]))
        far = kinds.group(self.catalogue.field(edge["b"], "terrain", "")) if edge["b"] else ""
        flights = boundary.doored_flight(self, edge["a"], [edge["b"]]) if edge["b"] else {}
        edge["class_pair"] = "%s>%s/none" % (kinds.group(self.catalogue.field(edge["a"], "terrain", "")), far)
        hand = "none" if boundary.hand_none(self, edge["a"], side, self.layout.beside(edge["a"], side)) else ""
        both_open = bool(edge["b"]) and edge["closure_a"]["opening"] and edge["closure_b"]["opening"]
        pierced = boundary.open_flight(self, edge["a"], [edge["b"]]) if both_open else {}
        edge["kind"], edge["kind_by"] = kinds.kind_from(hand=hand, flight=bool(pierced))
        if edge["kind_by"] == kinds.FLIGHT:
            edge["flight_a"], edge["flight_b"] = pierced.get(edge["a"], ""), pierced.get(edge["b"], "")
        if flights and edge["closure_a"]["door"] and edge["closure_b"]["door"]:
            self.decide_flight_door(edge, doors, flights)
        edge["doorway_prop"] = doors.doorway_prop(edge)

    def decide_flight_door(self, edge, doors, flights):
        edge["flight_a"], edge["flight_b"] = flights.get(edge["a"], ""), flights.get(edge["b"], "")
        entries = {f: self.catalogue.exits_of(edge[f]).get(edge["flight_" + f], {}) for f in ("a", "b") if edge["flight_" + f]}
        secret = any(p.secret_door(entry) for entry in entries.values())
        hidden = any("HIDDEN" in entry.get("door_flags", ()) for entry in entries.values())
        edge["discovery"] = dict({"secret": secret, "hidden": hidden},
                                 **{"secret_" + f: f in entries and p.secret_door(entries[f]) for f in ("a", "b")})
        edge["door"] = doors.flight(edge)
        edge["way_kind"] = "hidden" if edge["door"]["cover"] else "door"
        edge["kind"], edge["kind_by"] = kinds.kind_from(flight=True)


def emitted(held, edge):
    with held.emitting(edge):
        held.portals.lay(edge)
        held.doors.lay_looks(edge)
        kept = records.compact(edge)
        covers = held.doors.covers(edge)
        if covers:
            kept["discovery"] = dict(edge["discovery"], **covers)
        if edge["door"] and edge["passage"] != "vertical":
            kept["door"] = held.doors.looked(edge, covers)
            held.portals.course(edge, str(kept["door"].get("leaf", "")))
        kit_face.annotate(held.step, kept)
        held.portals.bare_arch(edge, kept.get("doorway"))
        kept["runs_a"] = runs.segments(held.step, held.doors, edge["a"], edge["dir_a"])
        if edge["b"]:
            kept["runs_b"] = runs.segments(held.step, held.doors, edge["b"], edge["dir_b"])
        return kept


def kit_table():
    out = {}
    whole_at = wall_kits.table()["whole_files"]
    for kit, row in wall_kits.kits().items():
        files = {piece: str(row["files"][piece]) for piece in kit_face.TABLE_PIECES if wall_kits.has_piece(kit, piece)}
        variants = {piece: wall_kits.variants_of(kit, piece) for piece in kit_face.TABLE_PIECES if wall_kits.variants_of(kit, piece)}
        share = kit_face.written(float(row.get("detail_share", wall_kits.table()["varied_share"])) / wall_kits.table()["varied_share"])
        out[kit] = {"base": wall_kits.base(kit), "files": files, "variants": variants, **({"front": row["front"]} if "front" in row else {}),
                    "whole": [piece for piece, file in files.items() if file.startswith(whole_at)], "share": share,
                    "own": kit_face.rgb(wall_kits.tint_of(kit)) if wall_kits.own_colour(kit) else None}
    return out


def counts(edges):
    out = {}
    for edge in edges:
        out[edge["kind"]] = out.get(edge["kind"], 0) + 1
    return out


def row_of(held, made):
    return reads.memo(held._rows, made["n"], lambda: held.alone(made["key"], lambda: way_sides.row(held.step, held.emitted(made))))


def land_of(held, made):
    def remake(_key):
        again = held.remake(made)
        if again is None:
            return None
        record = emitted(held, again)
        return record, way_sides.row(held.step, record)

    def asked():
        record, row = held.emitted(made), row_of(held, made)
        questions = held.questions.get(made["key"])
        if not questions:
            return None
        return land_if.entry(held.step, made["key"], questions, record, row or {}, remake)

    return reads.memo(held._land, made["n"], asked)


def side_rows(held, edges=None):
    rows = {}
    for made in held.paired():
        row = row_of(held, made)
        if row:
            rows[str(made["key"])] = row
    return {"schema": way_sides.SCHEMA, "rows": rows}


def asked_land(held, made=None, edges=None, rows=None):
    out = {}
    for listed in held.paired():
        found = land_of(held, listed)
        if found is not None:
            out[listed["key"]] = found
    return out


def decided(step):
    held = records.Records(step)
    made = held.sides()
    edges = [held.emitted(listed) for listed in held.paired()]
    return held, made, edges, side_rows(held)


def run(map_folder, layout, people, props=None):
    return of_step(Step.of_seed(map_folder, layout, people, props))


def of_step(step):
    from bake.edges import per_room
    made = per_room.run(step)
    return per_room.table_of(step, made.pieces), per_room.report(step, made.pieces)


def table(map_folder, layout, people, props=None):
    return run(map_folder, layout, people, props)[0]
