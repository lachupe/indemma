import numpy as np

from bake.shared.common import COMPASS

UNDER_CLEAR = 2.0


def deck_floor(deck, text, ends, under):
    """The one rule of a deck's height (FIX.271): a bridge over a cut (its words `text` name one: BRIDGE_CUT_WORDS) rests on its rims, the
    lower of `ends` (its end rooms' floors where they meet it), never down in the cut (the user at 115363 Stone Bridge, 2026-10-25: "The
    bridge does not touch the canyon border ... And the bridge should be higher"); any bridge stands UNDER_CLEAR over the land rooms under
    it (`under`, their floors: 113774 over Sloping Ravine 113179). Raises only: returns max(deck, those)."""
    from bake.shared.surface_recipe import BRIDGE_CUT_WORDS
    least = [float(deck)]
    if ends and BRIDGE_CUT_WORDS.search(text or ""):
        least.append(min(float(e) for e in ends))
    if under:
        least.append(max(float(u) for u in under) + UNDER_CLEAR)
    return float(np.float16(max(least))) if max(least) > float(deck) + 1e-3 else float(deck)


def rim_decks(fixed, rooms, floor_of, under_of=None):
    """deck_floor() on the floor stage's floors (bake/land/fine_stage.py; the planes stage applies it again on its solved planes,
    planes_region.planes_step()): `fixed` heights' fixed rows ({id: {floor, kind}}), `rooms` the map's ({id: {name, desc, exits}}),
    `floor_of` {room: floor} of the plated rooms, `under_of` {bridge: [floors of the land rooms under its rect a storey below]}. Returns
    {bridge: (was, now)}, the decks raised only."""
    out = {}
    for bid, entry in sorted(fixed.items(), key=lambda kv: int(kv[0])):
        room = rooms.get(bid)
        if entry.get("kind") != "bridge" or room is None:
            continue
        ends = [floor_of[str(t)] for d, targets, _f in room.get("exits") or () if d in COMPASS for t in targets if str(t) in floor_of]
        now = deck_floor(entry["floor"], (room.get("name") or "") + " " + (room.get("desc") or ""), ends, (under_of or {}).get(bid))
        if now > float(entry["floor"]) + 1e-3:
            out[bid] = (float(entry["floor"]), now)
    return out
