"""What a form of data/house_kit/whole_forms.json may say, and the refusal of everything else."""
from __future__ import annotations

from collections.abc import Callable
from typing import NamedTuple

from bake.room_rules.side_records import plot_house
from tools.house_lab import mended_roof, split_boards
from tools.house_lab import parts as P
from tools.house_lab.whole_openings import SIDES

SOURCES = ("words", "ours", "drawn", "elsewhere")
UNSOURCED = ("key", "not_shown")
SHAPES = ("rectangular", "round", "narrow", "square", "broad", "tiny")
OPEN = "open"
KINDS = ("barn", "building", "cabin", "cottage", "farmhouse", "hideaway", "home", "house", "hut", "pigsty", "shack", "shed", "shelter", "shop", "stable", "tavern")
WALLS = ("log", *(infill for infill in P.INFILLS if infill))
HEX = frozenset("0123456789abcdef")


class NoPlan(ValueError):
    pass


class Asked(NamedTuple):
    count: int
    shape: str


def number(value: object) -> bool:
    return isinstance(value, (int, float)) and not isinstance(value, bool)


def whole(value: object) -> bool:
    return isinstance(value, int) and not isinstance(value, bool) and value >= 0


def colour(value: object) -> bool:
    return isinstance(value, str) and len(value) == 6 and set(value) <= HEX


def one_of(*allowed: str) -> tuple[Callable[[object], bool], str]:
    return lambda value: isinstance(value, str) and value in allowed, "one of " + ", ".join(word or '""' for word in allowed)


def by_side(held: Callable[[object], bool]) -> Callable[[object], bool]:
    return lambda value: isinstance(value, dict) and set(value) <= set(SIDES) and all(map(held, value.values()))


def text(value: object) -> bool:
    return isinstance(value, str) and bool(value)


def covers(value: object) -> bool:
    """One covering, or a main one and what it is mended with: one material or several, each named once, and with `on` the side whose slope has one section mended."""
    if not isinstance(value, dict):
        return isinstance(value, str) and value in P.COVERINGS
    if set(value) - {"on"} != {"main", "patch"} or ("on" in value and value["on"] not in SIDES) or value["main"] not in mended_roof.MAINS:
        return False
    mends = value["patch"] if isinstance(value["patch"], list) else [value["patch"]]
    return bool(mends) and all(isinstance(mend, str) and mend in mended_roof.MENDS and mend != value["main"] for mend in mends) and len(set(mends)) == len(mends)


SIDE = one_of(*SIDES)
COUNT = (whole, "a whole number from 0")
METRES = (lambda value: number(value) and value > 0, "a number above 0")
COLOUR = (colour, "six hexadecimal digits in lower case")
FIELDS: dict[str, tuple[Callable[[object], bool], str]] = {
    "kind": one_of(*KINDS),
    "size": one_of("tiny", "small", "plain", "large"),
    "state": one_of("kept", "old", "broken"),
    "wall_material": one_of(*WALLS),
    "wall_colour": COLOUR,
    "wall_logs": COLOUR,
    "wall_pattern": one_of(*P.FACE_PATTERNS, "logs", "patched", "squared"),
    "wall_corners": one_of("wall"),
    "splits": one_of(*split_boards.MANNERS),
    "lining_material": one_of(*WALLS, "carved_wood"),
    "lining_colour": COLOUR,
    "lining_logs": COLOUR,
    "tall": METRES,
    "body": (lambda value: isinstance(value, dict) and set(value) == set(SIDES) and all(number(line) and line > 0 for line in value.values()), "the metres from the middle to each of the four sides"),
    "roof_form": one_of(*P.ROOF_FORMS),
    "roof_cover": (covers, f"one of {', '.join(P.COVERINGS)}, or a main one of {', '.join(mended_roof.MAINS)} with a patch of {', '.join(mended_roof.MENDS)}"),
    "roof_pitch": METRES,
    "roof_overhang": METRES,
    "roof_verge": (lambda value: number(value) and 0 < value <= float(P.ROOF_STAND_IN.verge), f"the metres the roof hangs past a gable on the land, above 0 and at most {float(P.ROOF_STAND_IN.verge):g}"),
    "roof_ends": one_of(*P.ROOF_ENDS),
    "roof_high": SIDE,
    "roof_broken": (text, "the name of a broken roof"),
    "ceiling": one_of(OPEN),
    "gable_light": SIDE,
    "ridge": one_of("along the door", "through the door", "x", "z"),
    "roof_kept": one_of("elven_roof"),
    "crown_kept": one_of("fornost_crown"),
    "entrance": one_of("forked", "leafed"),
    "drapes": (lambda value: isinstance(value, dict) and set(value) == {"colours"} and isinstance(value["colours"], list) and bool(value["colours"]) and all(map(colour, value["colours"])), "the colours its pairs of drapes take in turn"),
    "door": one_of("house", "barn", "stable", "empty", "painted"),
    "sign": (lambda value: isinstance(value, dict) and set(value) == {"side", "emblem"} and value["side"] in SIDES and value["emblem"] in plot_house.table()["signs"], "a side and the emblem of a painted sign"),
    "trunks": (lambda value: isinstance(value, list) and len(value) > 1 and all(map(colour, value)) and len(set(value)) == len(value), "two or more tones, each six hexadecimal digits in lower case"),
    "trunk_tables": (lambda value: bool(value) and by_side(lambda count: whole(count) and count > 0)(value), "a whole number from 1 for each named side"),
    "mirror": SIDE,
    "puddle": (lambda value: isinstance(value, dict) and set(value) == {"at", "wide"} and isinstance(value["at"], list) and len(value["at"]) == 2 and all(map(number, value["at"])) and number(value["wide"]) and value["wide"] > 0, "a place `at` and how `wide` it is"),
    "trough": (lambda value: isinstance(value, dict) and set(value) == {"at", "long"} and isinstance(value["at"], list) and len(value["at"]) == 2 and all(map(number, value["at"])) and number(value["long"]) and value["long"] > 0, "a place `at` and how `long` it is"),
    "shutters": one_of("", *P.PAINTS),
    "hearth": SIDE,
    "chimney": SIDE,
    "shelves": SIDE,
    "work_bay": SIDE,
    "provisions": SIDE,
    "meat_rail": SIDE,
    "beams": COUNT,
    "dormers": COUNT,
    "window_limits": (by_side(whole), "a whole number from 0 for each named side"),
    "window_shape": one_of(*SHAPES),
    "view": (text, "the name of a view"),
    "plains": (lambda value: isinstance(value, bool), "true or false"),
    "bare_earth": (lambda value: isinstance(value, dict) and set(value) == {"door_depth", "around"}, "a door_depth and the patches around"),
}


