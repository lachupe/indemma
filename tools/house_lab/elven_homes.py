from __future__ import annotations

import dataclasses
import hashlib
from typing import NamedTuple

from bake.shared import vocab
from tools.house_lab import block_roof as B
from tools.house_lab.past_walls import NEAR, level_of, stands_over

PEOPLE = ("elven", "silvan")


class Home(NamedTuple):
    row: list
    look: str
    door: str
    open: bool
    lone: bool
    form: str = "street"
    rise: float = 0.0


def gables_of(form: str, door: str) -> tuple[str, ...]:
    along = B.ACROSS["z" if door in B.ACROSS["x"] else "x"]
    held = {"street": along, "front": (door, B.FACING[door]), "wing": (*along, door), "hipped": (door,)}[form]
    return tuple(side for side in B.SIDES if side in held)


def free(cover: B.Cover) -> bool:
    return not cover.ridge and not cover.gutters


def formed(covers: list[B.Cover], homes: dict[str, Home]) -> list[B.Cover]:
    return [dataclasses.replace(cover, gables=gables_of(homes[cover.cell.key].form, homes[cover.cell.key].door)) if cover.cell.key in homes and free(cover) else cover
            for cover in covers]


def profile_of(cover: B.Cover, homes: dict[str, Home], profile: B.Profile) -> B.Profile:
    home = homes.get(cover.cell.key)
    return dataclasses.replace(profile, rise=home.rise) if home and home.rise and free(cover) else profile


def corner_to(one: list, other: list) -> tuple[str, str] | tuple[()]:
    gaps = [other[i] + other[i + 2] / 2 - one[i] - one[i + 2] / 2 for i in (0, 1)]
    if any(abs(abs(gaps[i]) - (one[i + 2] + other[i + 2]) / 2) > NEAR for i in (0, 1)):
        return ()
    return "east" if gaps[0] > 0 else "west", "north" if gaps[1] > 0 else "south"


def clear_of_corners(rows: dict, cover: B.Cover, roofed: set[str], homes: dict[str, Home]) -> B.Cover:
    own, cut = cover.cell.key, set(cover.short)
    for other in roofed - {own}:
        level = abs(level_of(rows[other]) - level_of(rows[own])) < NEAR and (own in homes or other in homes)
        met = corner_to(rows[own], rows[other]) if level else ()
        if met and all(side in cover.over for side in met):
            cut |= {pair for pair in (met, met[::-1]) if pair[0] not in cover.gables}
    return dataclasses.replace(cover, short=tuple(sorted(cut)))


def near(one: list, other: list) -> bool:
    return all(abs(one[i] + one[i + 2] / 2 - other[i] - other[i + 2] / 2) < (one[i + 2] + other[i + 2]) / 2 + NEAR for i in (0, 1))


def with_forms(homes: dict[str, Home], stable: dict[str, str], said: dict) -> dict[str, Home]:
    def order(room: str, options: list) -> list:
        return sorted(options, key=lambda option: hashlib.sha256(f"{stable[room]}:{option}".encode()).digest())

    out: dict[str, Home] = {}
    for room in sorted(homes, key=lambda room: hashlib.sha256(stable[room].encode()).digest()):
        home = homes[room]
        beside = [other for other in out.values() if near(home.row, other.row)]

        def likeness(form: str, home: Home = home, beside: list[Home] = beside) -> int:
            return sum(2 * (other.form == form) + (gables_of(other.form, other.door) == gables_of(form, home.door)) for other in beside)

        form = min(order(room, said["forms"]), key=likeness)
        rise = min(order(room, said["rises"]), key=lambda rise: sum(other.rise == rise for other in beside))
        out[room] = home._replace(form=form, rise=rise)
    return out


def secret_front(ways: list[dict], front: dict) -> bool:
    return any(face.get("secret") for way in ways for face in way["faces"].values() if str(face["room"]) == str(front["room"]) and face.get("dir") == front["dir"])


def homes_in(world, frames: dict, place: str, ways: list[dict], stable: dict[str, str], said: dict) -> dict[str, Home]:
    street, found = frames[place]["rooms"], {}
    for name, frame in frames.items():
        front, space = frame.get("front") or {}, world.spaces.get(name) or {}
        room = str((space.get("front") or {}).get("to", "")) if space.get("legend_house") else ""
        built = (world.facts.get(name) or {}).get("lh") if room in frame["rooms"] and str(front.get("room", "")) in street else None
        if not built or built.get("culture") not in PEOPLE:
            continue
        inside, stand = frame["rooms"][room], space["front_fit"]
        corner = [at - size / 2.0 for at, size in zip(stand["at"], stand["size"], strict=True)]
        row = [*corner, *stand["size"], *street[str(front["room"])][4:6], 1.0, inside[7], "roofed", *inside[9:]]
        under_sky = inside[8] == "open" and (space.get("door_look") == "garden" or inside[9] not in vocab.terrain("town"))
        found[room] = Home(row, str((built.get("roof") or {}).get("elven_roof", "")), B.FACING[front["dir"]], under_sky, secret_front(ways, front))
    roofed = [row for row in street.values() if row and row[8] == "roofed"] + [home.row for home in found.values()]
    for room, home in found.items():
        over = any(level_of(home.row) - level_of(row) > NEAR and stands_over(row, home.row) for row in roofed)
        found[room] = home._replace(lone=home.lone or over)
    return with_forms(found, stable, said)
