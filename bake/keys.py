"""The overlay's room keys, in Python (ARCH.12): `mume:<server id>`; for a room MUME gave no id, unserved_key().

One rule, mirrored by MapCatalogue.fingerprint_key() and room_of_key() (src/shared/map/map_catalogue.gd; RoomKey,
src/shared/map/room_key.gd, asks them) and, for the fingerprint alone, by MMapper's RoomFingerprint
(src/map/RoomFingerprint.cpp). tests/fixtures/room_keys.json holds all three to the same rooms and the same keys:
tests/test_room_keys.py here, tests/overlay_keys_smoke.gd on the client and MMapper's TestMapStorage. Moved verbatim
from tools/pandora_match.py, which re-exports every name for one release.

FIX.915 (the user, 2026-12-05: "We should never reference the map hash"; "For them we write down current mmapper ID"): no key
names the map file or a room's content. The game's server id is the key; a room MUME gave no id is `mm:<MMapper id>`
(unserved_key()), which MMapper keeps across saves and exports of one map (its lineage: data/world/map_lineage.json, checked by
lineage()). Before, such rooms were `fp:<fingerprint>` (their words, exits and neighbours' names: an edit renamed them) and
`local:<sha256 of the map file>:<map id>` (any edit of any room turned them off). The fingerprint stays only as the matcher that
reads an old `fp:` key (fingerprint_keys(), resolver()).
"""
import collections
import hashlib
import json
import os

from bake import vocab

LETTER = {letter: letter.upper() for letter in vocab.names()}
SERVER_PREFIX = 'mume:'
FINGERPRINT_PREFIX = 'fp:'
LINEAGE_PREFIX = 'mm:'
# The map lineage the `mm:` keys of data/ are of (MapCatalogue.LINEAGE_FILE): anchors {map id: server id}.
LINEAGE_FILE = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'data', 'world', 'map_lineage.json')
# lineage(): fewer anchors than this in a map is a map too small to judge ("unchecked": a test's map); of those it has,
# at least this share must carry the anchor's server id, or the map is of another lineage (MapCatalogue.check_lineage()).
LINEAGE_MIN_ANCHORS = 8
LINEAGE_SHARE = 0.75


def file_hash(path, kind):
    digest = hashlib.new(kind)
    with open(path, 'rb') as handle:
        for block in iter(lambda: handle.read(1 << 20), b''):
            digest.update(block)
    return digest.hexdigest()


def fingerprint_text(mm, i, extended=False):
    """MapCatalogue.fingerprint_text(): name, description, terrain, exit letters, the neighbours' names."""
    room = mm[i]
    letters = sorted(LETTER[d] for d in room['exs'] if d in LETTER and 'NO_EXIT' not in room['xf'].get(d, ()))
    back = {v: k for k, v in LETTER.items()}
    names, descs = [], []
    for letter in letters:
        targets = room['exs'][back[letter]]
        there = mm.get(min(targets)) if targets else None
        names.append(there['name'] if there else '')
        descs.append(there['desc'] if there else '')
    text = '\n'.join([room['name'], room['desc'], room['terrain'], ','.join(letters), '\n'.join(names)])
    return text + '\n' + '\n'.join(descs) if extended else text


def _digest(text):
    return hashlib.sha256(text.encode('utf-8')).hexdigest()[:12]


def overlay_keys(mm, _unused=None):
    """MMapper id -> the room's key (MapCatalogue.stable_key(), the one maker; FIX.915). `mume:<server id>`: the user's rule
    (2026-12-05), the game's own id is the key; a room without one (958 of the map) by its MMapper id, unserved_key(). Never
    the map file's hash, never the room's content.

    `_unused` was the export's sha256 (or a salt such as 'reading') the old `local:<hash>:<id>` keys carried; it keys
    no room since FIX.915 and is ignored, so callers that still pass it are unchanged."""
    return {i: SERVER_PREFIX + room['server'] if room.get('server') else unserved_key(i) for i, room in mm.items()}


