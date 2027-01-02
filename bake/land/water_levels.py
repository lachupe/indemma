from bake.land.bank_levels import bank_floors
from bake.land.room_reaches import room_reaches
from bake.land.water_links import water_links


def water_levels(rooms, floor, bridges, hand, falls, land=None, sea=None, sea_out=None, drops=None, held=None, course=()):
    """The level of every room of water ({id: {rect, cx, cy, name, terrain}}, floors `floor`): its reach's (room_reaches()). The bake stands each
    room of water no higher than it before the surface is solved (world_bake.water_floors()), so that the plates, the walked corridors and the
    water agree: bake4 let a lake lie at its lowest floor under rooms the solve left up to 10 higher (Mirrormere 16466 at 65.3 in a lake at
    55.75, the Festering Lake 14742 at 63.3 in one at 53.4: walked cliffs at their shores), a river's room 0.3 over its reach, a hand fall's foot
    1.3 under its floor (the Glanduin's 12353). `land`: the land rooms beside ({id: {rect, cx, cy, f}}, land_beside()) for the banks; `sea`
    (rooms of the sea, its level) for sea_reaches(); `sea_out`: a set the sea's rooms of water join; `held`, `course`: room_reaches(). Returns {room: level}."""
    links, _, _ = water_links(rooms, bridges)
    reaches, reach_of = room_reaches(rooms, floor, links, hand, falls, bank_floors(rooms, land) if land else None, sea, drops, held, course, land)
    if sea_out is not None:
        sea_out.update(i for i, k in reach_of.items() if reaches[k].get("sea"))
    return {i: reaches[k]["level"] for i, k in reach_of.items()}
