from __future__ import annotations

from dataclasses import replace
from fractions import Fraction

from tools.house_lab import parts as P
from tools.house_lab import plan
from tools.house_lab import town
from tools.house_lab.plan import Face, Look, Opening, Shared, room
from tools.house_lab.vary import Variation

q = P.q


def _w(room_key: str, side: str, at, kind: str = "window", span=4, source: str = "") -> Opening:
    return Opening(room_key, side, q(at), kind, q(span), source or f"{kind}:{room_key}-{side}-{at}")


def _fix(key: str, about: str, rooms, shared, openings, size, roof: str = "x", **extra) -> plan.Fixture:
    return plan.Fixture(key, about, (), rooms, shared, openings, (q(size[0]), q(size[1])), roof, **extra)


def _south_gatehouse() -> plan.Fixture:
    rooms = (
        room("gate-tw", 0, 0, 16, 16, levels=3),
        room("gate-arch", 16, 0, 32, 16, levels=2),
        room("gate-te", 32, 0, 48, 16, levels=3),
    )
    shared = (
        Shared("gate-arch", "gate-tw", "door", q(8), swing_into="gate-tw", source="way:gate-west-tower"),
        Shared("gate-arch", "gate-te", "door", q(8), swing_into="gate-te", source="way:gate-east-tower"),
    )
    openings = (
        _w("gate-arch", "south", 24, "door", span="4.4", source="way:fornost-portcullis"),
        _w("gate-arch", "north", 24, "door", span="4.4", source="way:fornost-inner-gate"),
        _w("gate-tw", "south", 8, source="window:tw-s"),
        _w("gate-tw", "west", 8, source="window:tw-w"),
        _w("gate-te", "south", 40, source="window:te-s"),
        _w("gate-te", "east", 8, source="window:te-e"),
    )
    return _fix(
        "fornost-south-gate",
        "Fornost Main South Gatehouse (3855, 3863, 17855-17859): portcullis passage under battlements flanked by twin 3-storey stone towers",
        rooms, shared, openings, (48, 16), roof=plan.BATTLEMENTS, family="castle",
        towers=("gate-tw", "gate-te"),
    )


