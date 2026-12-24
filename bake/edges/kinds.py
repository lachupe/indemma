from __future__ import annotations

from bake.shared import vocab

CLOSED, OPEN, OPENING, DRAWN, VERTICAL, VOID = "closed", "open", "opening", "drawn", "vertical", "void"
FLIGHT = "a way up or down to the room beside"
UNDER = ("TUNNEL", "CAVERN")
LAND = ("FIELD", "BRUSH", "FOREST", "HILLS", "MOUNTAINS", "ROAD")


def kind_from(hand="", vertical=False, drawn=False, void=False, through=False, opening=False, exit=False, flight=False):
    if hand == "none":
        return OPEN, "hand layer: border off"
    if hand == "closed":
        return CLOSED, "hand layer: border stood"
    if vertical:
        return VERTICAL, "a way up or down"
    if drawn:
        return DRAWN, "a Portal's way in"
    if void:
        return VOID, "no destination"
    if through:
        return OPEN, "through-way (R2)"
    if opening:
        return OPENING, "door, named opening, doorway, ford or named enclosure"
    if exit:
        return OPEN, "exit with nothing on the line"
    if flight:
        return OPENING, FLIGHT
    return CLOSED, "no exit"


def group(terrain):
    if terrain in vocab.terrain("water"):
        return "water"
    if terrain == "UNDERWATER":
        return "underwater"
    if terrain in UNDER:
        return "under"
    if terrain == "INDOORS":
        return "indoors"
    if terrain == "CITY":
        return "city"
    return "land" if terrain in LAND else "other"


OF_ACCENT = {"hedge": "gate", "fence": "gateway", "wall": "stile", "rocks": "cleft", "lip": "cleft", "cairns": "cleft", "trees": "gap",
             "growth": "gap", "reeds": "ford", "city_wall": "stile", "palisade": "gateway"}


def crosses_water(here, there):
    water = vocab.terrain("water_and_under")
    return (here in water) != (there in water) or (here == "SHALLOW" and there == "SHALLOW")


def way_kind_of(barrier, water, door, portal=False, doorway=False):
    if portal:
        return "portal"
    if door in ("hidden", "door"):
        return door
    if doorway and barrier:
        return "arch"
    if water:
        return "open"
    return OF_ACCENT.get(barrier, "")
