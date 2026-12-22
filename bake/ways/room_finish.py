"""How finished a room's floor is round a way's opening (RoomWays.finish_of_room, WayShape.finish): hewn, natural rock, built in rock,
or natural or built ground."""
from __future__ import annotations

from bake.shared import vocab
from bake.room_rules.room_facts import look, sky as sky_mod
from bake.shared import way_shape as ws

DUG = ("TUNNEL", "CAVERN")
BUILT = vocab.terrain("town")


def finish(hewn, masonry, in_rock, natural_ground):
    if hewn:
        return ws.FINISH_ROUGH
    if masonry == "natural":
        return ws.FINISH_NATURAL
    if in_rock:
        return ws.FINISHED
    return ws.FINISH_NATURAL if natural_ground else ws.FINISHED


def natural_ground(w, rid, terrain):
    if terrain in BUILT:
        return False
    return w.layout.family_of(w.layout.space_of(rid)) not in ws.built_spaces()


def finish_of_room(w, rid):
    patch = w.resolve(rid)
    terrain = w.floors.terrain_of(rid)
    in_rock = terrain in DUG or w.sky.look_sky(rid) == sky_mod.UNDERGROUND
    return finish(bool(patch.get("hewn", False)), str(patch.get("masonry", look.default_family(terrain))), in_rock,
                  natural_ground(w, rid, terrain))
