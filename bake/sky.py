"""The sky over a room, in Python: the one accessor (FIX.800 step 5, registry row `room.sky`).

The game's owner is SkyRule (src/shared/map/sky_rule.gd, asked through RoomSky.sky_of()). Python cannot ask it, so it reads
what the found run recorded of it: data/overlays/found.json `facts.sky`, the rule's sky by room key wherever it differs from
what the terrain alone gives (bake/steps/found_tool.gd skies(), SkyRule.terrain_sky()). Every bake stage and tool that asks "is this
room under a roof, under rock or open" asks sky_of() here, never a tuple of terrains of its own.

terrain_sky() mirrors SkyRule.terrain_sky() (the found run asks it, found_tool.gd skies()): tests/fixtures/parity/terrain_sky.json holds both to the same answers
(tests/test_sky_parity.py here, tests/sky_parity_smoke.gd in the game).
"""
import json
import os

from bake import keys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FOUND = os.path.join(ROOT, "data", "overlays", "found.json")

OPEN = "open"
ROOFED = "roofed"
UNDERGROUND = "underground"
SKIES = (OPEN, ROOFED, UNDERGROUND)


def terrain_sky(terrain):
    """The sky a terrain alone gives: rock over a tunnel or a cavern, a roof over INDOORS, the open sky over the rest."""
    if terrain in ("TUNNEL", "CAVERN"):
        return UNDERGROUND
    if terrain == "INDOORS":
        return ROOFED
    return OPEN


def recorded(found_path=FOUND):
    """The found layer's skies, by room key: the rule's answer where it is not the terrain's."""
    with open(found_path, encoding="utf-8") as handle:
        return dict(json.load(handle).get("facts", {}).get("sky", {}))


def sky_of(key, terrain, skies):
    """The sky over the room of overlay key `key` and terrain `terrain`: OPEN, ROOFED or UNDERGROUND."""
    return skies.get(key) or terrain_sky(terrain)


def covered(sky):
    """Whether a room under `sky` has something over it (a roof or rock): no rain, no sun, no open-air growth."""
    return sky != OPEN


class Skies:
    """The skies of one map, asked by MMapper id: `Skies.for_map(mm).of(i)` (mm as tools/mm2_xml.py reads it)."""

    def __init__(self, keys_by_id, terrains, skies):
        self.keys, self.terrains, self.skies = keys_by_id, terrains, skies

    @classmethod
    def for_map(cls, mm, found_path=FOUND, source_hash=""):
        return cls(keys.overlay_keys(mm, source_hash), {i: room.get("terrain", "") for i, room in mm.items()}, recorded(found_path))

    def of(self, i, terrain=None):
        return sky_of(self.keys.get(i, ""), self.terrains.get(i, "") if terrain is None else terrain, self.skies)


def stamp(mm, found_path=FOUND, source_hash=""):
    """Writes each room's sky into `mm` (room['sky']), once after the map is read (a tool's main, after rr.load())."""
    skies = Skies.for_map(mm, found_path, source_hash)
    for i, room in mm.items():
        room["sky"] = skies.of(i)
    return mm


def of_room(room):
    """The sky of an `mm` room: what stamp() wrote; a room it did not stamp has the sky its terrain gives (which is what the
    found layer holds for every room it does not list)."""
    return room.get("sky") or terrain_sky(room.get("terrain", ""))
