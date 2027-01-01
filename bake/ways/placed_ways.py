"""Where a room's ways up and down stand in it (WayRules.placed_ways, placed_own, one_drawer, drawer_rank) and the way records of
every room (bake_ways.gd records): over the rooms rules' World (the words, kinds, boundaries), the land's answers to the boundaries'
questions, the land stage's layout (LandLayout), the cave shell's rooms and the front stairs' records of the layout step.

A room's ways as the layout asks them (RoomLayout.placed_ways, room_ways): the rules' with the step's front stairs (`front`) laid over
them, or the way records alone (`ends`) where they are this map's (WayRecords.ours, records_apply).

The ground ways (a way laid over the land between its two rooms) come from `ground`: ground.planned() plans one before any way is placed,
kept once a run (ground_plan()), and ground.placed(ways, rid, direction, far, way, deck, plan, doorways) answers the room's end of a ground
way, a side passage or a climb at the side, or {} for none.

in_passage() is the one rule of which spots a side passage leaves free: the corner (shell_ways.py), the well (well_ways.py) and the lean
(way_lean.py) take no spot it names. A way that still stands in one when all are done has no free corner: its record says `in_passage`, the
room whose passage it is, and the bake refuses it (way_refusals.py)."""
from __future__ import annotations

import math
import re
from types import SimpleNamespace

from bake.room_rules.room_facts import presentation, reads
from bake.room_rules.room_facts.world import kind_of
from bake.shared import exit_rule, grid, ground_reach, way_shape as ws
from bake.shared.way_shape import F, fposmod, snapped
from bake.ways import (deck_ends, ground_passage, inside_stand as stand, kinds, plate_fit, room_clear, room_finish, room_slots as rs, shell_ways,
                       spiral_ways, wall_depths, way_columns as columns, way_encode, way_lean, way_records, well_ways)

SIDES = presentation.SIDES
OFFSETS = columns.OFFSETS
CLIMBS = way_lean.CLIMBS
ALOFT = "%s; climbed, the room up a tree (WayRules.aloft_climb(), ADR 0228)"
KEEP = grid.CELL_UNITS * 0.5 - stand.STAND_EDGE
SHELL = "shell_room:"
FRONT = "front_stair"


def _open_way(catalogue, rid, direction, other):
    entry = catalogue.exits_of(rid).get(direction, {})
    public = not entry.get("door_flags") and set(entry.get("flags", ())) == {"EXIT"}
    return public and catalogue.targets(rid, direction) == [other]


def _named_ladder(description, place, item):
    from bake.room_rules.room_facts import words
    said = words.normalize(description)
    mentions = [(line, match) for line in words.way_sentences(said)
                for match in re.finditer(r"\bladders?\b", line)]
    if len(mentions) != 1:
        return False
    sentence, match = mentions[0]
    quote = words.normalize(item.get("evidence", "")).split('"')
    if match[0] != "ladder" or len(quote) != 3:
        return False
    start = sentence.find(quote[1])
    if start < 0 or not (start <= match.start() and match.end() <= start + len(quote[1])):
        return False
    if sentence not in words.normalize(place.get("way_evidence", "")):
        return False
    if re.search(r"\b(?:spare|another|second|extra|loose|stored|unused|portable|broken|rope|two|several)\b",
                 sentence + " " + item["evidence"], re.I):
        return False
    corner = kinds.corner_near(sentence, match)
    if not corner:
        return False
    east, north = place["at"][:2]
    ns = "north" if north > 0 else "south"
    ew = "east" if east > 0 else "west"
    return bool(north and east) and corner == ns[0] + ew[0] and item["prop"] == "ladder@" + ns + ew


def opposite(direction):
    return "down" if direction == "up" else "up"


def bare_point(hand, direction):
    place = hand.get("exit:" + direction)
    if not isinstance(place, dict) or any(str(key) not in ("at", "by_hand") for key in place):
        return None
    at = place.get("at") or ()
    return (float(F(at[0])), float(F(at[1]))) if len(at) >= 2 else None


def by_hand(key, anchor, hand):
    result = dict(anchor)
    result.update(hand)
    if anchor.get("way") in ("stairs", "winding") and float(hand.get("scale", 1.0)) > 1.0:
        result["size"] = [float(side) * float(hand["scale"]) for side in ws.size(anchor["way"])]
    result["by_hand"] = True
    if key == "exit:down":
        result["facing"] = fposmod(snapped(float(result.get("facing", 180.0)), 90.0), 360.0)
    return result


