"""Which rooms' own words call them, or the way they are, narrow, cramped, tight or a crawl: the ways of such a room are cut WAY_TIGHT wide
(bake/shared/cave_way_size.py), and so is its own hollow where it is a passage (is_small_chamber(): not where the
same words call it a hall).

Three things say so, each only of the room itself: the stored reading of its words (`place` width, scale, shape or kind, stated, read of the text the
room has now), its name (lexicon.canyon_word("narrow")), and the first sentence where that names the way one stands in ("This narrow tunnel ...",
"The narrow passage ..." at its start). "A narrow passage leads west" is a neighbour's, "a narrow table" a thing's. A room that is a ledge, a bridge or
a platform is narrow in what one stands on, not in the rock round it."""
from __future__ import annotations

import re

from bake.shared import code_ran, lexicon

SAID = {("width", "narrow"), ("scale", "cramped"), ("scale", "narrow"), ("shape", "narrow"), ("kind", "crawlspace"), ("kind", "crawl")}
STOOD_ON = ("ledge", "bridge", "platform")
ANY_PLACE = re.compile(r"\bthis\s+(?:[\w-]+,?\s+)?$", re.I)
AT_THE_START = re.compile(r"^(?:here,?\s+)?the\s+(?:[\w-]+,?\s+)?$", re.I)
WORDS_ON = re.compile(r"[\w-]+")
WORDS_BETWEEN = 2


def place_rows(reading):
    """The reading's stated features of the place: [(field, value)]."""
    return [(row[1], row[2]) for row in (reading or {}).get("features", ())
            if len(row) > 3 and row[0] == "place" and row[3] == "stated" and isinstance(row[2], str)]


def names_a_way(word):
    from bake.room_rules.room_facts import look, words
    return word.lower() in look.CORRIDOR_NOUNS or any(words.rx("masonry_rule." + key).search(word) for key in ("PASSAGE_NAME", "CHAMBER_NAME"))


def called_narrow(text):
    """(what stands before it, the words after it) of each word of `text` that calls something narrow."""
    for found in lexicon.canyon_word("narrow").finditer(text):
        yield text[:found.start()], WORDS_ON.findall(re.split(r"[.;:]", text[found.end():])[0])[:WORDS_BETWEEN + 1]


def of_the_place(desc):
    """called_narrow()'s words of the first sentence where they are of the way or the room one stands in."""
    first = re.split(r"(?<=[.!?])\s+", " ".join((desc or "").split()), maxsplit=1)[0]
    return [after for before, after in called_narrow(first) if ANY_PLACE.search(before) or AT_THE_START.search(before)]


def said_of_the_way(desc):
    """Whether the first sentence calls the way or the room one stands in narrow."""
    return any(names_a_way(word) for after in of_the_place(desc) for word in after)


def is_tight(name, desc, reading=None):
    said = place_rows(reading)
    if any(field == "kind" and value in STOOD_ON for field, value in said):
        return False
    return any(row in SAID for row in said) or bool(lexicon.canyon_word("narrow").search(name or "")) or said_of_the_way(desc)


def is_small_chamber(name, desc, reading=None):
    """Whether the words that make a room tight call it a chamber ("this cramped hall"), and its name no way: its own hollow is a small room's, not a
    tunnel's, and only its ways are narrow."""
    from bake.room_rules.room_facts import look, words
    if look.way_through(name or ""):
        return False
    said = [row[4] for row in (reading or {}).get("features", ())
            if len(row) > 4 and row[0] == "place" and row[3] == "stated" and isinstance(row[2], str) and (row[1], row[2]) in SAID]
    nouns = of_the_place(desc) + [after for text in said for _before, after in called_narrow(text)]
    return any(words.rx("masonry_rule.CHAMBER_NAME").search(word) for after in nouns for word in after)


@code_ran.memo(2)
def tight_rooms(map_path, readings_dir=None):
    """{id: is_small_chamber()} of the map's rooms is_tight() holds of. A reading of other words than the room has now is not read."""
    from bake.inputs import reading_store, room_reading
    rooms = room_reading.load(map_path)
    readings = reading_store.load_readings(rooms, readings_dir or room_reading.READINGS)
    current = {i: row for i, row in readings.items() if row.get("text_hash") == room_reading.text_hash(rooms, i)}
    return {str(i): is_small_chamber(room["name"], room["desc"], current.get(i)) for i, room in rooms.items()
            if is_tight(room["name"], room["desc"], current.get(i))}
