"""settle_surface() (height-field SPEC section 2, step 2a): Settling, the bridges' decks and banks, and the check that the rects the land
reads (found.json's bake section) are the layout's (rect_agreement()). The client's own settle_surface(), held_bank() and settle_bridges() are gone; these are the only ones.

Moved verbatim from tools/world_bake.py (docs/tasks/optimize/PLAN.md B4), which re-exports every name."""
from __future__ import annotations

import collections
import json
import math
import os

import numpy as np

from bake.inputs.rect_points import rect_of
from bake.land.fine import stamped_rooms
from bake.shared import exit_rule, vocab
from bake.shared.common import WATER_TERRAINS
from bake.shared.grid import STEP_MAX


# --- settle_surface() (height-field SPEC section 2, step 2a) --------------------------------------------
#
# The client stood every room of the world's land on the land under its cell, then settled it (src/shared/map/map_layout.gd
# arch_of(), tools/found_gd/ground/layout_land.gd deck_bank(); this module's settle_surface(), held_bank(), settle_bridges() are the rule now): what is built or dug stands flat as a group,
# a river under a bridge lies RIVER_DIP under the water either side of it with the water on its course let down
# less and less out to DIP_REACH rooms, the bridge stands over it by BRIDGE_CLEARANCE and the banks it joins rise by
# BANK_SHARE of what the deck rose by, a vessel afloat lies AFLOAT_DECK over its river, a bridge in its river's own cell
# stands over the water at its banks, and every other bridge between its banks. The rules are the same here, rule for
# rule, with the constants of MapLayout. What the layout finds out rather than works out -- the rivers under the bridges
# (place_under_bridges()), the decks (find_decks()), the bridges (bridges_among()), the vessels and the bridges a hand
# stood over dry land, the deathtraps, the water whose words say the sea's, the spaces that hold a bank of a bridge --
# comes from the layout through bake/room_rules/settle_input.py (the layout step's and the room facts' pieces).

class RectsDisagree(RuntimeError):
    """The land's rects (found.json's bake section) are not the layout's (3l's layout_room pieces)."""


def rect_agreement(rooms, in_spaces, realised, layout, restoried=frozenset()):
    """The rects the land stamps against 3l's: every room 3l lays in the world frame on storey 0 against the land's own
    (stamped_rooms(), else rect_of()). `layout`: settle_input.layout_rects(). `restoried`: the rooms the story moved between
    storeys, which 3l has on their map storey: left out of both sides. Raises RectsDisagree where a rect differs or the land
    stamps a room 3l does not lay there; else {"compared", "layout_only"}."""
    compared, different, seen = 0, [], set()
    stamped = set(stamped_rooms(rooms, in_spaces, realised)) - set(restoried)
    for key, entry in layout.items():
        if entry["frame"] != "" or entry["cell"][2] != 0 or key in restoried:
            continue
        seen.add(key)
        if key not in rooms:
            continue
        compared += 1
        ours = stamped_rooms({key: rooms[key]}, in_spaces, realised).get(key, rect_of(rooms[key]))
        if any(abs(a - b) > 0.001 for a, b in zip(ours, entry["rect"])):
            different.append({"room": key, "land": [round(v, 4) for v in ours], "layout": entry["rect"]})
    land_only = sorted(stamped - seen)
    if different or land_only:
        raise RectsDisagree("the land's rects are not the layout's: %d of %d differ (e.g. %s), %d rooms stamped that 3l does not lay "
                            "in the world on storey 0 (e.g. %s); found.json's bake section is stale against step 3l: run tools/found_refresh.sh"
                            % (len(different), compared, different[:3], len(land_only), land_only[:3]))
    return {"compared": compared, "layout_only": len(seen - stamped)}


BRIDGE_CLEARANCE = 5.0
BRIDGE_CLEARANCE_MIN = 1.5            # a deck stands at its banks' level; over the water it clears this much at least (round 3)
RIVER_DIP = 1.5
DIP_REACH = 3
BANK_SHARE = 0.5
AFLOAT_DECK = 0.6
ARCH_LEAST = 0.25
# The arch's shape (FEAT.164, the user at 110559 Narrow Stone Bridge, 2026-11-12: "Bridge arch is like twice higher than it should be"; its
# words: "describes a low arc"). BridgeArch's hump runs the deck's whole length, DECK_SPAN (ObjectBridges.DECK_LENGTH of a room's cell,
# Grid.SIZE); a low stone arch rises an eighth of its span at most (ARCH_SPAN_SHARE). It gives way only to the passage under it: the
# crown's underside (DECK_UNDERSIDE under the deck's top: a plank deck's beams, deeper than a stone slab) clears the water's surface by
# BRIDGE_CLEARANCE_MIN at least, so that a swimmer or a boat passes under it.
DECK_SPAN = 16.0
ARCH_SPAN_SHARE = 0.125
DECK_UNDERSIDE = 0.7
BUILT_OR_DUG = vocab.terrain("built_or_dug")
HORIZONTAL = ("west", "north", "east", "south")
VERTICAL = ("up", "down")
OFFSETS = {"west": (-1, 0), "north": (0, 1), "east": (1, 0), "south": (0, -1)}


