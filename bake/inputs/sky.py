"""The sky over a room, in Python: the one accessor (FIX.800 step 5, registry row `room.sky`).

The game's owner is SkyRule (tools/found_gd/rooms/sky_rule.gd, asked through SkyRule.on().sky()). Python cannot ask it, so it reads
what the found run recorded of it: data/overlays/found.json `facts.sky`, the rule's sky by room key wherever it differs from
what the terrain alone gives (tools/found_gd/steps/found_tool.gd skies(), SkyRule.terrain_sky()). Every bake stage and tool that asks "is this
room under a roof, under rock or open" asks sky_of() here, never a tuple of terrains of its own.

terrain_sky() mirrors SkyRule.terrain_sky() (the found run asks it, found_tool.gd skies()): tests/fixtures/parity/terrain_sky.json holds both to the same answers
(tests/test_sky_parity.py here, tests/sky_parity_smoke.gd in the game).
"""
import os

from bake.shared import code_ran, found_layer, keys, map_seed
from bake.inputs.spaces import found_part

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
FOUND = found_layer.PATH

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
    return dict(found_part(found_path)["facts"].get("sky", {}))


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
    def for_map(cls, mm, found_path=FOUND):
        return cls(keys.overlay_keys(mm), {i: room.get("terrain", "") for i, room in mm.items()}, recorded(found_path))

    def of(self, i, terrain=None):
        return sky_of(self.keys.get(i, ""), self.terrains.get(i, "") if terrain is None else terrain, self.skies)


def _path_stamp(path):
    try:
        st = os.stat(path)
        return (st.st_mtime_ns, st.st_size)
    except OSError:
        return None


@code_ran.memo(4, key=lambda seed, found_path, _stamp: (id(seed), os.path.realpath(found_path), _stamp))
def _skies_for_seed(seed, found_path, _stamp):
    from bake.inputs import room_reading as rr
    return Skies.for_map(rr._load_of_seed(seed), found_path)


def skies_for_map(map_path, found_path=FOUND):
    return _skies_for_seed(map_seed.read_cached(map_path), found_path, _path_stamp(found_path))


def stamp(mm, found_path=FOUND):
    """Returns a shallow copy of `mm` with each room's sky set (room['sky']), without mutating `mm`."""
    skies = Skies.for_map(mm, found_path)
    return {i: dict(room, sky=skies.of(i)) for i, room in mm.items()}


def of_room(room):
    """The sky of an `mm` room: what stamp() wrote; a room it did not stamp has the sky its terrain gives (which is what the
    found layer holds for every room it does not list)."""
    return room.get("sky") or terrain_sky(room.get("terrain", ""))
