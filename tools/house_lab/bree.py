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


def _prancing_pony() -> plan.Fixture:
    rooms = (
        room("pony-front", 32, 16, 48, 32),
        room("pony-lounge", 16, 16, 32, 32),
        room("pony-game", 0, 16, 16, 32),
        room("pony-foyer", 32, 0, 48, 16),
        room("pony-common", 16, 0, 32, 16),
        room("pony-up1-w", 0, 16, 48, 32, 1, decorative=True),
        room("pony-up1-n", 16, 0, 48, 16, 1, decorative=True),
        room("pony-up2-w", 0, 16, 48, 32, 2, decorative=True),
        room("pony-up2-n", 16, 0, 48, 16, 2, decorative=True),
    )
    shared = (
        Shared("pony-front", "pony-lounge", "open"),
        Shared("pony-lounge", "pony-game", "door", q(24), source="way:game"),
        Shared("pony-front", "pony-foyer", "open"),
        Shared("pony-foyer", "pony-common", "open"),
        Shared("pony-lounge", "pony-common", "partition"),
    )
    openings = (
        _w("pony-front", "south", 40, "door", source="way:pony-square"),
        _w("pony-lounge", "south", 24, source="window:lounge"),
        _w("pony-game", "south", 8, source="window:game"),
        _w("pony-front", "east", 24, source="window:stable-view"),
        _w("pony-game", "north", 8, source="window:hill-view"),
        _w("pony-up1-w", "south", 8, source="window:up1-1"),
        _w("pony-up1-w", "south", 24, source="window:up1-2"),
        _w("pony-up1-w", "south", 40, source="window:up1-3"),
        _w("pony-up1-w", "west", 24, source="window:up1-w"),
        _w("pony-up1-n", "north", 24, source="window:up1-n1"),
        _w("pony-up1-n", "north", 40, source="window:up1-n2"),
        _w("pony-up1-n", "east", 8, source="window:up1-e"),
        _w("pony-up2-w", "south", 8, source="window:up2-1"),
        _w("pony-up2-w", "south", 24, source="window:up2-2"),
        _w("pony-up2-w", "south", 40, source="window:up2-3"),
        _w("pony-up2-w", "west", 24, source="window:up2-w"),
        _w("pony-up2-n", "north", 24, source="window:up2-n1"),
        _w("pony-up2-n", "north", 40, source="window:up2-n2"),
    )
    return _fix(
        "prancing-pony",
        "The Prancing Pony Inn (117079-117612): 3-storey pale-blue timber inn under golden thatch",
        rooms, shared, openings, (48, 32), roof="x",
        chimney=(q(24), q(8)),
        look=Look(pitch=54.0, covering="thatch"),
        ridge="along",
        dormers=2,
        face=Face(pattern="wilder_mann", infill="plank", paint="pale_blue", windows="shuttered"),
    )


def _towering_stable() -> plan.Fixture:
    rooms = (
        room("stable-hall", 0, 0, 16, 16, 0),
        room("stable-loft1", 0, 0, 16, 16, 1, decorative=True),
        room("stable-loft2", 0, 0, 16, 16, 2, decorative=True),
    )
    openings = (
        _w("stable-hall", "south", 8, "door", span="4.4", source="way:cobble-st"),
        _w("stable-hall", "east", 8, source="window:stable-e"),
        _w("stable-loft1", "south", 8, source="window:stable-l1"),
        _w("stable-loft2", "south", 8, source="window:stable-l2"),
    )
    return _fix(
        "towering-stable",
        "Towering Stable (117613): equally tall as the Pony with a wide south gate onto Cobble Street",
        rooms, (), openings, (16, 16), roof="x",
        look=Look(covering="shingle"),
        face=Face(pattern="posts", infill="plank", paint="dark_brown", windows="plain"),
    )


