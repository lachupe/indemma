"""The overlay's room keys, in Python (ARCH.12): `mume:<server id>`, else `mm:<MMapper id>` (unserved_key()).

One rule, mirrored by MapCatalogue.stable_key() and room_of_key() (src/shared/map/map_catalogue.gd; RoomKey,
src/shared/map/room_key.gd, asks them; ADR 0255) and, for the fingerprint the profile still tells rooms apart by, by
MMapper's RoomFingerprint (src/map/RoomFingerprint.cpp). tests/fixtures/room_keys.json holds all three to the same rooms and the same keys:
tests/test_room_keys.py here, tests/overlay_keys_smoke.gd on the client and MMapper's TestMapStorage. Moved verbatim
from tools/pandora_match.py, which re-exports every name for one release.

FIX.915 (the user, 2026-12-05: "We should never reference the map hash"; "For them we write down current mmapper ID"): no key
names the map file or a room's content. The game's server id is the key; a room MUME gave no id is `mm:<MMapper id>`
(unserved_key()), which MMapper keeps across saves and exports of one map (its lineage: data/world/map_lineage.json, checked by
lineage()). Before, such rooms were keyed by their content (their words, exits and neighbours' names: an edit renamed them) or
by the map file's hash (any edit of any room turned them off); those forms name no room now (the user: "no old ways should
stay"). fingerprint_text() stays: it is MMapper's room fingerprint, which the profile and MMapper's protocol use.
"""
import hashlib
import os

from bake.shared import exit_rule, paths, vocab

LETTER = {letter: letter.upper() for letter in vocab.names()}
SERVER_PREFIX = 'mume:'
LINEAGE_PREFIX = 'mm:'
LINEAGE_PATH = os.path.join('data', 'world', 'map_lineage.json')
LINEAGE_FILE = os.path.join(paths.ROOT, LINEAGE_PATH)
# lineage(): fewer anchors than this in a map is a map too small to judge ("unchecked": a test's map); of those it has,
# at least this share must carry the anchor's server id, or the map is of another lineage (MapCatalogue.check_lineage()).
LINEAGE_MIN_ANCHORS = 8
LINEAGE_SHARE = 0.75


def file_hash(path, kind):
    from bake.shared import map_seed
    return map_seed.file_digest(path, kind)


FINGERPRINT_LETTERS = {name: letter.upper() for letter, name in vocab.names().items()}


def is_valid_int(text):
    body = text[1:] if text[:1] in ("+", "-") else text
    return body.isdigit() and body.isascii()


def first_target(outgoing):
    first = ""
    for target in outgoing:
        rid = str(target)
        if first == "" or (is_valid_int(rid) and is_valid_int(first) and int(rid) < int(first)) \
                or (not (is_valid_int(rid) and is_valid_int(first)) and rid < first):
            first = rid
    return first


def first_field(room, key):
    values = room.get("fields", {}).get(key, [])
    return str(values[0]) if isinstance(values, list) and values else ""


def fingerprint_text(rooms, rid, extended=False):
    """MapCatalogue.fingerprint_text() over the catalogue's rooms: name, description, terrain, exit letters, the neighbours' names."""
    room = rooms[rid]
    letters, by_letter = [], {}
    for direction, entry in room.get("exits", {}).items():
        letter = FINGERPRINT_LETTERS.get(str(direction), "")
        if not letter or exit_rule.EXIT not in entry.get("flags", []):
            continue
        letters.append(letter)
        by_letter[letter] = entry
    letters.sort()
    names, descriptions = [], []
    for letter in letters:
        target = first_target(by_letter[letter].get("outgoing", []))
        there = rooms.get(target, {}) if target else {}
        names.append(str(there.get("name", "")))
        descriptions.append(first_field(there, "description"))
    text = "%s\n%s\n%s\n%s\n%s" % (str(room.get("name", "")), first_field(room, "description"), first_field(room, "terrain"),
                                   ",".join(letters), "\n".join(names))
    if extended:
        text += "\n" + "\n".join(descriptions)
    return text


class MapRooms:
    """An MMapper map (mapxml's rooms by id) read as the catalogue holds its rooms, for fingerprint_text()."""

    def __init__(self, mm):
        self.mm = mm

    def __getitem__(self, rid):
        room = self.mm[int(rid)]
        return {"name": room["name"], "fields": {"description": [room["desc"]], "terrain": [room["terrain"]]},
                "exits": {LETTER_NAMES[d]: {"flags": exit_rule.finish_flags(room["xf"].get(d, ())), "outgoing": [str(t) for t in targets]}
                          for d, targets in room["exs"].items() if d in LETTER_NAMES}}

    def get(self, rid, default=None):
        return self[rid] if is_valid_int(rid) and int(rid) in self.mm else default


LETTER_NAMES = vocab.names()


