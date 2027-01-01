"""A room's end of a way laid over the ground (WayRules.placed_own's ground branch with pair_words, pair_text, fall_aside,
climb_at_side): a deck's flight or ladder, a ground way between the two rooms, a side passage through the cave shell (with its
landing where the rooms stand on two storeys), or a climb at the shell's side where no passage stays clear; {} where no ground way is planned."""
from __future__ import annotations

import math

from bake.shared import way_shape as ws
from bake.shared.way_shape import snapped
from bake.ways import deck_ends, ground_anchor, ground_ends, ground_passage, ground_plan, kinds, shell_ways
from bake.shared.ground_reach import side_toward

CLIMBS = ("climb", "ladder", "rope", "rope_ladder")
STAIRS = ("stairs", "winding")
LANDING_LEAST = 1.0
HOLE_ASIDE = 2.4
SIDES = ("west", "north", "east", "south")
WAY_FIELDS = ("origin", "evidence", "material", "door", "said")


def opposite(direction):
    return "down" if direction == "up" else "up"


def pair_words(w, rid, direction, far):
    ends = [(rid, direction), (far, opposite(direction))]
    if far < rid:
        ends.reverse()
    said = []
    for room, way_direction in ends:
        if room not in w.catalogue.rooms:
            continue
        derived = kinds.derive(w, room, way_direction)
        if str(derived.get("origin", "")) == "words":
            said.append(str(derived.get("sentence", "")))
    return " ".join(said)


def pair_text(w, rid, far):
    said = []
    for room in ((rid, far) if rid < far else (far, rid)):
        if room in w.catalogue.rooms:
            said.append(w.catalogue.name(room))
            said.append(w.catalogue.field(room, "description", ""))
    return " ".join(said)


def cut_through(pair):
    kind = str(pair["kind"])
    return kind == "slope" or (kind in STAIRS and str(pair.get("origin", "")) == "words")


def fall_aside(w, laid, rid, far):
    if w.overlay is None or laid is None or far not in laid.rooms:
        return 0.0
    rooms = w.overlay.rooms()
    for here, there in ((rid, far), (far, rid)):
        entry = rooms.get(here)
        fall = entry.get("waterfall") if isinstance(entry, dict) else None
        if not isinstance(fall, dict) or str(fall.get("side", "")) != SIDES[side_toward(laid, here, there)]:
            continue
        share = HOLE_ASIDE / ground_ends.FALL_ASIDE if "hole" in fall else 1.0
        return -share if float(fall.get("along", 0.0)) > 0.0 else share
    return 0.0


def _signed(anchor, way):
    for field in WAY_FIELDS:
        anchor["way_" + field] = way[field]


def climb_at_side(ways, rid, direction, far, way, doorways):
    laid = ways.laid
    kind = str(way["kind"])
    if kind not in CLIMBS:
        kind = "climb" if ground_plan.mapped_climb(ways.w, rid, far) else "ladder"
    lower = laid.stand_height(rid) <= laid.stand_height(far) or rid not in ways.w.catalogue.targets(far, opposite(direction))
    placed = shell_ways.shell_placed(ways, rid, direction, far, kind, False, doorways)
    if not placed:
        return {}
    anchor = dict(ws.exit_place(direction))
    anchor.update(placed)
    anchor["way"] = kind
    _signed(anchor, way)
    anchor["placed_by"] = "shell"
    anchor["branch"] = "climb at side"
    if not lower:
        anchor["facing_way"] = "arrow"
        anchor["drawn_here"] = False
    return anchor