def _harrys_manor() -> plan.Fixture:
    rooms = (room("harry-g", 0, 0, 14, 10), room("harry-u", 0, 0, 14, 10, 1, decorative=True))
    openings = (
        _w("harry-g", "south", 4, "door", source="way:west-gate"),
        _w("harry-g", "south", 10, source="window:harry-g"),
        _w("harry-u", "south", 4, source="window:harry-u1"),
        _w("harry-u", "south", 10, source="window:harry-u2"),
    )
    return _fix(
        "harrys-manor",
        "Harry's Manor (117691): tall black-plank gatekeeper's house with mono-pitch roof sloping north",
        rooms, (), openings, (14, 10), roof="x", roof_form="mono", roof_high="south",
        look=Look(pitch=20.0, covering="shingle"),
        ridge="along",
        face=Face(pattern="boards", infill="plank", paint="black", windows="shuttered"),
    )


def _small_green_house() -> plan.Fixture:
    rooms = (room("green-g", 0, 0, 16, 16),)
    openings = (
        _w("green-g", "south", 5, "door", source="way:old-east-road"),
        _w("green-g", "south", 11, source="window:green-e"),
    )
    return _fix(
        "small-green-house",
        "Small Green House (117690): bright green plank front dug back into Bree-hill",
        rooms, (), openings, (16, 16), roof="x",
        chimney=(q(8), q(4)),
        look=Look(covering="thatch"),
        face=Face(pattern="boards", infill="plank", paint="green", windows="shuttered"),
    )


def _white_timber_house() -> plan.Fixture:
    rooms = (room("wth-g", 0, 0, 16, 16),)
    openings = (
        _w("wth-g", "east", 8, "door", source="way:mill-road"),
        _w("wth-g", "south", 8, source="window:wth-s"),
        _w("wth-g", "west", 8, source="window:wth-w"),
    )
    return _fix(
        "white-timber-house",
        "White Timber House (117705): square cube with white double crosses over dark brown planks",
        rooms, (), openings, (16, 16), roof="z",
        chimney=(q(8), q(3)),
        look=Look(covering="shingle"),
        roof_ends="hip",
        face=Face(pattern="cross", infill="plank", paint="dark_brown", frame_paint="white", windows="plain"),
    )


def _tanner_workshop() -> plan.Fixture:
    rooms = (room("tanner-g", 0, 0, 16, 16),)
    openings = (
        _w("tanner-g", "west", 8, "door", source="way:mill-road"),
        _w("tanner-g", "south", 8, source="window:tanner-s"),
    )
    return _fix(
        "tanner-workshop",
        "Tanner's Workshop (117704): broad timber hall on Mill Road",
        rooms, (), openings, (16, 16), roof="z",
        look=Look(covering="shingle"),
        face=Face(pattern="posts", infill="plank", paint="weathered", windows="shuttered"),
    )


def _woodworker_cabin(key: str) -> plan.Fixture:
    rooms = (room(f"{key}-g", 0, 0, 16, 10),)
    openings = (
        _w(f"{key}-g", "west", 5, "door", source="way:mill-road"),
        _w(f"{key}-g", "south", 8, source="window:cabin-s"),
    )
    return _fix(
        key,
        "Woodworkers' Cabin (117619): equal small timber cabin on Mill Road",
        rooms, (), openings, (16, 10), roof="x",
        chimney=(q(8), q(3)),
        look=Look(covering="shingle"),
        face=Face(pattern="boards", infill="plank", paint="dark_brown", windows="plain"),
    )


def _bakery() -> plan.Fixture:
    rooms = (room("bakery-g", 0, 0, 16, 16, 0), room("bakery-u", 0, 0, 16, 16, 1, decorative=True))
    openings = (
        _w("bakery-g", "east", 8, "door", source="way:trade-road"),
        _w("bakery-g", "south", 8, source="window:bakery-counter"),
        _w("bakery-u", "east", 8, source="window:bakery-u"),
    )
    return _fix(
        "brightly-lit-bakery",
        "Brightly Lit Bakery (117658): tall wide workshop hall with furnaces and chimney",
        rooms, (), openings, (16, 16), roof="z",
        chimney=(q(8), q(4)),
        look=Look(covering="thatch"),
        face=Face(pattern="posts", infill="plaster", paint="warm_cream", windows="shuttered"),
    )