class Settling:
    """The facts settle_surface() reads, over the map's rooms: terrain and exits from the map (`rooms`), where each stands
    (`cell`), and the layout's finds (`facts`, a bake/room_rules/settle_input.py file)."""

    def __init__(self, rooms, cell, facts, land_of_cell):
        self.rooms = rooms
        self.cell = cell
        self.facts = facts
        self.land_of_cell = land_of_cell
        self.ids = [str(i) for i in facts["surface_ids"]]
        self.deathtraps = set(facts.get("deathtraps", []))
        # the falls among them (MapLayout.fall_cell(), SpaceRulesMap.death_kind(): the one rule): a canyon's cut their lips, else the room stepping in drops at its edge (bake/side_plan/side_facts.py death_facts())
        self.fall_cells = set(str(i) for i in facts.get("fall_cells", []))
        self.sea_rooms = set(facts.get("sea_rooms", []))
        # the rooms of open water the game wades, not swims (MapTerrain.waded(): a pool or a creek's run alone among the land)
        self.waded = set(str(i) for i in facts.get("waded", []))
        # FIX.731: how far a way down's plate must reach to hold the small kind's opening (WayRules.small_plate_reach()); 0 in an older file
        self.way_down_reach = float(facts.get("way_down_reach", 0.0))
        self.way_hole_margin = float(facts.get("way_hole_margin", 0.0))
        self.under = {}
        self.under_order = []
        for river, bridge, one, other in facts.get("under", []):
            self.under[river] = [bridge, one, other]
            self.under_order.append(river)
        self.decks = {k: [list(pair) for pair in v] for k, v in (facts.get("decks") or {}).items()}
        self.bridges = list(facts.get("bridges", []))
        self.bridge_set = set(self.bridges)
        self.afloat = set(facts.get("afloat", []))
        self.over_by_hand = set(facts.get("over_by_hand", []))
        self.frames = facts.get("frames", {})
        self.spaces = facts.get("spaces", {})
        self.deck_water = {}
        self._targets = {}
        self.cells_at = collections.defaultdict(list)
        for room_id in self.ids:
            x, y, z = self.cell[room_id]
            self.cells_at[(x, y)].append(room_id)

    def terrain(self, room_id):
        return self.rooms[room_id]["terrain"] or "FIELD"

    def water(self, room_id):
        return self.terrain(room_id) in WATER_TERRAINS

    def built_or_dug(self, room_id):
        return self.terrain(room_id) in BUILT_OR_DUG

    def deathtrap(self, room_id):
        return room_id in self.deathtraps

    def targets(self, room_id, direction):
        """ExitRule.of_room(): the rooms an exit leads to, where it has the EXIT flag."""
        key = (room_id, direction)
        if key not in self._targets:
            # The catalogue gives every exit the EXIT flag but those MMapper marks NO_EXIT (MapCatalogue.finish_exit()), and
            # the last exit of a direction wins.
            found = []
            for name, to, flags in self.rooms[room_id]["exits"]:
                if name == direction:
                    found = [] if not exit_rule.is_exit(flags) else [t for t in to if t in self.rooms]
            self._targets[key] = found
        return self._targets[key]

    def river_under(self, bridge):
        for river in self.under_order:
            if self.under[river][0] == bridge:
                return river
        return ""

    def land(self, cell):
        return self.land_of_cell(cell[0], cell[1])