def run_toward(anchor, direction, laid, rid, far):
    size = ws.size_of(anchor)
    foot = ws.in_room(direction, anchor, ws.mouth(anchor))
    head = ws.in_room(direction, anchor, (0.0, 0.0, float(size[1]) * 0.5))
    a, b = laid.rect_of(rid), laid.rect_of(far)
    toward = (F(b[0] + b[2] * 0.5) - F(a[0] + a[2] * 0.5), F(b[1] + b[3] * 0.5) - F(a[1] + a[3] * 0.5))
    return float((head[0] - foot[0]) * toward[0] + (-(head[2] - foot[2])) * toward[1])


def rising(laid, rid, fars):
    def rise(direction, placed):
        far = fars.get(direction, "")
        if not far or far not in laid.rooms or laid.frame_of(far) != laid.frame_of(rid):
            return 0.0
        return run_toward(placed, direction, laid, rid, far)
    return rise


def check_records(records, catalogue, label, allow_empty=False):
    if not isinstance(records, dict) or (not allow_empty and not records):
        raise WrongRecords("%s do not fit this map" % label)
    for rid, own in records.items():
        if rid not in catalogue.rooms or not isinstance(own, dict) or not own:
            raise WrongRecords("%s do not fit this map: room %s" % (label, rid))
        name = catalogue.name(rid)
        for direction, record in own.items():
            if direction not in ("up", "down") or not isinstance(record, dict) or "room_name" not in record or str(record["room_name"]) != name:
                raise WrongRecords("%s do not fit this map: room %s %s" % (label, rid, direction))


def ours(ends, catalogue):
    try:
        check_records(ends, catalogue, "way records", allow_empty=False)
    except WrongRecords:
        return False
    return True


WrongRecords = way_records.WrongRecords