def _fletcher() -> plan.Fixture:
    rooms = (room("fletcher-g", 0, 0, 16, 12, 0), room("fletcher-u", 0, 0, 16, 12, 1, decorative=True))
    openings = (
        _w("fletcher-g", "east", 6, "door", source="way:trade-road"),
        _w("fletcher-g", "west", 6, source="window:fletcher-w"),
        _w("fletcher-u", "east", 6, source="window:fletcher-u"),
    )
    return _fix(
        "fletcher-workshop",
        "Fletcher's Workshop (117654): long narrow interior rising almost two storeys tall",
        rooms, (), openings, (16, 12), roof="x",
        look=Look(covering="shingle"),
        face=Face(pattern="posts", infill="plank", paint="ochre", windows="plain"),
    )


def _forge() -> plan.Fixture:
    rooms = (room("forge-g", 0, 0, 16, 16, 0), room("forge-u", 0, 0, 16, 16, 1, decorative=True))
    openings = (
        _w("forge-g", "east", 8, "door", span="4.4", source="way:trade-road"),
        _w("forge-u", "east", 8, source="window:forge-u"),
    )
    return _fix(
        "bree-forge",
        "Forge and Weapon Shop (117653): high-ceilinged sooty red-brick hall with stone furnaces",
        rooms, (), openings, (16, 16), roof="z",
        chimney=(q(6), q(8)),
        look=Look(covering="shingle"),
        face=Face(pattern="plain", infill="red_brick", windows="plain"),
    )


def _bazaar() -> plan.Fixture:
    rooms = (room("bazaar-g", 0, 0, 16, 16), room("bazaar-u", 0, 0, 16, 16, 1, decorative=True))
    openings = (
        _w("bazaar-g", "west", 8, "door", source="way:trade-road"),
        _w("bazaar-u", "west", 8, source="window:bazaar-u"),
    )
    return _fix(
        "bree-bazaar",
        "Bazaar (117657): painted trade-street town house",
        rooms, (), openings, (16, 16), roof="z",
        look=Look(covering="thatch"),
        face=Face(pattern="braces", infill="plaster", paint="ochre", windows="shuttered"),
    )


def _rope_carver() -> plan.Fixture:
    rooms = (room("rope-g", 0, 0, 16, 16), room("rope-u", 0, 0, 16, 16, 1, decorative=True))
    openings = (
        _w("rope-g", "west", 8, "door", source="way:trade-road"),
        _w("rope-u", "west", 8, source="window:rope-u"),
    )
    return _fix(
        "rope-carver",
        "Rope Carver's Store (117655): bright blue painted shop on Old East Road",
        rooms, (), openings, (16, 16), roof="z",
        look=Look(covering="thatch"),
        face=Face(pattern="posts", infill="plank", paint="bright_blue", windows="shuttered"),
    )


def _armour_shop() -> plan.Fixture:
    rooms = (room("armour-g", 0, 0, 16, 16),)
    openings = (
        _w("armour-g", "west", 8, "door", source="way:trade-road"),
        _w("armour-g", "south", 8, source="window:armour-s"),
    )
    return _fix(
        "armour-shop",
        "Armour Shop (117650): large timber workshop on Metalworker's Bend",
        rooms, (), openings, (16, 16), roof="x",
        look=Look(covering="shingle"),
        face=Face(pattern="posts", infill="clay", paint="warm_cream", windows="plain"),
    )


def _bill_ferny() -> plan.Fixture:
    rooms = (room("ferny-g", 0, 0, 16, 16),)
    openings = (
        _w("ferny-g", "north", 5, "door", source="way:east-road"),
        _w("ferny-g", "north", 11, source="window:ferny-n"),
    )
    return _fix(
        "bill-ferny",
        "Bill Ferny's House (117649): grimy unpainted dark wood standing out in eastern Bree",
        rooms, (), openings, (16, 16), roof="x",
        look=Look(covering="thatch"),
        old=True,
        face=Face(pattern="boards", infill="plank", paint="grime", windows="shuttered"),
    )