def held_bank(st, surface, bridge, river="", built=False):
    """The ground the banks of `bridge` that cannot rise to its deck stand at, NaN where every
    bank can."""
    drawn, drawn_n, doors, doors_n = 0.0, 0, 0.0, 0
    for direction in HORIZONTAL:
        for bank in st.targets(bridge, direction):
            if bank == bridge or bank == river or st.deathtrap(bank) or bank in st.bridge_set:
                continue
            if bank in surface:
                if built and st.built_or_dug(bank) and not st.water(bank):
                    drawn += surface[bank]
                    drawn_n += 1
                continue
            space = st.frames.get(bank, "")
            record = st.spaces.get(space, {})
            beyond = (st.cell[bridge][0] + OFFSETS[direction][0], st.cell[bridge][1] + OFFSETS[direction][1])
            ground = st.land(beyond)
            floor = record.get("floor", "")
            if floor == "cells":
                cells = record.get("cells") or []
                ground = sum(st.land((c[0], c[1])) for c in cells) / len(cells) if cells else float(record.get("land", 0.0))
            elif floor == "room":
                if record.get("front_room", "") == bridge:
                    continue
            if record.get("miniature", False):
                drawn += ground
                drawn_n += 1
            else:
                doors += ground
                doors_n += 1
    if drawn_n:
        return drawn / drawn_n
    return doors / doors_n if doors_n else math.nan


def deck_held(st, surface, bridge, river):
    """Whether the bake holds the deck of `bridge` over `river` at a bank that cannot rise to it (BAKE.5, the verdict the client
    reads as heights.json `fixed[bridge].held`, where MapLayout.deck_held() worked it out until 2026-10-29): a bank across a way
    of the deck in a space of its own (a miniature's room, an instance's door), not one anchored on the bridge itself; or, for a
    bridge a hand stood over a dry room, no room it leads to in the cells beside it off the river's course (and one such cell)."""
    if bridge in st.afloat:
        return False
    for direction in HORIZONTAL:
        for bank in st.targets(bridge, direction):
            if bank == bridge or bank == river or st.deathtrap(bank) or bank in st.bridge_set or bank in surface:
                continue
            record = st.spaces.get(st.frames.get(bank, ""), {})
            if record.get("floor", "") == "room" and record.get("front_room", "") == bridge:
                continue
            return True
    if bridge not in st.over_by_hand or river not in st.under:
        return False
    course = [(st.cell[end][0], st.cell[end][1]) for end in st.under[river][1:3] if end and end in st.rooms and end in st.cell]
    beside_any = False
    for direction in HORIZONTAL:
        beside = (st.cell[bridge][0] + OFFSETS[direction][0], st.cell[bridge][1] + OFFSETS[direction][1])
        if beside in course:
            continue
        for bank in st.targets(bridge, direction):
            if bank != bridge and bank != river and not st.deathtrap(bank) and bank not in st.bridge_set \
                    and bank in st.cell and (st.cell[bank][0], st.cell[bank][1]) == beside:
                return False
        beside_any = True
    return beside_any


def arch_rise(clear):
    """The one arch rule (arch_verdicts(), settle_surface()'s count): how far the middle of a held deck that stands `clear` over its
    river's surface rises. Short of BRIDGE_CLEARANCE by ARCH_LEAST or less: level. Else the rest of BRIDGE_CLEARANCE, at most
    ARCH_SPAN_SHARE of DECK_SPAN (a low arc), and at least what keeps the crown's underside BRIDGE_CLEARANCE_MIN over the water."""
    if clear >= BRIDGE_CLEARANCE - ARCH_LEAST:
        return 0.0
    rise = max(min(BRIDGE_CLEARANCE - clear, ARCH_SPAN_SHARE * DECK_SPAN), BRIDGE_CLEARANCE_MIN + DECK_UNDERSIDE - clear)
    return round(rise, 4) if rise >= ARCH_LEAST else 0.0


def arch_verdicts(heights, water):
    """BAKE.5's arch verdict on the final land, written into heights.json `fixed` in place (planes_faces_stage.run_in(), just
    before the world folder's flush): for every bridge over a river (`river`, `held`, deck_held() at the settle), `arch`, how much
    its deck's middle rises over its banks' level: arch_rise() of the deck's clearance over the river's surface where the deck is
    held, else 0. The surface is its reach's level (water.json), else the river room's floor (heights.json rooms), never its
    bed. The client draws the arch from this alone (BridgeArch).
    Returns {bridge: arch} of the arched ones."""
    levels = {r["id"]: r["level"] for r in (water or {}).get("reaches") or []}
    reach_of = (water or {}).get("rooms") or {}
    arched = {}
    for bridge, entry in (heights.get("fixed") or {}).items():
        river = entry.get("river")
        if not river or "floor" not in entry:
            continue
        floor = levels.get(reach_of.get(river))
        if floor is None:
            floor = ((heights.get("rooms") or {}).get(river) or {}).get("floor")
        arch = arch_rise(float(entry["floor"]) - float(floor)) if entry.get("held") and floor is not None else 0.0
        entry["arch"] = arch
        if arch > 0.0:
            arched[bridge] = arch
    return arched