class Ways:
    def __init__(self, w, land, laid, shell, ground, front=None, ends=None):
        self.w, self.land, self.laid, self.ground = w, land, laid, ground
        self.shell = reads.Keyed(SHELL, shell)
        if front is not None:
            check_records(front, w.catalogue, "front stair records", allow_empty=True)
        self.front = front or {}
        if ends is not None:
            check_records(ends, w.catalogue, "way records", allow_empty=False)
        self.ends = ends
        self._own, self._pairs, self._depths, self._plans = {}, {}, {}, {}

    def rooms(self):
        return self.w.catalogue.rooms

    def exits_of(self, rid):
        return self.w.catalogue.exits_of(rid)

    def far(self, rid, direction):
        return kinds.far_end(self.w, rid, direction)

    def way_of(self, rid, direction):
        return kinds.way_of(self.w, rid, direction)

    def way_models(self, rid):
        return self.w.resolve(rid).get("way_models") or {}

    def modelled(self, rid, direction):
        return rid in self.rooms() and bool(str(self.way_models(rid).get(direction, "")))

    def hand_stairwell(self, rid, direction):
        return stand.hand_stairwell(self.w, self.laid, rid, direction)

    def frame(self, rid):
        return way_records.RoomFrame.of(self.laid, rid)

    def depths(self, rid):
        return list(reads.memo(self._depths, rid, lambda: wall_depths.wall_depths(self, rid)))

    def plate_fitted(self, rid, placed):
        finish = room_finish.finish_of_room(self.w, rid) if rid in self.rooms() else ws.FINISHED
        walls = None if self.laid.land_holds(rid) else self.depths(rid)
        fitted = plate_fit.fit_on_plate(self.laid, rid, placed, finish, walls)
        if fitted.get("plate_fit") != "moved" or not self.on_doorway(rid, "down", fitted):
            return fitted
        free = plate_fit.fit_on_plate(self.laid, rid, placed, finish, walls, lambda at: not self.on_doorway(rid, "down", at))
        return free if (free.get("way"), free.get("plate_fit")) == (fitted.get("way"), "moved") else fitted

    def leads_back(self, far, direction, rid):
        return rid in self.w.catalogue.targets(far, direction)

    def way_up_of(self, rid, far):
        if far not in self.rooms() or not presentation.visible_exit(self.w.catalogue.exits_of(far).get("up", {})) \
                or not self.leads_back(far, "up", rid):
            return {}
        return self.placed_own(far).get("up", {})

    def laid_model(self, rid, far, direction):
        if not far or rid not in self.rooms():
            return ""
        piece = str(self.way_models(rid).get(direction, ""))
        if not piece and far in self.rooms():
            piece = str(self.way_models(far).get(opposite(direction), ""))
        return piece if "stair" in piece or "steps" in piece else ""

    def aloft_climb(self, rid, direction, far, way):
        if str(way.get("origin", "")) == "hand" or str(way["kind"]) in CLIMBS or str(way["kind"]) in ("water", "winding"):
            return way
        aloft = rid if direction == "down" else far
        if not aloft or aloft not in self.rooms() or not presentation.stands_aloft(self.w, aloft):
            return way
        climbed = dict(way)
        climbed["kind"] = "ladder"
        climbed["material"] = kinds.material_for("ladder", "", kinds.terrains_of(self.w, rid, direction))
        climbed["evidence"] = ALOFT % str(way.get("evidence", ""))
        return climbed

    def hand_toward(self, hand, direction, rid, far):
        place = hand.get("exit:" + direction)
        if not isinstance(place, dict) or not far or far not in self.laid.rooms:
            return False
        if any(str(key) not in ("at", "by_hand") for key in place):
            return False
        at = place.get("at") or ()
        if len(at) < 2:
            return False
        offset = OFFSETS[ground_reach.side_toward(self.laid, rid, far)]
        return float(at[0]) * offset[0] + float(at[1]) * offset[1] > 0.0

    def placed_own(self, rid, asked=()):
        laid, w = self.laid, self.w
        result = {}
        exits = w.catalogue.exits_of(rid) if rid in self.rooms() else {}
        directions = [d for d in ("down", "up") if presentation.visible_exit(exits.get(d, {})) or d in asked]
        if not directions:
            return result
        return reads.memo(self._own, (rid, tuple(directions)), lambda: self._placed_own(rid, directions, exits))

    def open_deathtrap(self, rid, far):
        return bool(far) and far in self.rooms() and self.w.catalogue.undrawn(far) and not presentation.is_indoor(self.w, rid)

    def told(self, rid, direction):
        w, laid = self.w, self.laid
        far = self.far(rid, direction)
        hand = (w.resolve(rid).get("place") or {}) if rid in self.rooms() else {}
        handed, modelled = "exit:" + direction in hand, self.modelled(rid, direction)
        deck = deck_ends.deck_of(w, laid, rid, far, direction)
        way = self.aloft_climb(rid, direction, far, self.way_of(rid, direction))
        return SimpleNamespace(far=far, hand=hand, handed=handed, modelled=modelled, deck=deck,
                               way=way,
                               over=not deck and columns.stacked(laid, rid, far, direction, way["kind"]),
                               death_open=self.open_deathtrap(rid, far) and not handed and not modelled)

    def ground_plan(self, rid, direction):
        return reads.memo(self._plans, (rid, direction), lambda: self._ground_plan(rid, direction))

    def _ground_plan(self, rid, direction):
        told = self.told(rid, direction)
        laid_model = self.laid_model(rid, told.far, direction)
        point = bare_point(told.hand, direction)
        handed_away = told.handed and not self.hand_toward(told.hand, direction, rid, told.far) and not (told.deck and point is not None)
        if told.death_open or handed_away or (told.modelled and not laid_model) or told.over \
                or not ground_reach.applies(self.laid, rid, told.far, bool(laid_model), told.deck):
            return ()
        return self.ground.planned(self, rid, direction, told.far, told.way, laid_model, told.deck, point)

    def passage(self, rid, direction):
        if rid not in self.rooms() or not shell_ways.shell_owns(self, rid) or not presentation.visible_exit(self.exits_of(rid).get(direction, {})):
            return {}
        plan = self.ground_plan(rid, direction)
        return plan[0] if plan and not math.isnan(plan[3]) else {}

    def in_passage(self, rid, direction, anchor):
        far, crossing = self.far(rid, direction), [(rid, opposite(direction))]
        if direction == "up" and (columns.stacked(self.laid, rid, far, direction, anchor.get("way")) or shell_ways.shell_stacked(self.laid, rid, far, direction)):
            crossing.append((far, direction))
        for room, onward in crossing:
            way = self.passage(room, onward)
            if way:
                box = tuple(F(part * grid.CELL_UNITS) for part in room_clear.piece_rect(self.laid, rid, direction, anchor))
                if ground_passage.climbs_through(way, box, self.laid.stand_height(room), self.shell[room]):
                    return room
        return ""

    def on_doorway(self, rid, direction, anchor):
        far, stands = self.far(rid, direction), [(rid, anchor)]
        if far in self.laid.rooms and (columns.stacked(self.laid, rid, far, direction, anchor.get("way")) or shell_ways.shell_stacked(self.laid, rid, far, direction)):
            stands.append((far, columns.column_under(self.laid, far, rid, dict(anchor))))
        for room, stood in stands:
            doorways, frame = shell_ways.doorways_of(self.w, room), self.frame(room)
            depths = shell_ways.shell_depths(doorways) if shell_ways.shell_owns(self, room) else self.depths(room)
            rect = ws.stairwell_rect(direction, stood, frame=frame)
            if any(ws.rect_intersects(rect, lane) for lane in well_ways.lanes(depths, doorways, frame, F(rs.PERSON))):
                return room
        return ""

    def described_corner(self, rid, direction, kind, slot, depths, doorways):
        frame = self.frame(rid)
        faces = way_lean.face_sides(self, rid, doorways)
        first, second = rs.SLOTS[slot]
        for back, beside in ((first, second), (second, first)):
            if not faces[back]:
                continue
            placed = rs.place_in_corner(kind, direction, back, beside, depths, frame)
            stood = dict(placed, way=kind)
            if rs.fits(ws.stairwell_rect(direction, stood, frame=frame), depths, frame) and not self.on_doorway(rid, direction, stood) \
                    and not self.in_passage(rid, direction, stood):
                return placed
        return {}

    def _placed_own(self, rid, directions, exits):
        laid, w = self.laid, self.w
        result = {}
        depths = self.depths(rid)
        doorways = [presentation.visible_exit(exits.get(side, {})) for side in SIDES]
        depths_of, fars = {}, {}
        for direction in directions:
            told = self.told(rid, direction)
            far, way, hand, handed, modelled = told.far, told.way, told.hand, told.handed, told.modelled
            over, death_open = told.over, told.death_open
            fars[direction] = far
            kind = str(way["kind"])
            anchor = dict(ws.exit_place(direction))
            plan = self.ground_plan(rid, direction)
            if plan:
                placed = self.ground.placed(self, rid, direction, far, way, told.deck, plan, doorways)
                if placed:
                    result[direction] = placed
                    depths_of[direction] = depths
                    continue
            room_depths = depths
            if direction == "up" and over:
                above = columns.under(laid, rid, far, self.depths(far))
                room_depths = [max(depths[side], above[side]) for side in range(4)]
            depths_of[direction] = room_depths
            placed, by, fit_pending = {}, "", False
            if not death_open and not handed and not modelled:
                placed = shell_ways.shell_placed(self, rid, direction, far, kind, over, doorways)
                if placed:
                    by = "shell"
            if not death_open and not placed and direction == "down" and over:
                partner = self.way_up_of(rid, far)
                if partner and "ground_way" not in partner:
                    placed = columns.column_under(laid, rid, far, rs.linked(partner, kind))
                    by = "linked"
            said_side = SIDES.index(str(way.get("side", ""))) if str(way.get("side", "")) in SIDES else -1
            local = way.get("side_room") == rid or over
            if not placed and local and way.get("corner") and not (handed or modelled or death_open):
                placed = self.described_corner(rid, direction, kind, way["corner"], room_depths, doorways)
                if placed:
                    by = "described"
                    said_side = -1
            if not placed:
                side = said_side
                if side >= 0 and local:
                    by = "described"
                else:
                    side = columns.toward_side(laid, rid, far)
                    by = "toward" if side >= 0 else "default"
                if side >= 0:
                    placed = rs.place_against(kind, direction, side, rs.corner_of(direction, side), doorways[side], room_depths, self.frame(rid))
                else:
                    placed = rs.place_in_slot(kind, direction, "nw" if direction == "down" else "ne", room_depths, doorways,
                                            self.frame(rid))
                placed = shell_ways.off_doorway(self, rid, direction, kind, side, room_depths, doorways, placed, by == "described")
            held = laid.land_holds(rid) or (direction == "up" and over and laid.land_holds(far))
            if by in ("described", "toward", "default") and held and not (modelled or self.hand_stairwell(rid, direction)):
                who = rid if laid.land_holds(rid) else far
                lean_side = said_side if by == "described" else columns.toward_side(laid, rid, far) if by == "toward" else -1
                spot = stand.inside_stand(self, who, direction, placed, lean_side)
                if stand.feature_way(w, who):
                    placed = spot
                else:
                    choices = shell_ways.clear_of_doorways(self, rid, direction, kind, [spot, placed])
                    placed = stand.shorter_walk(choices, stand.walk_ends(doorways, result))
                fit_pending = direction == "down" and not handed and not death_open
            if direction == "down" and not (handed or modelled or death_open) and by in ("described", "toward", "default"):
                fit_pending = fit_pending or bool(plate_fit.channel_of(laid, rid))
            anchor.update(placed)
            if not death_open and by != "shell" and not over and not modelled and ground_reach.applies(laid, rid, far) and not handed:
                anchor["way"] = kind
                if run_toward(anchor, direction, laid, rid, far) < 0.0:
                    anchor["facing"] = fposmod(float(anchor.get("facing", ws.exit_place(direction)["facing"])) + 180.0, 360.0)
            if fit_pending:
                anchor["way"] = kind
                anchor["way_door"] = way["door"]
                anchor = self.plate_fitted(rid, anchor)
                kind = str(anchor["way"])
                if far and far in self.rooms() and self.w.catalogue.undrawn(far) and str(anchor.get("plate_fit", "")) == plate_fit.NOWHERE:
                    anchor.pop("fit_plate", None)
                    anchor.pop("plate_fit", None)
                    anchor["facing_way"] = "arrow"
                    anchor["drawn_here"] = False
                    anchor["no_opening"] = True
            if death_open:
                anchor["facing_way"] = "arrow"
                anchor["drawn_here"] = False
                anchor["no_opening"] = True
            anchor["way"] = kind
            for field in ("origin", "evidence", "material", "door", "said"):
                anchor["way_" + field] = way[field]
            anchor["placed_by"] = by
            if handed:
                anchor = by_hand("exit:" + direction, anchor, hand["exit:" + direction])
                anchor["placed_by"] = "hand"
            result[direction] = anchor
        if "up" in result and "down" in result:
            shell_pair = shell_ways.shelled(result["up"]) or shell_ways.shelled(result["down"])
            frame = self.frame(rid)
            if not shell_pair or ws.rect_intersects(ws.rect_grow(ws.stairwell_rect("up", result["up"], frame=frame), rs.WAY_CLEARANCE),
                                                    ws.stairwell_rect("down", result["down"], frame=frame)):
                well_ways.arrange(result, depths_of, doorways, lambda direction, placed: not (self.in_passage(rid, direction, placed)
                                                                                           or self.on_doorway(rid, direction, placed)),
                                  (KEEP, KEEP) if laid.land_holds(rid) else None, frame,
                                  rising(laid, rid, fars))
        room_clear.clear_of_rooms(laid, rid, result, depths_of, doorways, fars)
        way_lean.lean(self, rid, result, depths_of, doorways)
        down = result.get("down")
        if down and not ws.arrow_only(down) and plate_fit.over_channel(laid, rid, down):
            down.update(fit_plate=True, plate_fit=plate_fit.NOWHERE)
        for direction, anchor in result.items():
            room = "" if "ground_way" in anchor or ws.arrow_only(anchor) else self.in_passage(rid, direction, anchor)
            if room:
                anchor["in_passage"] = room
        return result

    def drawer_rank(self, rid, direction, anchor):
        handed = str(anchor.get("placed_by", "")) == "hand" or bool(str(self.way_models(rid).get(direction, "")))
        return [0 if handed else 1, self.laid.storey_of(rid), snapped(self.laid.stand_height(rid), 0.01), rid]

    def one_drawer(self, rid, direction, anchor):
        laid = self.laid
        if "ground_way" in anchor or ws.arrow_only(anchor):
            return "own"
        if laid.paths_drawn:
            record = laid.path_of(rid, direction)
            if record and record.get("steep") and record.get("dir") in ("up", "down") and record.get("climb"):
                return "arrow"
        far = self.far(rid, direction)
        back = opposite(direction)
        if not far or far not in self.rooms() or not self.leads_back(far, back, rid) or far not in laid.rooms \
                or rid not in laid.rooms or laid.frame_of(far) != laid.frame_of(rid) or laid.storey_of(far) != laid.storey_of(rid):
            return "own"
        theirs = self.placed_own(far, (back,)).get(back, {})
        if not theirs or "ground_way" in theirs or ws.arrow_only(theirs):
            return "own"
        mine, other = self.drawer_rank(rid, direction, anchor), self.drawer_rank(far, back, theirs)
        for a, b in zip(mine, other):
            if a != b:
                return "draws" if a < b else "arrow"
        return "draws"

    def placed_ways(self, rid, asked=()):
        own = self.placed_own(rid, asked)
        if not own:
            return own
        return reads.memo(self._pairs, (rid, tuple(own)), lambda: self._paired(rid, own))

    def _paired(self, rid, own):
        result = dict(own)
        for direction in own:
            if self.one_drawer(rid, direction, own[direction]) == "arrow":
                arrow = dict(own[direction])
                arrow["facing_way"] = "arrow"
                arrow["drawn_here"] = False
                result[direction] = arrow
        spiral_ways.lay_ways(self.w, self.laid, rid, result)
        return result

    def recorded(self, own, rid, asked):
        exits = self.w.catalogue.exits_of(rid)
        return {direction: way_encode.decode(own[direction], direction) for direction in ("down", "up")
                if direction in own and ((direction in exits and exit_rule.exit_of(exits[direction])) or direction in asked)}

    def room_ways(self, rid, asked=()):
        if self.ends is not None:
            own = self.ends.get(rid)
            return self.recorded(own, rid, asked) if own else {}
        result = dict(self.placed_ways(rid, asked))
        result.update(self.recorded(self.front_of(rid), rid, asked))
        return result

    def front_of(self, rid):
        reads.touch(reads.Checked.token(FRONT, rid))
        return reads.unread(lambda: self.front[rid] if rid in self.front else {})

    def owned_ladder(self, rid, up, anchor):
        if up.get("hand") or up.get("arrow") or anchor.get("way_origin") != "words" or anchor.get("way_door") or anchor.get("ground_way"):
            return ""
        far = up["far"]
        if not _open_way(self.w.catalogue, rid, "up", far) or not _open_way(self.w.catalogue, far, "down", rid):
            return ""
        patch = self.w.resolve(rid)
        if "props" in patch or patch.get("place") or patch.get("hand") or patch.get("add"):
            return ""
        items = [item for item in patch.get("baked_props", ()) if kind_of(item["prop"]) == "ladder"]
        if len(items) != 1:
            return ""
        item = items[0]
        if item.get("origin") != "reading" or item.get("source") != "prop" or item.get("n") != 1 or "at" in item:
            return ""
        if not _named_ladder(self.w.catalogue.field(rid, "description"), anchor, item):
            return ""
        if "down" in self.front_of(far) or self.far(far, "down") != rid:
            return ""
        down = self.placed_ways(far).get("down", {})
        if down.get("column") != rid or down.get("way") != "ladder" or down.get("placed_by") != "linked":
            return ""
        if down.get("by_hand") or not ws.arrow_only(down) or not ws.has_down_opening(down):
            return ""
        return item["prop"]

    def records(self, rid):
        laid = self.laid
        front = self.front_of(rid)
        exits = self.exits_of(rid)
        own = {direction: dict(record) for direction, record in front.items() if exit_rule.exit_of(exits.get(direction))}
        shown = self.placed_ways(rid)
        anchors = {}
        for direction in ("up", "down"):
            if not exit_rule.exit_of(exits.get(direction)):
                continue
            anchor = way_encode.decode(front[direction], direction) if direction in front else shown.get(direction, {})
            if not anchor:
                anchor = self.placed_ways(rid, (direction,)).get(direction, {})
            if anchor:
                anchors[direction] = anchor
        kept = way_encode.kept_of(anchors)
        for direction, anchor in anchors.items():
            if direction in front:
                continue
            row = way_encode.encode(direction, anchor, kept)
            row["room_name"] = self.w.catalogue.name(rid)
            far = self.far(rid, direction)
            row["far"] = far
            if shell_ways.into_hand_space(laid, rid, far):
                row["keep_spot"] = True
            if direction == "up" and len(anchors) == 1 and row.get("way") == "ladder" and row.get("branch") == "described":
                owned = self.owned_ladder(rid, row, anchor)
                if owned:
                    row["owns_prop"] = owned
            own[direction] = row
        return own


def ordered(ids):
    return sorted(ids, key=lambda rid: int(rid) if rid.lstrip("-").isdigit() else math.inf)