def _dainty_home() -> plan.Fixture:
    rooms = (room("dainty-g", 0, 0, 14, 10),)
    openings = (
        _w("dainty-g", "north", 4, "door", source="way:old-east-road"),
        _w("dainty-g", "north", 10, source="window:dainty-ne"),
    )
    return _fix(
        "dainty-home",
        "Dainty Home (117660): sloping roof and wide windows near the Pony",
        rooms, (), openings, (14, 10), roof="x", roof_form="mono", roof_high="north",
        look=Look(pitch=20.0, covering="shingle"),
        ridge="along",
        face=Face(pattern="posts", infill="plaster", paint="cream", windows="multipane"),
    )


def _rangers_retreat() -> plan.Fixture:
    rooms = (room("ranger-g", 0, 0, 16, 16),)
    openings = (
        _w("ranger-g", "north", 8, "door", source="way:old-east-road"),
        _w("ranger-g", "east", 8, source="window:ranger-e"),
    )
    return _fix(
        "rangers-retreat",
        "Ranger's Retreat (117662): wooden house south of Old East Road",
        rooms, (), openings, (16, 16), roof="x",
        look=Look(covering="thatch"),
        face=Face(pattern="braces", infill="plank", paint="dark_brown", windows="shuttered"),
    )


def _freebooters() -> plan.Fixture:
    rooms = (room("frb-g", 0, 0, 16, 16), room("frb-u", 0, 0, 16, 16, 1, decorative=True))
    openings = (
        _w("frb-g", "west", 8, "door", source="way:mason-road"),
        _w("frb-g", "north", 8, source="window:frb-n"),
        _w("frb-u", "west", 8, source="window:frb-uw"),
        _w("frb-u", "north", 8, source="window:frb-un"),
    )
    return _fix(
        "freebooters-society",
        "Freebooters' Society (117683): tall dark corner house with windows nailed shut",
        rooms, (), openings, (16, 16), roof="z",
        look=Look(covering="thatch"),
        old=True,
        face=Face(pattern="posts", infill="plank", paint="grime", frame_paint="dark_timber", windows="boarded"),
    )


def _planning_office() -> plan.Fixture:
    rooms = (room("plan-g", 0, 0, 16, 16),)
    openings = (
        _w("plan-g", "east", 8, "door", source="way:mason-road"),
        _w("plan-g", "west", 8, source="window:dock-view"),
        _w("plan-g", "south", 8, source="window:plan-s"),
    )
    return _fix(
        "planning-office",
        "Bree Official Planning Office (117682): brightly yellow planks with windows on three sides",
        rooms, (), openings, (16, 16), roof="z",
        look=Look(covering="shingle"),
        face=Face(pattern="posts", infill="plank", paint="yellow", windows="multipane"),
    )


def _shaded_stone() -> plan.Fixture:
    rooms = (room("shaded-g", 0, 0, 16, 16),)
    high_window = plan.P.Opening(q("0.85"), q("2.72"), q("3.65"))
    openings = (
        _w("shaded-g", "east", 8, "door", source="way:mason-road"),
        *(Opening("shaded-g", side, q(at), "window", q(4), f"window:shaded-{side}-{at}", opening=high_window)
          for side in ("east", "west") for at in ("3.3", "12.7")),
    )
    return _fix(
        "shaded-stone",
        "Shaded Stone Building (117681): grey stone walls on Mason Road",
        rooms, (), openings, (16, 16), roof="z",
        look=Look(covering="shingle"),
        face=Face(pattern="plain", infill="stone", windows="plain"),
    )


def _clints_house() -> plan.Fixture:
    rooms = (room("clint-g", 0, 0, 16, 12),)
    openings = (
        _w("clint-g", "east", 6, "door", source="way:mason-road"),
        _w("clint-g", "south", 8, source="window:clint-s"),
    )
    return _fix(
        "clints-house",
        "Clint's Small House (117684): rough weathered pine boards on Mason Road",
        rooms, (), openings, (16, 12), roof="x",
        chimney=(q(6), q(6)),
        look=Look(covering="thatch"),
        old=True,
        face=Face(pattern="boards", infill="plank", paint="weathered", windows="shuttered"),
    )