def _curtain_wall(key: str, length: int, depth: int, door_side: str, tower_start: bool = False,
                  tower_end: bool = False, axis: str = "x") -> plan.Fixture:
    if axis == "x":
        rooms, shared, openings, towers = [], [], [], []
        x = 0
        if tower_start:
            rooms.append(room(f"{key}-t0", 0, 0, 16, 16, levels=3))
            towers.append(f"{key}-t0")
            x = 16
        w_end = length - (16 if tower_end else 0)
        wall_key = f"{key}-w"
        y0, y1 = (4, 4 + depth) if (tower_start or tower_end) else (0, depth)
        rooms.append(room(wall_key, x, y0, w_end, y1, levels=2))
        openings.append(_w(wall_key, "south" if door_side == "north" else "north", (x + w_end) // 2, source=f"window:{key}-slit"))
        if tower_start:
            shared.append(Shared(wall_key, f"{key}-t0", "door", q(y0 + depth // 2), swing_into=f"{key}-t0", source=f"way:{key}-t0"))
            openings.append(_w(f"{key}-t0", door_side, 8, "door", source=f"way:{key}-door"))
        if tower_end:
            rooms.append(room(f"{key}-t1", w_end, 0, length, 16, levels=3))
            towers.append(f"{key}-t1")
            shared.append(Shared(wall_key, f"{key}-t1", "door", q(y0 + depth // 2), swing_into=f"{key}-t1", source=f"way:{key}-t1"))
            if not tower_start:
                openings.append(_w(f"{key}-t1", door_side, w_end + 8, "door", source=f"way:{key}-door"))
        h_size = 16 if (tower_start or tower_end) else depth
        return _fix(key, f"Fornost 9 m battlemented stone city wall ({key})", tuple(rooms), tuple(shared),
                    tuple(openings), (length, h_size), roof=plan.BATTLEMENTS, family="castle", towers=tuple(towers))
    rooms, shared, openings, towers = [], [], [], []
    z = 0
    if tower_start:
        rooms.append(room(f"{key}-t0", 0, 0, 16, 16, levels=3))
        towers.append(f"{key}-t0")
        z = 16
    w_end = length - (16 if tower_end else 0)
    wall_key = f"{key}-w"
    x0, x1 = (4, 4 + depth) if (tower_start or tower_end) else (0, depth)
    rooms.append(room(wall_key, x0, z, x1, w_end, levels=2))
    openings.append(_w(wall_key, "east" if door_side == "west" else "west", (z + w_end) // 2, source=f"window:{key}-slit"))
    if tower_start:
        shared.append(Shared(wall_key, f"{key}-t0", "door", q(x0 + depth // 2), swing_into=f"{key}-t0", source=f"way:{key}-t0"))
        openings.append(_w(f"{key}-t0", door_side, 8, "door", source=f"way:{key}-door"))
    if tower_end:
        rooms.append(room(f"{key}-t1", 0, w_end, 16, length, levels=3))
        towers.append(f"{key}-t1")
        shared.append(Shared(wall_key, f"{key}-t1", "door", q(x0 + depth // 2), swing_into=f"{key}-t1", source=f"way:{key}-t1"))
        if not tower_start:
            openings.append(_w(f"{key}-t1", door_side, w_end + 8, "door", source=f"way:{key}-door"))
    w_size = 16 if (tower_start or tower_end) else depth
    return _fix(key, f"Fornost 9 m battlemented stone city wall ({key})", tuple(rooms), tuple(shared),
                tuple(openings), (w_size, length), roof=plan.BATTLEMENTS, family="castle", towers=tuple(towers))


def _stone_house(key: str, about: str, width: int, depth: int, storeys: int, door_side: str,
                 roof_kind: str = "flat", old: bool = False, shop: bool = False,
                 windows: str = "shuttered", chimney=None) -> plan.Fixture:
    rooms = tuple(room(f"{key}-{i}", 0, 0, width, depth, i, decorative=i > 0) for i in range(storeys))
    span_len = width if door_side in ("north", "south") else depth
    door_span = "4.4" if shop and span_len >= 12 else 4
    if span_len >= 14:
        cols = (4, span_len - 4)
    else:
        cols = (span_len // 2,)
    openings = [_w(f"{key}-0", door_side, cols[0], "door", span=door_span, source=f"way:{key}")]
    for c in cols[1:]:
        openings.append(_w(f"{key}-0", door_side, c, source=f"window:{key}-0-{c}"))
    for i in range(1, storeys):
        for c in cols:
            openings.append(_w(f"{key}-{i}", door_side, c, source=f"window:{key}-{i}-{c}"))
    form = "flat" if roof_kind == "flat" else "gable"
    covering = "slab" if roof_kind == "flat" else "thatch"
    roof_axis = "x" if door_side in ("north", "south") else "z"
    return _fix(
        key, about, rooms, (), tuple(openings), (width, depth), roof=roof_axis,
        roof_form=form, look=Look(covering=covering), chimney=chimney,
        old=old, face=Face(pattern="plain", infill="stone", windows=windows),
    )


def _crown_inn() -> plan.Fixture:
    rooms = (
        room("crown-w", 0, 0, 16, 16, 0),
        room("crown-e", 16, 0, 32, 16, 0),
        room("crown-up", 0, 0, 32, 16, 1, decorative=True),
    )
    shared = (Shared("crown-w", "crown-e", "open"),)
    openings = (
        _w("crown-w", "north", 8, "door", span="4.4", source="way:market-square"),
        _w("crown-e", "north", 24, source="window:crown-well"),
        _w("crown-up", "north", 8, source="window:crown-u1"),
        _w("crown-up", "north", 16, source="window:crown-u2"),
        _w("crown-up", "north", 24, source="window:crown-u3"),
    )
    return _fix(
        "crown-of-arnor",
        "The Crown of Arnor Inn (3926): large two-cell stone inn facing Market Square with south chimney",
        rooms, shared, openings, (32, 16), roof="x",
        chimney=(q(16), q(12)), look=Look(covering="thatch"),
        face=Face(pattern="plain", infill="stone", windows="multipane"),
    )


def _library() -> plan.Fixture:
    rooms = (
        room("lib-w", 0, 0, 16, 16, 0),
        room("lib-e", 16, 0, 32, 16, 0),
        room("lib-up", 0, 0, 32, 16, 1, decorative=True),
    )
    shared = (Shared("lib-w", "lib-e", "open"),)
    openings = (
        _w("lib-w", "south", 8, "door", span="4.4", source="way:guild-street"),
        _w("lib-e", "south", 24, source="window:lib-g2"),
        _w("lib-up", "south", 8, source="window:lib-u1"),
        _w("lib-up", "south", 16, source="window:lib-u2"),
        _w("lib-up", "south", 24, source="window:lib-u3"),
    )
    return _fix(
        "fornost-library",
        "Fornost Library (3895): grand two-storey stone hall along Guild Street under a flat parapet roof",
        rooms, shared, openings, (32, 16), roof="x",
        roof_form="flat", look=Look(covering="slab"),
        face=Face(pattern="plain", infill="stone", windows="multipane"),
    )


def _garrison() -> plan.Fixture:
    rooms = (
        room("gar-w", 0, 0, 16, 16, 0),
        room("gar-e", 16, 0, 32, 16, 0),
        room("gar-up", 0, 0, 32, 16, 1, decorative=True),
    )
    shared = (Shared("gar-w", "gar-e", "open"),)
    openings = (
        _w("gar-w", "north", 8, "door", span="4.4", source="way:garrison-yard"),
        _w("gar-e", "north", 24, source="window:gar-n"),
        _w("gar-up", "north", 8, source="window:gar-u1"),
        _w("gar-up", "north", 24, source="window:gar-u2"),
    )
    return _fix(
        "fornost-garrison",
        "Fornost Garrison (3870-3872): thick plain stone barracks behind a flat parapet, no west door",
        rooms, shared, openings, (32, 16), roof="x",
        roof_form="flat", look=Look(covering="slab"),
        family="castle",
    )


def _gorduns_barn() -> plan.Fixture:
    rooms = (room("barn-g", 0, 0, 16, 16, 0), room("barn-u", 0, 0, 16, 16, 1, decorative=True))
    openings = (
        _w("barn-g", "west", 8, "door", span="4.4", source="way:kings-road"),
        _w("barn-u", "west", 8, source="window:barn-loft"),
    )
    return _fix(
        "gorduns-barn",
        "Gordun's Barn (3857-3859): two-storey red-painted wooden barn with double doors",
        rooms, (), openings, (16, 16), roof="z",
        look=Look(covering="thatch"), old=True,
        face=Face(pattern="boards", infill="plank", paint="terracotta", windows="plain"),
    )


def _guard_cabin() -> plan.Fixture:
    rooms = (room("pal-cab", 0, 0, 16, 10),)
    openings = (
        _w("pal-cab", "east", 5, "door", source="way:palisade-gate"),
        _w("pal-cab", "south", 8, source="window:pal-cab-s"),
    )
    return _fix(
        "palisade-guard-cabin",
        "Palisade Guard Cabin (3903): small wooden guard house inside the western palisade",
        rooms, (), openings, (16, 10), roof="x",
        look=Look(covering="thatch"), old=True,
        face=Face(pattern="boards", infill="plank", paint="weathered", windows="shuttered"),
    )


def _lay_z(houses: list[town.House], x_at: Fraction, z_start: Fraction, face: str) -> list[town.House]:
    out, cursor = [], z_start
    for h in houses:
        x = x_at - h.footprint[0] if face == "east" else x_at
        out.append(replace(h, at=(x, cursor)))
        cursor += h.footprint[1]
    return out


def _place_at(h: town.House, x: int, z: int) -> town.House:
    return replace(h, at=(q(x), q(z)))


def build_fornost() -> town.Town:
    kings_rd = town.Street("kings-road", "wide", q(32), q(-104), q(44), q(0))
    short_st = town.Street("short-street", "lane", q(44), q(-48), q(76), q(-40))
    market_sq = town.Street("market-square", "square", q(76), q(-64), q(124), q(-40))
    crafts_al = town.Street("craftsmens-alley", "narrow", q(84), q(-40), q(92), q(-16))
    guild_st = town.Street("guild-street", "lane", q(44), q(-104), q(132), q(-96))
    narrow_al = town.Street("narrow-alley", "narrow", q(84), q(-96), q(92), q(-64))
    wall_st = town.Street("wall-street", "lane", q(128), q(-96), q(136), q(-16))
    streets = (kings_rd, short_st, market_sq, crafts_al, guild_st, narrow_al, wall_st)

    walls = [
        _place_at(town._house("fornost-south-gate", _south_gatehouse(), "kings-road", "playable", "none", "big",
                              variation=Variation(1, 0.0)), 14, 2),
        _place_at(town._house("south-wall-east", _curtain_wall("south-wall-east", 76, 8, "north", tower_end=True, axis="x"),
                              "wall-street", "playable", "none", "big", variation=Variation(2, 0.0)), 64, 2),
        _place_at(town._house("east-wall", _curtain_wall("east-wall", 104, 8, "west", tower_start=True, axis="z"),
                              "wall-street", "playable", "none", "big", variation=Variation(3, 0.0)), 142, -104),
        _place_at(town._house("north-wall", _curtain_wall("north-wall", 124, 8, "south", tower_start=True, axis="x"),
                              "guild-street", "playable", "none", "big", variation=Variation(4, 0.0)), 14, -122),
    ]

    kings_west = _lay_z([
        town._house("slum-w1", _stone_house("slum-w1", "King's Road tall narrow stone house (3910)", 16, 10, 3, "east",
                    "flat", old=True), "kings-road", "playable", "none", "tall", variation=Variation(10, 0.0)),
        town._house("slum-w2", _stone_house("slum-w2", "King's Road thatched narrow stone house (3910)", 16, 10, 2, "east",
                    "thatch", old=True), "kings-road", "playable", "none", "small", variation=Variation(11, 0.0)),
    ], q(32), q(-98), face="east") + [
        _place_at(town._house("palisade-guard-cabin", _guard_cabin(), "kings-road", "playable", "plinth", "small",
                              variation=Variation(12, 0.0)), 16, -60),
        _place_at(town._house("rangers-hall-fornost", _stone_house("rangers-hall-fornost", "Rangers' House on King's Road (3929)",
                              16, 14, 2, "east", "flat"), "kings-road", "playable", "none", "small",
                              variation=Variation(13, 0.0)), 16, -38),
    ]

    kings_east = [
        _place_at(town._house("slum-e1", _stone_house("slum-e1", "King's Road 3-storey stone house (3909)", 16, 10, 3, "west",
                              "thatch", old=True), "kings-road", "playable", "none", "tall", variation=Variation(14, 0.0)), 44, -76),
        _place_at(town._house("fornost-baths", _stone_house("fornost-baths", "Thermal Baths (3914-3915): regal stone building north of Short Street",
                              24, 16, 2, "south", "flat", windows="multipane"), "short-street", "playable", "none", "big",
                              variation=Variation(15, 0.0)), 48, -64),
        _place_at(town._house("gorduns-barn", _gorduns_barn(), "kings-road", "playable", "plinth", "big",
                              variation=Variation(16, 0.0)), 44, -36),
    ]

    market_north, mn_front = town._lay("market-north", [
        town._house("fornost-council", _stone_house("fornost-council", "Council Hall (3884)", 16, 16, 3, "south", "flat",
                    windows="multipane"), "market-square", "playable", "none", "big", variation=Variation(17, 0.0)),
        town._house("fornost-post", _stone_house("fornost-post", "Post Office (3883)", 12, 16, 2, "south", "thatch",
                    shop=True), "market-square", "playable", "none", "small", variation=Variation(18, 0.0)),
        town._house("fornost-bakery", _stone_house("fornost-bakery", "Fornost Bakery (3882)", 12, 16, 2, "south", "flat",
                    shop=True, chimney=(q(6), q(4))), "market-square", "playable", "none", "small", variation=Variation(19, 0.0)),
    ], market_sq, 82)

    market_south = [
        _place_at(town._house("crown-of-arnor", _crown_inn(), "market-square", "playable", "none", "big",
                              variation=Variation(20, 0.0)), 92, -40),
    ]

    crafts_west = _lay_z([
        town._house("crafts-w1", _stone_house("crafts-w1", "Craftsmen's Alley 3-storey stone shop-house (3921)", 16, 10, 3, "east",
                    "flat", shop=True), "craftsmens-alley", "playable", "none", "tall", variation=Variation(21, 0.0)),
        town._house("crafts-w2", _stone_house("crafts-w2", "Craftsmen's Alley 2-storey thatched shop-house (3921)", 16, 10, 2, "east",
                    "thatch", shop=True), "craftsmens-alley", "playable", "none", "small", variation=Variation(22, 0.0)),
    ], q(84), q(-40), face="east")

    crafts_east = _lay_z([
        town._house("fornost-armoury", _stone_house("fornost-armoury", "Fornost Armoury (3887)", 16, 10, 2, "west",
                    "flat", shop=True), "craftsmens-alley", "playable", "none", "small", variation=Variation(24, 0.0)),
        town._house("fornost-smithy", _stone_house("fornost-smithy", "Fornost Smithy (3888): stone forge with smoking chimney",
                    16, 10, 2, "west", "thatch", shop=True, chimney=(q(10), q(5))), "craftsmens-alley", "playable", "none", "small",
                    variation=Variation(25, 0.0)),
    ], q(92), q(-24), face="west")

    wall_st_houses = _lay_z([
        town._house("wall-st-1", _stone_house("wall-st-1", "Wall Street stone house with painted shutters (3878)", 16, 10, 3, "east",
                    "flat", windows="shuttered"), "wall-street", "playable", "none", "tall", variation=Variation(26, 0.0)),
        town._house("wall-st-2", _stone_house("wall-st-2", "Wall Street thatched stone house (3879)", 16, 10, 2, "east",
                    "thatch", windows="shuttered"), "wall-street", "playable", "none", "small", variation=Variation(27, 0.0)),
    ], q(128), q(-24), face="east")

    garrison_block = [
        _place_at(town._house("fornost-garrison", _garrison(), "craftsmens-alley", "playable", "none", "big",
                              variation=Variation(28, 0.0)), 58, -16),
    ]

    guild_houses = [
        _place_at(town._house("fornost-library", _library(), "guild-street", "playable", "none", "big",
                              variation=Variation(29, 0.0)), 48, -96),
        _place_at(town._house("guild-stone-1", _stone_house("guild-stone-1", "Guild Street tall stone house (3897)", 14, 14, 3, "north",
                              "flat", windows="multipane"), "guild-street", "playable", "none", "tall",
                              variation=Variation(30, 0.0)), 96, -96),
        _place_at(town._house("guild-stone-2", _stone_house("guild-stone-2", "Guild Street thatched stone house (3897)", 14, 14, 2, "north",
                              "thatch", windows="shuttered"), "guild-street", "playable", "none", "small",
                              variation=Variation(31, 0.0)), 110, -96),
    ]

    all_houses = (
        walls + kings_west + kings_east + market_north + market_south
        + crafts_west + crafts_east + wall_st_houses + garrison_block + guild_houses
    )
    settled = tuple(town._abut(all_houses, streets))
    return town.Town(streets, settled, (), (), (q(0), q(0), q(0), q(0)), {}, (mn_front,), ())