def map_fingerprint_text(mm, i, extended=False):
    return fingerprint_text(MapRooms(mm), str(i), extended)


def overlay_keys(mm):
    """MMapper id -> the room's key (MapCatalogue.stable_key(), the one maker; FIX.915). `mume:<server id>`: the user's rule
    (2026-12-05), the game's own id is the key; a room without one (958 of the map) by its MMapper id, unserved_key(). Never
    the map file's hash, never the room's content."""
    return {i: room_key(i, room.get('server')) for i, room in mm.items()}


def room_key(map_id, server_id):
    if server_id:
        return SERVER_PREFIX + str(server_id)
    return unserved_key(map_id) if map_id is not None else ""


def server_id_of(key):
    return key.removeprefix(SERVER_PREFIX) if key.startswith(SERVER_PREFIX) else ""


def unserved_key(i):
    """The key of room `i`, which MUME gave no id (MapCatalogue.unserved_key()). The user (2026-12-05): "For them we write down
    current mmapper ID, if that works. It will break if someone will load another map, but alas." MMapper keeps a room's id
    across saves and exports of one map; its `map compact-ids` and File > Merge (merged-in rooms) give new ids, and then such
    a key names nothing and is reported unplaced (lineage(), resolver(), MapCatalogue.unresolved_keys)."""
    return LINEAGE_PREFIX + str(i)


def read_lineage(path=None):
    """{"lineage", "anchors": {map id: server id}} of data/world/map_lineage.json; {} where there is none."""
    return paths.read_json(path or LINEAGE_FILE, missing_ok=True, default={})


def lineage(mm, record=None):
    """How map `mm` stands against the lineage the `mm:` keys are of (MapCatalogue.check_lineage()): ("same" | "other" |
    "unchecked", why). "other" is a map numbered by another lineage (another player's map, a renumbered or compacted
    one): its `mm:` keys name nothing. "unchecked": no record, or a map holding fewer than LINEAGE_MIN_ANCHORS anchors."""
    record = read_lineage() if record is None else record
    anchors = record.get('anchors') or {}
    if not anchors:
        return 'unchecked', 'no lineage record'
    ids = {str(i): room for i, room in mm.items()}
    present = [(ids[str(i)], s) for i, s in anchors.items() if str(i) in ids]
    if len(present) < LINEAGE_MIN_ANCHORS:
        return 'unchecked', '%d of %d anchors in the map' % (len(present), len(anchors))
    same = sum(1 for room, s in present if str(room.get('server') or '') == str(s))
    if same < LINEAGE_SHARE * len(present):
        return 'other', ('only %d of %d anchors carry their server id: the map is not of lineage %s, so its `mm:` keys '
                         'name nothing' % (same, len(present), record.get('lineage', '?')))
    return 'same', '%d of %d anchors' % (same, len(present))


def require_map_lineage(map_path, record_path=None):
    from bake.shared import map_seed
    rooms = {room.id: {'server': room.server} for room in map_seed.read_cached(map_path).rooms}
    verdict, why = lineage(rooms, read_lineage(record_path))
    if verdict == 'other':
        raise SystemExit(f'the map is of another lineage: {why}; rekey the layers for it '
                         '(tools/map_rekey.py) or bring the map of this lineage')


def resolver(mm, record=None, own=False):
    """A function: stored key -> the MMapper id it names in `mm`, or None (MapCatalogue.room_of_key()); the indexes made
    once, for many keys. `mume:<server id>` the room with that id; `mm:<n>` room n (also a room that gained a server id
    since) where the key's source binds it (FIX.941, RoomKey.Source): the shipped data's keys (`own` False, the default)
    only on a map of their lineage (lineage() "same"), a file of `mm` itself (`own` True) on `mm` whatever its lineage.
    Any other form names no room (FIX.915: the old keys by a room's content or by the map file's hash are gone)."""
    return room_index(mm, record, own).get


def room_index(mm, record=None, own=False):
    """Portable keys that bind here, including lineage aliases of rooms that gained a server ID."""
    index = {room_key(i, room['server']): i for i, room in mm.items() if room.get('server')}
    if own or lineage(mm, record)[0] == 'same':
        index.update((unserved_key(i), i) for i in mm)
    return index


def map_resolver(map_path=None, own=False):
    from bake.shared import mapxml
    rooms = mapxml.rooms_of(map_path or paths.map_path())
    return resolver({room.id: {"server": room.server} for room in rooms}, own=own)


def is_room_key(key):
    return isinstance(key, str) and any(
        key.startswith(prefix) and key[len(prefix):].isascii() and key[len(prefix):].isdecimal()
        for prefix in (SERVER_PREFIX, LINEAGE_PREFIX)
    )


def room_of_key(mm, key, record=None, own=False):
    """The MMapper id stored key `key` names in `mm`, or None (one key; resolver() for many)."""
    return resolver(mm, record, own)(key)