def _mayors_house() -> plan.Fixture:
    rooms = (room("mayor-g", 0, 0, 16, 16, 0), room("mayor-u", 0, 0, 16, 16, 1, decorative=True))
    openings = (
        _w("mayor-g", "east", 5, "door", source="way:hill-road"),
        _w("mayor-g", "east", 11, source="window:mayor-e2"),
        _w("mayor-u", "east", 5, source="window:mayor-u1"),
        _w("mayor-u", "east", 11, source="window:mayor-u2"),
    )
    return _fix(
        "mayors-house",
        "Mayor's House (117701): tall ochre plank house on Hill Road with ornamented windows",
        rooms, (), openings, (16, 16), roof="z",
        look=Look(covering="thatch"),
        face=Face(pattern="boards", infill="plank", paint="ochre", windows="multipane"),
    )


def _barracks() -> plan.Fixture:
    rooms = (room("barracks-g", 0, 0, 16, 16),)
    openings = (
        _w("barracks-g", "east", 8, "door", source="way:hill-road"),
    )
    return _fix(
        "bree-barracks",
        "Bree Barracks (117699): stacked stone guard building on Bree-hill",
        rooms, (), openings, (16, 16), roof="z",
        look=Look(covering="shingle"),
        face=Face(pattern="plain", infill="stone", windows="plain"),
    )


def _westhill_house(key: str, about: str, storeys: int, infill: str, paint: str, pattern: str, windows: str) -> plan.Fixture:
    rooms = tuple(room(f"{key}-{i}", 0, 0, 16, 16, i, decorative=i > 0) for i in range(storeys))
    openings = [_w(f"{key}-0", "south", 5, "door", source="way:westhill")]
    for i in range(storeys):
        openings.append(_w(f"{key}-{i}", "south", 11, source=f"window:{key}-{i}e"))
        openings.append(_w(f"{key}-{i}", "north", 8, source=f"window:{key}-{i}n"))
        if i > 0:
            openings.append(_w(f"{key}-{i}", "south", 5, source=f"window:{key}-{i}m"))
            openings.append(_w(f"{key}-{i}", "west", 8, source=f"window:{key}-{i}w"))
    return _fix(
        key, about, rooms, (), tuple(openings), (16, 16), roof="x",
        look=Look(covering="thatch"),
        face=Face(pattern=pattern, infill=infill, paint=paint, windows=windows),
    )


def _east_gate_tower() -> plan.Fixture:
    rooms = (
        room("egt-0", 0, 0, 16, 16, 0),
        room("egt-1", 0, 0, 16, 16, 1, decorative=True),
        room("egt-2", 0, 0, 16, 16, 2, decorative=True),
    )
    openings = (
        _w("egt-0", "west", 8, "door", source="way:cobble-st"),
        _w("egt-1", "north", 8, source="window:egt-1n"),
        _w("egt-2", "north", 8, source="window:egt-2n"),
    )
    return _fix(
        "east-gate-tower",
        "East Gate Tower (117644-117647): stacked stone tower beside the East Gate",
        rooms, (), openings, (16, 16), roof="x", roof_form="flat",
        look=Look(covering="slab"),
        family="castle",
    )


