import numpy as np

from bake.land.settle import MODEL_CLEAR, MODEL_KEPT, MODEL_SEAT, model_floor, passage_floor
from bake.shared.common import COMPASS, f16_at_least

UNDER_CLEAR = 2.0


def deck_floor(deck, text, ends, under, water=None, hung=None):
    """The one rule of a deck's height (FIX.271): a bridge over a cut (its words `text` name one: BRIDGE_CUT_WORDS) rests on its rims, the
    lower of `ends` (its end rooms' floors where they meet it), never down in the cut (the user at 115363 Stone Bridge, 2026-10-25: "The
    bridge does not touch the canyon border ... And the bridge should be higher"); any bridge stands UNDER_CLEAR over the land rooms under
    it (`under`, their floors: 113774 over Sloping Ravine 113179); a deck its banks rise to, over water whose reach stands at `water`,
    stands level at passage_floor() of it at least (FIX.462; round 3: at its banks' level, the clearance a minimum); a deck drawn as a model
    stands model_floor() over the rooms below it (`hung`: (their floors, the piece's `under`), FIX.1686). Raises only: returns
    max(deck, those)."""
    from bake.shared.surface_recipe import BRIDGE_CUT_WORDS
    least = [float(deck)]
    if ends and BRIDGE_CUT_WORDS.search(text or ""):
        least.append(min(float(e) for e in ends))
    if under:
        least.append(max(float(u) for u in under) + UNDER_CLEAR)
    if water is not None:
        least.append(passage_floor(water))
    if hung and hung[0]:
        least.append(model_floor(*hung))
    if max(least) <= float(deck) + 1e-3:
        return float(deck)
    floor = float(np.float16(max(least)))
    if hung and hung[0]:
        floor = max(floor, f16_at_least(model_floor(*hung)))
    return max(floor, f16_at_least(passage_floor(water))) if water is not None else floor


def deck_water(fixed, levels, floor_of=None, afloat=()):
    """The water each deck its banks rise to stands over, as the floor stage levels it (`levels` {room of water: its reach's level},
    hand.water_floors()): a bridge's (`fixed` row with `river`, not `held`: a held deck arches, settle.arch_verdicts()) its river's level,
    else its river room's floor (`floor_of`); a deck that is its river's own cell (`over`: the rooms of water it leads to) the highest
    of theirs. A vessel `afloat` rides its water and is none. Returns {deck: level}."""
    out = {}
    for did, entry in fixed.items():
        if did in afloat:
            continue
        if entry.get("river"):
            if entry.get("held"):
                continue
            river = str(entry["river"])
            near = [levels.get(river, (floor_of or {}).get(river))]
        else:
            near = [levels.get(str(r), (floor_of or {}).get(str(r))) for r in entry.get("over") or ()]
        near = [float(v) for v in near if v is not None]
        if near:
            out[did] = max(near)
    return out


def rim_decks(fixed, rooms, floor_of, under_of=None, water_of=None, hung_of=None):
    """deck_floor() on the floor stage's floors (bake/land/fine_stage.py; the planes stage applies it again on its solved planes,
    planes_region.planes_step()): `fixed` heights' fixed rows ({id: {floor, kind}}), `rooms` the map's ({id: {name, desc, exits}}),
    `floor_of` {room: floor} of the plated rooms, `under_of` {bridge: [floors of the land rooms under its rect a storey below]},
    `water_of` {deck: the level of its water} (deck_water()), `hung_of` {bridge: (floors of the rooms below it, its model's `under`)}
    (below_of()). Returns {deck: (was, now)}, the decks raised only."""
    out = {}
    for bid, entry in sorted(fixed.items(), key=lambda kv: int(kv[0])):
        room = rooms.get(bid)
        if room is None:
            continue
        water = (water_of or {}).get(bid)
        if entry.get("kind") == "bridge":
            ends = [floor_of[str(t)] for d, targets, _f in room.get("exits") or () if d in COMPASS for t in targets if str(t) in floor_of]
            now = deck_floor(entry["floor"], (room.get("name") or "") + " " + (room.get("desc") or ""), ends, (under_of or {}).get(bid), water, (hung_of or {}).get(bid))
        elif water is not None:
            now = deck_floor(entry["floor"], "", (), None, water)
        else:
            continue
        if now > float(entry["floor"]) + 1e-3:
            out[bid] = (float(entry["floor"]), now)
    return out


def model_hang(bridges_file, pieces_file):
    """{map id of a bridge room: the `under` of the model it wears}: data/props/bridges.json's rooms with a `model`, that piece's `walk`
    in data/props/imported_pieces.json (tools/meshy_kit/bridge_walk.py). A model without one is left out; a missing or broken file, or
    no model with one at all, raises: the raise and the check never go silent together."""
    import json
    with open(bridges_file, encoding="utf-8") as handle:
        rooms = json.load(handle).get("rooms") or {}
    with open(pieces_file, encoding="utf-8") as handle:
        pieces = json.load(handle).get("pieces") or {}
    out = {}
    for row in rooms.values():
        walk = (pieces.get(row.get("model")) or {}).get("walk") or {}
        if row.get("map_id") is not None and walk.get("under") is not None:
            out[str(row["map_id"])] = float(walk["under"])
    if not out:
        raise ValueError("no bridge model with a measured hang in %s and %s" % (bridges_file, pieces_file))
    return out


def down_of(rooms):
    """{room: the rooms its `down` ways lead to} of `rooms` ({id: {exits: [(dir, targets, flags)]}})."""
    return {rid: [str(t) for d, targets, _f in room.get("exits") or () if d == "down" for t in targets] for rid, room in rooms.items()}


def below_of(fixed, below, floor_of, hang_of):
    """{bridge: (floors of the rooms below it, its model's under)} for each fixed bridge `hang_of` knows (model_hang()); `below` {room: the
    rooms its `down` ways lead to} (down_of()). A held deck (it arches, bridge.arch), a bridge of MODEL_KEPT and a bridge with no room below are left out."""
    out = {}
    for bid, entry in fixed.items():
        if entry.get("kind") != "bridge" or entry.get("held") or bid not in hang_of or bid in MODEL_KEPT:
            continue
        floors = [floor_of[t] for t in below.get(bid) or () if t in floor_of]
        if floors:
            out[bid] = (floors, hang_of[bid])
    return out


def headroom_faults(fixed, below, floor_of, hang_of, slack=1e-3):
    """bridge.passage's read-back for a model deck (FIX.1686): each fixed bridge whose model (`hang_of`) hangs under its roadway, the
    deck's top (floor and arch) less the hang, over the highest floor of the rooms below it (`below`, `floor_of`: heights.json's rooms) with
    under MODEL_CLEAR clear (the model seated MODEL_SEAT lower), the measure of tests/bridge_deck_crowd_smoke.gd. Returns [(bridge, the clear)] short."""
    faults = []
    for bid, entry in sorted(fixed.items(), key=lambda kv: int(kv[0])):
        floors = [floor_of[t] for t in below.get(bid) or () if t in floor_of]
        if bid not in hang_of or bid in MODEL_KEPT or not floors or "floor" not in entry:
            continue
        clear = float(entry["floor"]) + float(entry.get("arch") or 0.0) - hang_of[bid] - MODEL_SEAT - max(floors)
        if clear < MODEL_CLEAR - slack:
            faults.append((bid, round(clear, 3)))
    return faults
