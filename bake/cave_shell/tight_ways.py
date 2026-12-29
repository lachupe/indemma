"""Which rooms' own words call them, or the way they are, narrow, cramped, tight or a crawl: the ways of such a room are cut WAY_TIGHT wide
(bake/shared/cave_way_size.py), and so is its own hollow where it is a passage (is_small_chamber(): not where the
same words call it a hall).

Three things say so, each only of the room itself: the stored reading of its words (`place` width, scale, shape or kind, stated, read of the text the
room has now), its name (lexicon.canyon_word("narrow")), and the first sentence where that names the way one stands in ("This narrow tunnel ...",
"The narrow passage ..." at its start). "A narrow passage leads west" is a neighbour's, "a narrow table" a thing's. A room that is a ledge, a bridge or
a platform is narrow in what one stands on, not in the rock round it.

span() is the same question of the room itself: a chamber its own words call small ("this small chamber"), a way they call wide ("a wide tunnel").
Its size word stands beside the word for the room, in its name or in the quote of a stated reading of the place read on in the text; another way's or a thing's does not count,
and a reading of another size, or a text that denies it, takes a name's word back ("Small Cave": "The cave is quite big").
Both take the middle of a chamber's and a passage's share of the room (field.own_share()), a chamber only where its plan is not cut small already
(field.cut_small())."""
from __future__ import annotations

import re

from bake.shared import code_ran, lexicon

SAID = {("width", "narrow"), ("scale", "cramped"), ("scale", "narrow"), ("shape", "narrow"), ("kind", "crawlspace"), ("kind", "crawl")}
STOOD_ON = ("ledge", "bridge", "platform")
SMALL, BROAD = "small", "broad"
SIZED = {SMALL: ("CHAMBER_NAME", {("scale", "small"), ("scale", "cramped")}),
         BROAD: ("PASSAGE_NAME", {("width", "wide"), ("scale", "large"), ("scale", "vast")})}
MIDDLING = {("width", "medium"), ("scale", "medium")}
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


def calls_it(text, size, a_name=False):
    """Whether `text` puts a word of `size` beside the room's own noun: "small, spherical chamber", "the tunnel is very wide". A stair is the room
    itself only in a name ("Wide Basalt Stairs"): in a sentence it is a thing the room holds."""
    from bake.room_rules.room_facts import words
    noun, size_word = words.rx("masonry_rule." + SIZED[size][0]), words.rx("cave_span." + size)
    text = " ".join((text or "").split())
    if not a_name:
        text = words.rx("cave_span.stair").sub("thing", text)
    for found in size_word.finditer(text):
        after = WORDS_ON.findall(re.split(r"[.;:]", text[found.end():])[0])[:WORDS_BETWEEN + 1]
        if any(noun.search(word) for word in after):
            return True
        if words.rx("cave_span.is").search(text[:found.start()]) and noun.search(text[:found.start()]):
            return True
    return False


def denied(text, size):
    """Whether `text` takes a word of `size` back: "this cave may not be all that small"."""
    from bake.room_rules.room_facts import words
    text = " ".join((text or "").split())
    return any(words.rx("cave_span.not").search(text[:found.start()]) for found in words.rx("cave_span." + size).finditer(text))


def read_on(quote, desc):
    """`quote` with the next words of the room's text: a reading's quote may end before its noun ("small, spherical")."""
    quote, text = " ".join(quote.split()), " ".join((desc or "").split())
    at = text.lower().find(quote.lower())
    if not quote or at < 0:
        return quote
    return quote + " " + " ".join(re.split(r"[.;:]", text[at + len(quote):])[0].split()[:WORDS_BETWEEN + 1])


def span(name, desc="", reading=None):
    """SMALL, BROAD or "": what the room's own words call its size."""
    said = [row for row in (reading or {}).get("features", ()) if len(row) > 4 and row[0] == "place" and row[3] == "stated" and isinstance(row[2], str)]
    if any(row[1] == "kind" and row[2] in STOOD_ON for row in said):
        return ""
    read = {size: [row for row in said if (row[1], row[2]) in rows] for size, (_noun, rows) in SIZED.items()}
    if read[SMALL] and read[BROAD]:
        return ""
    for size, other in ((SMALL, BROAD), (BROAD, SMALL)):
        shaped = [row for row in said if row[1] == "shape"] if size == SMALL and not read[other] else []
        if any(calls_it(read_on(row[4], desc), size) for row in read[size] + shaped):
            return size
        taken_back = read[other] or any((row[1], row[2]) in MIDDLING for row in said) or denied(desc, size)
        if calls_it(name, size, a_name=True) and not taken_back:
            return size
    return ""


def current_readings(map_path, readings_dir=None):
    """(rooms, {id: reading}) of the map: a reading of other words than the room has now is left out."""
    from bake.inputs import reading_store, room_reading
    rooms = room_reading.load(map_path)
    readings = reading_store.load_readings(rooms, readings_dir or room_reading.READINGS)
    return rooms, {i: row for i, row in readings.items() if row.get("text_hash") == room_reading.text_hash(rooms, i)}


@code_ran.memo(2)
def spans(map_path, readings_dir=None):
    """{id: span()} of the map's rooms whose words give one."""
    rooms, current = current_readings(map_path, readings_dir)
    said = {str(i): span(room["name"], room["desc"], current.get(i)) for i, room in rooms.items()}
    return {i: size for i, size in said.items() if size}


@code_ran.memo(2)
def tight_rooms(map_path, readings_dir=None):
    """{id: is_small_chamber()} of the map's rooms is_tight() holds of."""
    rooms, current = current_readings(map_path, readings_dir)
    return {str(i): is_small_chamber(room["name"], room["desc"], current.get(i)) for i, room in rooms.items()
            if is_tight(room["name"], room["desc"], current.get(i))}