def refused(room: str, field: str, value: object, why: str) -> NoPlan:
    return NoPlan(f"{room}: {field} is {value!r}: {why}")


def windows_checked(room: str, row: dict) -> None:
    asked = row["is"]
    if not isinstance(asked, dict):
        raise refused(room, "windows", asked, "it holds a count for each side")
    if "shape" in row and row["shape"] not in SHAPES:
        raise refused(room, "windows.shape", row["shape"], f"a window is {', '.join(SHAPES)}")
    for side, said in asked.items():
        if side not in SIDES:
            raise refused(room, f"windows.{side}", said, f"a house has the sides {', '.join(SIDES)}")
        if isinstance(said, dict):
            if strange := set(said) - {"count", "shape"}:
                raise refused(room, f"windows.{side}", said, f"no field is called {', '.join(sorted(strange))}")
            if said.get("shape", SHAPES[0]) not in SHAPES:
                raise refused(room, f"windows.{side}.shape", said["shape"], f"a window is {', '.join(SHAPES)}")
        count = said.get("count") if isinstance(said, dict) else said
        if not whole(count):
            raise refused(room, f"windows.{side}", count, "a count is a whole number from 0")


def quoted(words: object, said: str) -> bool:
    """The words stand in the room's own text, letter for letter."""
    return isinstance(words, str) and words in " ".join(said.split())