def _narrow_side_house(key: str, width: str, storeys: int, exit_side: str, covering: str, face: Face,
                       pitch: float = 0.0, roof_ends: str = "") -> plan.Fixture:
    w = q(width)
    rooms = tuple(room(f"{key}-{i}", 0, 0, 16, w, i, decorative=i > 0) for i in range(storeys))
    door_w = P.PARTS[P.KITS[P.NARROW_FAMILY].apertures["door"][0]].length
    win_w = P.PARTS[P.KITS[P.NARROW_FAMILY].apertures["window"][0]].length
    mid = w / 2
    openings = [_w(f"{key}-0", exit_side, mid, "door", span=door_w, source=f"way:{exit_side}")]
    for i in range(1, storeys):
        openings.append(_w(f"{key}-{i}", exit_side, mid, span=win_w, source=f"window:{key}-{i}"))
    return _fix(
        key, f"narrow Bree trade house ({width} m front) facing {exit_side}",
        rooms, (), tuple(openings), (16, w), roof="x",
        look=Look(pitch=pitch, covering=covering),
        roof_ends=roof_ends,
        family=P.NARROW_FAMILY,
        face=face,
    )


_BREE_ROW_FACES = (
    Face("wilder_mann", "plaster", "warm_cream", windows="bay"),
    Face("andreaskreuz_sill", "plank", "weathered", windows="multipane"),
    Face("kopfband", "plaster", "ochre", windows="shuttered"),
    Face("raute", "plank", "pale_blue", windows="multipane"),
    Face("baluster_sill", "plaster", "sage", windows="shuttered"),
    Face("k_brace", "clay", "terracotta", windows="bay"),
    Face("close_stud", "plaster", "cream", windows="multipane"),
    Face("strebe", "plaster", "warm_cream", windows="shuttered"),
    Face("double_rail", "plank", "yellow", windows="multipane"),
    Face("fussband", "plaster", "ochre", windows="shuttered"),
    Face("herringbone", "plaster", "sage", windows="bay"),
    Face("square_grid", "plank", "pale_blue", windows="shuttered"),
)
_BREE_ROW_PITCHES = (46.0, 58.0, 50.0, 60.0, 44.0, 54.0, 52.0, 56.0, 48.0, 60.0, 46.0, 54.0)


def _dress_bree_row(houses: list[town.House], offset: int) -> list[town.House]:
    out = []
    for idx, h in enumerate(houses):
        slot = (idx + offset) % len(_BREE_ROW_FACES)
        pitch = _BREE_ROW_PITCHES[slot]
        cov = h.fixture.look.covering or "thatch"
        lo, hi = P.pitch_range(h.fixture.roof_form, cov) or (44.0, 58.0)
        clamped = max(lo, min(hi, pitch))
        fix = replace(h.fixture, look=replace(h.fixture.look, pitch=clamped), face=_BREE_ROW_FACES[slot])
        out.append(replace(h, fixture=fix))
    return out


def _lay_z(houses: list[town.House], x_at: Fraction, z_start: Fraction, face: str) -> list[town.House]:
    out, cursor = [], z_start
    for h in houses:
        x = x_at - h.footprint[0] if face == "east" else x_at
        out.append(replace(h, at=(x, cursor)))
        cursor += h.footprint[1]
    return out