def deck_bank(st, surface, bridge, river):
    """MapLayout.deck_bank()."""
    held = held_bank(st, surface, bridge, river)
    if not math.isnan(held) or bridge not in st.over_by_hand or river not in st.under:
        return held
    course = []
    for k in (1, 2):
        end = st.under[river][k]
        if end and end in st.rooms:
            course.append((st.cell[end][0], st.cell[end][1]))
    total, count = 0.0, 0
    for direction in HORIZONTAL:
        beside = (st.cell[bridge][0] + OFFSETS[direction][0], st.cell[bridge][1] + OFFSETS[direction][1])
        if beside in course:
            continue
        for bank in st.targets(bridge, direction):
            if bank != bridge and bank != river and not st.deathtrap(bank) and bank not in st.bridge_set \
                    and (st.cell[bank][0], st.cell[bank][1]) == beside:
                return math.nan
        for room in st.cells_at.get(beside, []):
            if room in surface and room not in st.bridge_set and not st.water(room):
                total += surface[room]
                count += 1
    return total / count if count else math.nan


def settle_bridges(st, surface):
    """settle_bridges(): every other bridge between its banks. Returns {bridge: shift}."""
    before = {}
    for bridge in st.bridges:
        if bridge not in surface:
            continue
        before[bridge] = surface[bridge]
        if st.river_under(bridge) or bridge in st.deck_water:
            continue
        held = held_bank(st, surface, bridge, "", True)
        if not math.isnan(held):
            surface[bridge] = held
            continue
        low, high = math.inf, -math.inf
        for direction in HORIZONTAL:
            for bank in st.targets(bridge, direction):
                if bank == bridge or bank not in surface or st.water(bank) or st.deathtrap(bank) or bank in st.bridge_set:
                    continue
                low = min(low, surface[bank])
                high = max(high, surface[bank])
        if low <= high:
            surface[bridge] = min(max(surface[bridge], low), high)
    seen = set()
    for bridge in before:
        if bridge in seen:
            continue
        chain = [bridge]
        seen.add(bridge)
        head = 0
        top = surface[bridge]
        while head < len(chain):
            room = chain[head]
            head += 1
            for direction in HORIZONTAL:
                for other in st.targets(room, direction):
                    if other in before and other not in seen:
                        seen.add(other)
                        chain.append(other)
                        top = max(top, surface[other])
        if len(chain) > 1:
            for room in chain:
                surface[room] = top
    shifts = {}
    for bridge, was in before.items():
        if abs(surface[bridge] - was) > 0.0001:
            shifts[bridge] = surface[bridge] - was
    return shifts


def deck_ends(st, surface, step=STEP_MAX):
    """FIX.798 step 5: a bridge deck's ends join the solve, one rule for every bridge (no per-bridge statement). Each end of a deck (a room of
    `st.bridges` or `st.decks`, not a vessel afloat) stands within `step` (bake.json heights.step_max, the walkable step) of the room it leads
    to: the deck keeps the floor the rules above gave it (its banks, its clearance over the water, a bank that cannot rise), and a bank of open
    land further than a step from it is brought to the step (up under a deck over it, down under a deck under it). A bank the rule does not
    move (built or dug: its group stands flat; a deathtrap) is listed, as is a bank two decks ask of in ways that cannot both hold; water,
    another bridge and a room off the land (a space's) are not a deck's bank here. `surface` changed in place.
    Returns (moved {bank: [was, now]}, unmet [{deck, bank, gap, why}])."""
    asks = collections.defaultdict(list)            # bank -> [(deck, its floor)]
    unmet = []
    for deck in sorted(set(st.bridges) | set(st.decks)):
        if deck not in surface or deck in st.afloat:
            continue
        for direction in HORIZONTAL:
            for bank in st.targets(deck, direction):
                if bank == deck or bank not in surface or bank in st.bridge_set or bank in st.decks or st.water(bank):
                    continue
                gap = surface[bank] - surface[deck]
                if st.deathtrap(bank) or st.built_or_dug(bank):
                    if abs(gap) > step + 1e-6:
                        unmet.append({"deck": deck, "bank": bank, "gap": round(gap, 3), "why": "deathtrap" if st.deathtrap(bank) else "built"})
                    continue
                asks[bank].append((deck, surface[deck]))
    moved = {}
    for bank in sorted(asks):
        low = max(f for _, f in asks[bank]) - step
        high = min(f for _, f in asks[bank]) + step
        was = surface[bank]
        if low > high + 1e-6:
            unmet += [{"deck": d, "bank": bank, "gap": round(was - f, 3), "why": "decks apart"} for d, f in asks[bank] if abs(was - f) > step + 1e-6]
            continue
        now = min(max(was, low), high)
        if abs(now - was) > 1e-9:
            surface[bank] = now
            moved[bank] = [was, now]
    return moved, unmet