def checked(room: str, form: dict, text_of: Callable[[str], str] | None = None) -> None:
    """Refuses a form that says what no house can be built from, naming the room, the field and the value; with `text_of` also words that are no quote."""
    for field, row in form.items():
        if field in UNSOURCED:
            continue
        if field not in FIELDS and field != "windows":
            raise refused(room, field, row, "no field has this name")
        if not isinstance(row, dict) or "is" not in row:
            raise refused(room, field, row, "a field holds its value under `is`")
        if strange := set(row) - {"is", *SOURCES} - ({"shape"} if field == "windows" else set()):
            raise refused(room, field, row["is"], f"no part of a field is called {', '.join(sorted(strange))}")
        if field == "windows":
            windows_checked(room, row)
        elif not FIELDS[field][0](row["is"]):
            raise refused(room, field, row["is"], f"it has to be {FIELDS[field][1]}")
        if not any(row.get(source) for source in SOURCES):
            raise refused(room, field, row["is"], "it gives neither the words it rests on nor a reason")
    for skin in ("wall", "lining"):
        if f"{skin}_logs" in form and form.get(f"{skin}_material", {}).get("is") != "log":
            raise refused(room, f"{skin}_logs", form[f"{skin}_logs"]["is"], f"{skin}_material is no log")
    if "trunks" in form and ({form["wall_material"]["is"], form["lining_material"]["is"]} != {"log"} or "wall_logs" in form or "lining_logs" in form):
        raise refused(room, "trunks", form["trunks"]["is"], "only a wall of logs, within and without, stands as trunks, and their tones are its colours")
    if "trunk_tables" in form and "trunks" not in form:
        raise refused(room, "trunk_tables", form["trunk_tables"]["is"], "no trunk stands in the wall to cut them from")
    if "windows" in form and "window_shape" in form and ("shape" in form["windows"] or any(isinstance(said, dict) and "shape" in said for said in form["windows"]["is"].values())):
        raise refused(room, "window_shape", form["window_shape"]["is"], "windows already says the shape")
    if "chimney" in form and form["chimney"]["is"] == form.get("hearth", {}).get("is"):
        raise refused(room, "chimney", form["chimney"]["is"], "the hearth of this wall has its own")
    if isinstance(form.get("roof_cover", {}).get("is"), dict) and form.get("wall_pattern", {}).get("is") in ("patched", "squared"):
        raise refused(room, "roof_cover", form["roof_cover"]["is"], "the roof of the pasture front is cut for its own entrance and takes no patches")
    if "roof_verge" in form and form.get("roof_ends", {}).get("is") != "gable":
        raise refused(room, "roof_verge", form["roof_verge"]["is"], "roof_ends is no gable")
    if "roof_kept" in form and (taken := next((field for field in ("roof_broken", "roof_verge", "roof_overhang", "ceiling", "gable_light", "chimney", "sign", "beams") if field in form), "")):
        raise refused(room, "roof_kept", form["roof_kept"]["is"], f"{taken} belongs to a roof of its own")
    if "crown_kept" in form and (taken := next((field for field in ("roof_kept", "roof_broken", "roof_verge", "roof_overhang", "ceiling", "gable_light", "hearth", "chimney", "sign", "beams") if field in form), "")):
        raise refused(room, "crown_kept", form["crown_kept"]["is"], f"{taken} belongs to a roof of its own")
    if "entrance" in form and form.get("door", {}).get("is") != "house":
        raise refused(room, "entrance", form["entrance"]["is"], "it is carved round a pair of leaves, and door is no house")
    if "splits" in form and (form["wall_material"]["is"], form["lining_material"]["is"]) != ("plank", "plank"):
        raise refused(room, "splits", form["splits"]["is"], "only a wall of boards, within and without, splits")
    if "splits" in form and (taken := next((field for field in ("hearth", "chimney", "shelves", "work_bay", "provisions", "meat_rail", "bare_earth") if field in form), "")):
        raise refused(room, "splits", form["splits"]["is"], f"{taken} needs a wall of full depth")
    if text_of is not None:
        words_checked(room, form, text_of)


def words_checked(room: str, form: dict, text_of: Callable[[str], str]) -> None:
    """Every quote of a form stands where it says: its own `words` in the room itself, those under `elsewhere` in the room named there."""
    for field, row in form.items():
        for said in row if field == "not_shown" else [row] if isinstance(row, dict) else []:
            quotes = [(room, said["words"])] if "words" in said else []
            if "elsewhere" in said:
                where = said["elsewhere"]
                if not isinstance(where, dict) or set(where) != {"room", "words"} or not text(where["room"]):
                    raise refused(room, f"{field}.elsewhere", where, "it names one room and the words quoted from it")
                quotes.append((where["room"], where["words"]))
            for source, words in quotes:
                try:
                    told = text_of(source)
                except KeyError:
                    raise refused(room, f"{field}.elsewhere", source, "no room has this number") from None
                if not words or not quoted(words, told):
                    raise refused(room, field, words, f"these are not the exact words of room {source}")


def cover_asked(form: dict) -> tuple[str, tuple[str, ...]]:
    """The covering of a roof and what it is mended with."""
    said = form["roof_cover"]["is"]
    if isinstance(said, str):
        return said, ()
    return said["main"], tuple(said["patch"]) if isinstance(said["patch"], list) else (said["patch"],)


def mended_side(form: dict) -> str:
    """The side whose slope has the one mended section; none where the patches lie on every slope."""
    said = form["roof_cover"]["is"]
    return said.get("on", "") if isinstance(said, dict) else ""


def windows_asked(form: dict) -> dict[str, Asked]:
    """The windows a form states, side by side: a side it leaves out has none."""
    row = form["windows"]
    usual = row.get("shape", form.get("window_shape", {}).get("is", SHAPES[0]))
    return {side: Asked(said["count"], said.get("shape", usual)) if isinstance(said, dict) else Asked(said, usual) for side, said in row["is"].items()}