def build_bree() -> town.Town:
    old_east = town.Street("old-east-road", "wide", q(0), q(0), q(108), q(8))
    pony_sq = town.Street("pony-square", "square", q(108), q(0), q(148), q(16))
    cobble = town.Street("cobble-street", "lane", q(148), q(0), q(204), q(8))
    mill_rd = town.Street("mill-road", "lane", q(180), q(-56), q(188), q(0))
    trade_rd = town.Street("trade-road", "narrow", q(116), q(16), q(122), q(88))
    east_rd = town.Street("east-road", "lane", q(122), q(80), q(188), q(88))
    mason_rd = town.Street("mason-road", "lane", q(56), q(8), q(64), q(72))
    alley = town.Street("narrow-alley", "alley", q(64), q(40), q(100), q(44))
    hill_rd = town.Street("hill-road", "narrow", q(64), q(-54), q(70), q(0))
    westhill = town.Street("westhill-way", "lane", q(44), q(-60), q(100), q(-54))
    streets = (old_east, pony_sq, cobble, mill_rd, trade_rd, east_rd, mason_rd, alley, hill_rd, westhill)

    west_plots, west_split = town.split_frontage("west-row", old_east, exit="south", seed=1)
    west_north, west_front = town._lay("old-east-north", [
        town._house("harrys-manor", _harrys_manor(), "old-east-road", "playable", "plinth", "tall"),
        town._house("small-green-house", _small_green_house(), "old-east-road", "playable", "plinth", "small"),
    ] + _dress_bree_row(west_plots, 0), old_east, 4)

    pony_north, pony_front = town._lay("pony-north", [
        town._house("prancing-pony", _prancing_pony(), "pony-square", "playable", "third", "big",
                    variation=Variation(2, town.IRREGULAR)),
    ], pony_sq, 100)

    cobble_north, cobble_front = town._lay("cobble-north", [
        town._house("towering-stable", _towering_stable(), "cobble-street", "playable", "plinth", "big",
                    variation=Variation(3, 0.0)),
    ], cobble, 152)

    old_east_south, oes_front = town._lay("old-east-south", [
        town._house("rangers-retreat", _rangers_retreat(), "old-east-road", "playable", "plinth", "small"),
        town._house("dainty-home", _dainty_home(), "old-east-road", "playable", "plinth", "small",
                    variation=Variation(4, 0.0)),
    ], old_east, 64, face="south")

    trade_west = _lay_z([
        town._house("brightly-lit-bakery", _bakery(), "trade-road", "playable", "plinth", "big", variation=Variation(5, 0.0)),
        town._house("trade-w0", _narrow_side_house("trade-w0", "5.5", 2, "east", "thatch",
                    Face("kopfband", "plank", "pale_blue", windows="shuttered"), pitch=50.0), "trade-road", "playable", "third", "small"),
        town._house("trade-w1", _narrow_side_house("trade-w1", "5.0", 3, "east", "shingle",
                    Face("andreaskreuz_sill", "plaster", "warm_cream", windows="bay"), pitch=60.0), "trade-road", "playable", "storey", "small"),
        town._house("trade-w2", _narrow_side_house("trade-w2", "5.5", 2, "east", "thatch",
                    Face("wilder_mann", "clay", "ochre", windows="multipane"), pitch=52.0, roof_ends="half"), "trade-road", "playable", "half", "small"),
        town._house("fletcher-workshop", _fletcher(), "trade-road", "playable", "plinth", "big", variation=Variation(6, 0.0)),
        town._house("bree-forge", _forge(), "trade-road", "playable", "none", "big", variation=Variation(7, 0.0)),
    ], q(116), q(16), face="east")

    trade_east = _lay_z([
        town._house("bree-bazaar", _bazaar(), "trade-road", "playable", "third", "small"),
        town._house("trade-e0", _narrow_side_house("trade-e0", "5.0", 2, "west", "thatch",
                    Face("baluster_sill", "plank", "yellow", windows="shuttered"), pitch=58.0), "trade-road", "playable", "third", "small"),
        town._house("trade-e1", _narrow_side_house("trade-e1", "6.0", 2, "west", "shingle",
                    Face("raute", "plaster", "sage", windows="bay"), pitch=42.0), "trade-road", "playable", "storey", "small"),
        town._house("trade-e2", _narrow_side_house("trade-e2", "5.0", 3, "west", "thatch",
                    Face("k_brace", "plank", "green", windows="multipane"), pitch=56.0), "trade-road", "playable", "half", "small"),
        town._house("rope-carver", _rope_carver(), "trade-road", "playable", "plinth", "small"),
        town._house("armour-shop", _armour_shop(), "trade-road", "playable", "plinth", "big"),
    ], q(122), q(16), face="west")

    east_plots_a, east_split_a = town.split_frontage("cramped-a", east_rd, exit="south", seed=2)
    east_plots_b, east_split_b = town.split_frontage("cramped-b", east_rd, exit="south", seed=3)
    east_north, east_front = town._lay("east-road-north", _dress_bree_row(east_plots_a, 2) + _dress_bree_row(east_plots_b, 4), east_rd, 144)

    east_south, east_s_front = town._lay("east-road-south", [
        town._house("bill-ferny", _bill_ferny(), "east-road", "playable", "none", "small", variation=Variation(8, 0.0)),
    ], east_rd, 144, face="south")

    alley_plots, alley_split = town.split_frontage("alley-row", alley, exit="south", seed=4)
    alley_north, alley_front = town._lay("alley-north", _dress_bree_row(alley_plots, 1), alley, 66)

    mason_west = _lay_z([
        town._house("shaded-stone", _shaded_stone(), "mason-road", "playable", "none", "small", variation=Variation(9, 0.0)),
        town._house("planning-office", _planning_office(), "mason-road", "playable", "plinth", "small", variation=Variation(10, 0.0)),
        town._house("clints-house", _clints_house(), "mason-road", "playable", "none", "small", variation=Variation(11, 0.0)),
    ], q(56), q(12), face="east")

    mason_east = _lay_z([
        town._house("freebooters-society", _freebooters(), "mason-road", "playable", "third", "tall", variation=Variation(12, 0.0)),
    ], q(64), q(44), face="west")

    hill_west = _lay_z([
        town._house("bree-barracks", _barracks(), "hill-road", "playable", "none", "big", variation=Variation(13, 0.0)),
        town._house("mayors-house", replace(_mayors_house(), look=Look(pitch=56.0, covering="shingle"),
                    face=Face("double_rail", "plaster", "warm_cream", windows="multipane")), "hill-road", "playable", "half", "big", variation=Variation(14, 0.0)),
    ], q(64), q(-52), face="east")

    westhill_north, wh_front = town._lay("westhill-north", [
        town._house("westhill-rich", replace(_westhill_house("westhill-rich", "Rich Westhill House (117678): tall multi-paned windows",
                    2, "plaster", "cream", "andreaskreuz_sill", "bay"), look=Look(pitch=58.0, covering="shingle")), "westhill-way", "playable", "half", "tall"),
        town._house("westhill-red-brick", replace(_westhill_house("westhill-red-brick", "North Ridge Red Brick House (117721)",
                    2, "red_brick", "", "plain", "shuttered"), old=True, look=Look(pitch=50.0, covering="thatch")), "westhill-way", "playable", "third", "small"),
        town._house("westhill-mud-brick", replace(_westhill_house("westhill-mud-brick", "Westhill Tall Mud-Brick House (117726)",
                    2, "mud_brick", "", "plain", "shuttered"), old=True, look=Look(pitch=54.0, covering="thatch")), "westhill-way", "playable", "third", "tall"),
    ], westhill, 48)

    mill_west = _lay_z([
        town._house("white-timber-house", _white_timber_house(), "mill-road", "playable", "plinth", "small",
                    variation=Variation(15, 0.0)),
    ], q(180), q(-36), face="east")

    mill_east = _lay_z([
        town._house("cabin-1", _woodworker_cabin("cabin-1"), "mill-road", "playable", "none", "small", variation=Variation(16, 0.0)),
        town._house("cabin-2", _woodworker_cabin("cabin-2"), "mill-road", "playable", "none", "small", variation=Variation(16, 0.0)),
        town._house("tanner-workshop", _tanner_workshop(), "mill-road", "playable", "plinth", "big", variation=Variation(17, 0.0)),
    ], q(188), q(-54), face="west")

    east_gate = [
        replace(town._house("east-gate-tower", _east_gate_tower(), "cobble-street", "playable", "none", "tall",
                            variation=Variation(18, 0.0)), at=(q(188), q(8))),
    ]

    all_houses = (
        west_north + pony_north + cobble_north + old_east_south
        + trade_west + trade_east
        + east_north + east_south + alley_north
        + mason_west + mason_east
        + hill_west + westhill_north
        + mill_west + mill_east + east_gate
    )
    settled = tuple(town._abut(all_houses, streets))
    frontages = (west_front, pony_front, cobble_front, oes_front, east_front, east_s_front, alley_front, wh_front)
    splits = (west_split, east_split_a, east_split_b, alley_split)
    return town.Town(streets, settled, (), (), (q(0), q(0), q(0), q(0)), {}, frontages, splits)