def settle_surface(st, start=None):
    """settle_surface(): {"surface": {room: height}, "dips", "banks", "deck_water", "arches", "shifts",
    "sea_floors", "touched": the rooms a rule changed, "deck_ends", "deck_ends_unmet": deck_ends()'s}. `start` gives some rooms another land than the cell's (the
    bake's own floors); every other room stands on the land of its cell."""
    start = start or {}
    surface = {}
    for room in st.ids:
        surface[room] = start[room] if room in start else st.land(st.cell[room])
    base = dict(surface)
    # What is built or dug stands flat, as a group, at the land of its ways in from the open, or of its own cells.
    seen = set()
    for room in list(surface):
        if room in seen or not st.built_or_dug(room) or st.deathtrap(room):
            continue
        group = [room]
        seen.add(room)
        doors = []
        head = 0
        while head < len(group):
            here = group[head]
            head += 1
            for direction in HORIZONTAL + VERTICAL:
                for other in st.targets(here, direction):
                    if other not in surface or st.deathtrap(other):
                        continue
                    if st.built_or_dug(other):
                        if other not in seen:
                            seen.add(other)
                            group.append(other)
                    elif st.cell[other][2] == 0:
                        doors.append(surface[other])
        level = sum(doors) / len(doors) if doors else 0.0
        if not doors:
            for member in group:
                level += surface[member] / len(group)
        for member in group:
            surface[member] = level
    # A river under a bridge, the bridge over it, the banks risen to the deck.
    dips, banks, levels, sea_floors = {}, {}, {}, {}
    for river in st.under_order:
        if river not in surface:
            continue
        if st.under[river][0] in st.afloat:
            continue
        levels[river] = (surface.get(st.under[river][1], 0.0) + surface.get(st.under[river][2], 0.0)) * 0.5
        dips[river] = RIVER_DIP
        passed = {river}
        ring = [st.under[river][1], st.under[river][2]]
        own = []
        sea = -math.inf
        for step in range(1, DIP_REACH + 1):
            dip = RIVER_DIP * (1.0 - step / (DIP_REACH + 1))
            following = []
            for room in ring:
                if room in passed or room not in surface or not st.water(room) or room in st.under:
                    continue
                passed.add(room)
                if surface[room] <= 0.0 and room in st.sea_rooms:
                    sea = max(sea, surface[room])
                    continue
                own.append(room)
                dips[room] = max(dips.get(room, 0.0), dip)
                for direction in HORIZONTAL:
                    for other in st.targets(room, direction):
                        if other not in passed:
                            following.append(other)
            ring = following
        if sea > -math.inf:
            sea_floors[river] = sea
            for room in own:
                sea_floors[room] = max(sea_floors.get(room, -math.inf), sea)
    for room in list(dips):
        if room not in st.under:
            dipped = surface[room] - dips[room]
            if room in sea_floors:
                dipped = max(dipped, min(surface[room], sea_floors[room]))
                dips[room] = surface[room] - dipped
            surface[room] = dipped
    for river in levels:
        surface[river] = levels[river] - RIVER_DIP
        if river in sea_floors:
            surface[river] = max(surface[river], min(levels[river], sea_floors[river]))
            dips[river] = levels[river] - surface[river]
        bridge = st.under[river][0]
        if bridge not in surface:
            continue
        lift = surface[river] + BRIDGE_CLEARANCE - surface[bridge]
        held = deck_bank(st, surface, bridge, river)
        if not math.isnan(held):
            surface[bridge] = min(max(held, levels[river]), max(surface[bridge], surface[bridge] + lift))
            continue
        # The deck stands at its banks' level (the higher bank's floor), not 5 over the river (round 3: "floating above its coast"); the
        # clearance over the water is a minimum, and a deck that would be lower lifts, with a ramp in the banks' bands (fine_stage()).
        floors = [surface[bank] for direction in HORIZONTAL for bank in st.targets(bridge, direction)
                  if bank in surface and bank != river and not st.water(bank) and not st.built_or_dug(bank) and bank not in st.under
                  and bank not in st.bridge_set]
        surface[bridge] = max(max(floors) if floors else surface[bridge], levels[river] + BRIDGE_CLEARANCE_MIN)
    # A vessel afloat on the river of its cell.
    for river in st.under_order:
        vessel = st.under[river][0]
        if river in surface and vessel in surface and vessel in st.afloat:
            surface[vessel] = surface[river] + AFLOAT_DECK
    # A bridge that is itself the river's cell.
    st.deck_water = {}
    for deck in st.decks:
        if deck not in surface or st.river_under(deck):
            continue
        water_level = surface[deck]
        best, best_rank = [], (-math.inf, -math.inf)
        for pair in st.decks[deck]:
            if pair[0] not in surface or pair[1] not in surface:
                continue
            rank = (float(pair[2]), (surface[pair[0]] + surface[pair[1]]) * 0.5 - water_level)
            if not best or rank[0] > best_rank[0] or (rank[0] == best_rank[0] and rank[1] > best_rank[1]):
                best, best_rank = pair, rank
        if not best:
            continue
        st.deck_water[deck] = water_level
        # At the higher bank's floor of its pair, over the water by BRIDGE_CLEARANCE_MIN at least (round 3).
        surface[deck] = max(water_level + BRIDGE_CLEARANCE_MIN, max(surface[best[0]], surface[best[1]]))
        st.decks[deck].remove(best)
        st.decks[deck].insert(0, best)
    shifts = settle_bridges(st, surface)
    # every deck's ends within a step of the rooms they lead to (deck_ends(), after the decks and bridges stand)
    ends, ends_unmet = deck_ends(st, surface)
    arches = {}
    for river in levels:
        bridge = st.under[river][0]
        if bridge not in surface or math.isnan(deck_bank(st, surface, bridge, river)):
            continue
        rise = arch_rise(surface[bridge] - levels[river])      # over the water's surface, not the bed RIVER_DIP under it
        if rise > 0.0:
            arches[bridge] = rise
    touched = {room for room in surface if abs(surface[room] - base[room]) > 1e-9}
    return {"surface": surface, "dips": dips, "banks": banks, "deck_water": dict(st.deck_water), "arches": arches,
            "shifts": shifts, "sea_floors": sea_floors, "touched": touched,
            "deck_ends": ends, "deck_ends_unmet": ends_unmet}