def unserved_key(i):
    """The key of room `i`, which MUME gave no id (MapCatalogue.unserved_key()). The user (2026-12-05): "For them we write down
    current mmapper ID, if that works. It will break if someone will load another map, but alas." MMapper keeps a room's id
    across saves and exports of one map; its `map compact-ids` and File > Merge (merged-in rooms) give new ids, and then such
    a key names nothing and is reported unplaced (lineage(), resolver(), MapCatalogue.unresolved_keys)."""
    return LINEAGE_PREFIX + str(i)


def fingerprint_keys(mm):
    """MMapper id -> `fp:<fingerprint>` for the rooms without a server id whose fingerprint is theirs alone (own, else with the
    neighbours' descriptions counted; MapCatalogue.index_fingerprints()). No longer a key a file is written with (FIX.915): the
    fallback matcher that reads an `fp:` key an older file or tool still holds (resolver())."""
    out, groups = {}, collections.defaultdict(list)
    for i, room in mm.items():
        if not room.get('server'):
            groups[_digest(fingerprint_text(mm, i))].append(i)
    wider = collections.defaultdict(list)
    for own, ids in groups.items():
        if len(ids) == 1:
            out[ids[0]] = FINGERPRINT_PREFIX + own
        else:
            for i in ids:
                wider[_digest(fingerprint_text(mm, i, True))].append(i)
    for own, ids in wider.items():
        if len(ids) == 1 and own not in groups:
            out[ids[0]] = FINGERPRINT_PREFIX + own
    return out


def read_lineage(path=LINEAGE_FILE):
    """{"lineage", "anchors": {map id: server id}} of data/world/map_lineage.json; {} where there is none."""
    if not os.path.exists(path):
        return {}
    with open(path, encoding='utf-8') as handle:
        return json.load(handle)


def lineage(mm, record=None):
    """How map `mm` stands against the lineage the `mm:` keys are of (MapCatalogue.check_lineage()): ("same" | "other" |
    "unchecked", why). "other" is a map numbered by another lineage (another player's map, a renumbered or compacted
    one): its `mm:` keys name nothing. "unchecked": no record, or a map holding fewer than LINEAGE_MIN_ANCHORS anchors."""
    record = read_lineage() if record is None else record
    anchors = record.get('anchors') or {}
    if not anchors:
        return 'unchecked', 'no lineage record'
    present = [(int(i), s) for i, s in anchors.items() if int(i) in mm]
    if len(present) < LINEAGE_MIN_ANCHORS:
        return 'unchecked', '%d of %d anchors in the map' % (len(present), len(anchors))
    same = sum(1 for i, s in present if str(mm[i].get('server') or '') == str(s))
    if same < LINEAGE_SHARE * len(present):
        return 'other', ('only %d of %d anchors carry their server id: the map is not of lineage %s, so its `mm:` keys '
                         'name nothing' % (same, len(present), record.get('lineage', '?')))
    return 'same', '%d of %d anchors' % (same, len(present))


def resolver(mm, record=None):
    """A function: stored key -> the MMapper id (int) it names in `mm`, or None (MapCatalogue.room_of_key()); the indexes
    made once, for many keys. `mm:<n>` is room n wherever the map is of the keys' lineage (lineage(); also a room that gained
    a server id since); `mume:` the room with that server id; an old `fp:` key, the fallback matcher's: the room
    fingerprint_keys() gives it, else the one room with that own fingerprint."""
    index = {k: i for i, k in overlay_keys(mm).items()}
    matched = {k: i for i, k in fingerprint_keys(mm).items()}
    verdict = lineage(mm, record)[0]
    own = {}

    def resolve(key):
        if key.startswith(LINEAGE_PREFIX):
            number = key[len(LINEAGE_PREFIX):]
            return int(number) if number.isdigit() and verdict != 'other' and int(number) in mm else None
        if key in index:
            return index[key]
        if key.startswith(FINGERPRINT_PREFIX):
            if key in matched:
                return matched[key]
            if not own:
                for i in mm:
                    own.setdefault(_digest(fingerprint_text(mm, i)), []).append(i)
            alike = own.get(key[len(FINGERPRINT_PREFIX):], [])
            return alike[0] if len(alike) == 1 else None
        return None
    return resolve


def room_of_key(mm, key, record=None):
    """The MMapper id stored key `key` names in `mm`, or None (one key; resolver() for many)."""
    return resolver(mm, record)(key)