class Ground:
    def planned(self, ways, rid, direction, far, way, laid_model, deck, point):
        w, laid = ways.w, ways.laid
        kind = str(way["kind"])
        bank, how, aside = -1, "", 0.0
        if deck:
            river = far if deck == rid else rid
            how = deck_ends.deck_mode(w, river, deck)
            if how != "through" and not deck_ends.spans(laid, deck, river):
                bank = deck_ends.run_out(w, deck, point)
            elif how != "through":
                bank = deck_ends.bank_side(w, laid, river)
                if point is not None:
                    bank, chosen = deck_ends.deck_choice(bank, point)
                    aside = float(chosen)
        text = pair_text(w, rid, far)
        planned = ground_plan.plan(ways, rid, far, kinds.hand_kind(w, rid, direction), laid_model, bank,
                                   pair_words(w, rid, direction, far), text, fall_aside(w, laid, rid, far), how, aside, deck)
        wanted = bool(planned) and shell_ways.side_passage(ways, planned)
        handed_plain = str(way.get("origin", "")) == "hand" and kind not in CLIMBS
        behind_door = bool(planned) and not wanted and not handed_plain and shell_ways.closed_step(ways, planned)
        if wanted or behind_door:
            back = opposite(direction)
            pair = way
            if rid != str(planned["lo"]) and ways.far(far, back) == rid:
                pair = ways.aloft_climb(far, back, rid, ways.way_of(far, back))
            if wanted or (cut_through(pair) and ground_plan.mapped_door(w, rid, far)):
                through = ground_passage.passage(ways, planned, str(pair["kind"]), text)
                if through and ground_plan.mapped_door(w, rid, far):
                    ground_plan.behind_side(ways, through, text)
                landing = ground_passage.passage_landing(laid, through)
                if not math.isnan(landing):
                    return through, bank, True, landing
        if planned and not deck:
            ground_plan.behind_side(ways, planned, text)
        return planned, bank, wanted, math.nan

    def placed(self, ways, rid, direction, far, way, deck, plan, doorways):
        laid = ways.laid
        kind = str(way["kind"])
        planned, bank, wanted, landing = plan
        passing = not math.isnan(landing)
        one_storey = laid.storey_of(rid) == laid.storey_of(far)
        handed_plain = str(way.get("origin", "")) == "hand" and kind not in CLIMBS
        if (wanted and not passing and not one_storey) or (planned and not passing and not handed_plain and shell_ways.closed_step(ways, planned)):
            climbing = climb_at_side(ways, rid, direction, far, way, doorways)
            if climbing:
                return climbing
        if not planned:
            return {}
        anchor = ground_anchor.anchor_for(laid, rid, planned)
        if passing:
            self._passage(laid, rid, far, planned, landing, anchor, one_storey)
        if deck:
            anchor["beside_deck"] = bank >= 0
            anchor["beneath"] = bank < 0
            if bank >= 0:
                anchor["border"] = bank
                if "deck_flight" in planned and kind == "stairs":
                    anchor["way"] = "stairs"
            if "deck_ladder" in planned:
                anchor["branch"] = "deck ladder"
        if "support" not in anchor:
            anchor["support"] = ground_anchor.ground_support(laid, rid, planned)
        _signed(anchor, way)
        anchor["placed_by"] = "ground"
        anchor["way_kind"] = kind
        return anchor

    @staticmethod
    def _passage(laid, rid, far, planned, landing, anchor, one_storey):
        anchor["branch"] = "side passage"
        if planned["chosen_by"] == "water":
            anchor["way"] = "water"
        if one_storey:
            if planned["builder"] == rid:
                anchor["passage"] = ground_passage.passage_ends(laid, rid, planned)
            return
        upper = laid.stand_height(rid) > laid.stand_height(far)
        anchor["passage"] = ground_passage.passage_ends(laid, rid, planned, landing if upper else 0.0)
        if not upper or planned["piece"] == "arrow":
            return
        if (1.0 - landing) * float(planned["run"]) >= LANDING_LEAST:
            anchor["landing"] = not bool(anchor.get("drawn_here", False))
            anchor["drawn_here"] = True
            anchor["landing_from"] = snapped(landing, 0.001)
            anchor["facing_way"] = "ground"
        else:
            anchor["drawn_here"] = False
            anchor["facing_way"] = "arrow"
            anchor.pop("passage", None)