def land_means(coarse, box, texels, width):
    """A function (x, y) -> the mean of the texels of cell (x, y) in `coarse` (rows x width): the land the client reads
    under a cell (WorldSurface.height_at()); 0.0 outside the box."""
    flat = np.asarray(coarse, np.float64).reshape(-1, width)
    rows = flat.shape[0]

    def land(x, y):
        i0 = (x - box["west"]) * texels
        j0 = (box["north"] - y) * texels
        if i0 < 0 or j0 < 0 or i0 + texels > width or j0 + texels > rows:
            return 0.0
        return float(flat[j0:j0 + texels, i0:i0 + texels].sum()) / (texels * texels)
    return land


def settling_of(settle, rooms, coarse, box, texels, width, held=()):
    """The Settling over the bake's rooms and final coarse surface, from step 4's `settle_input` pieces. `held`: the rooms of a
    house model (bake/land/house_solve.py), which the layout draws as an instance and the land still settles as its own."""
    facts = dict(settle)
    facts["surface_ids"] = sorted({str(i) for i in facts["surface_ids"] if str(i) in rooms} | {str(i) for i in held if str(i) in rooms}, key=int)
    cell = {str(i): (rooms[str(i)]["x"], rooms[str(i)]["y"], rooms[str(i)]["z"]) for i in facts["surface_ids"]}
    return Settling(rooms, cell, facts, land_means(coarse, box, texels, width))


# The floor by the PLACE kind (tools/found_gd/rooms/place_floor.gd, PlaceFloor; root B, review 2026-10-18 point 7, the user: "It is indoors, but this
# means some sort of rock, under rock cave etc."): a room the map calls INDOORS is a built floor only in a settlement or a building --
# its name names a built thing, or more of its compass ways lead to a town's rooms (CITY) than to the land. Elsewhere on the world's
# grid it is under rock or sheltered: a natural place, its floor the land's (the terrain most of its ways lead to, else the one its
# name says, else rock), on the surface with no plate. A cavern's or a tunnel's room the sun reaches (a mouth in the open) is natural
# ground too, keeping its terrain. The same rule as the client's, so both agree.
