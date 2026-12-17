import numpy as np

from bake.land.settle import passage_floor
from bake.shared.common import COMPASS, f16_at_least

UNDER_CLEAR = 2.0


def deck_floor(deck, text, ends, under, water=None):
    """The one rule of a deck's height (FIX.271): a bridge over a cut (its words `text` name one: BRIDGE_CUT_WORDS) rests on its rims, the
    lower of `ends` (its end rooms' floors where they meet it), never down in the cut (the user at 115363 Stone Bridge, 2026-10-25: "The
    bridge does not touch the canyon border ... And the bridge should be higher"); any bridge stands UNDER_CLEAR over the land rooms under
    it (`under`, their floors: 113774 over Sloping Ravine 113179); a deck its banks rise to, over water whose reach stands at `water`,
    stands level at passage_floor() of it at least (FIX.462; round 3: at its banks' level, the clearance a minimum). Raises only: returns
    max(deck, those)."""
    from bake.shared.surface_recipe import BRIDGE_CUT_WORDS
    least = [float(deck)]
    if ends and BRIDGE_CUT_WORDS.search(text or ""):
        least.append(min(float(e) for e in ends))
    if under:
        least.append(max(float(u) for u in under) + UNDER_CLEAR)
    if water is not None:
        least.append(passage_floor(water))
    if max(least) <= float(deck) + 1e-3:
        return float(deck)
    floor = float(np.float16(max(least)))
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


def rim_decks(fixed, rooms, floor_of, under_of=None, water_of=None):
    """deck_floor() on the floor stage's floors (bake/land/fine_stage.py; the planes stage applies it again on its solved planes,
    planes_region.planes_step()): `fixed` heights' fixed rows ({id: {floor, kind}}), `rooms` the map's ({id: {name, desc, exits}}),
    `floor_of` {room: floor} of the plated rooms, `under_of` {bridge: [floors of the land rooms under its rect a storey below]},
    `water_of` {deck: the level of its water} (deck_water()). Returns {deck: (was, now)}, the decks raised only."""
    out = {}
    for bid, entry in sorted(fixed.items(), key=lambda kv: int(kv[0])):
        room = rooms.get(bid)
        if room is None:
            continue
        water = (water_of or {}).get(bid)
        if entry.get("kind") == "bridge":
            ends = [floor_of[str(t)] for d, targets, _f in room.get("exits") or () if d in COMPASS for t in targets if str(t) in floor_of]
            now = deck_floor(entry["floor"], (room.get("name") or "") + " " + (room.get("desc") or ""), ends, (under_of or {}).get(bid), water)
        elif water is not None:
            now = deck_floor(entry["floor"], "", (), None, water)
        else:
            continue
        if now > float(entry["floor"]) + 1e-3:
            out[bid] = (float(entry["floor"]), now)
    return out
