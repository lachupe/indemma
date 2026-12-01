"""The overlay's room keys, in Python (ARCH.12): `mume:<server id>`, `fp:<fingerprint>`, `local:<export sha256>:<id>`.

One rule, mirrored by RoomKey (src/shared/map/room_key.gd; MapCatalogue.index_fingerprints() and fingerprint_text()) and, for the
fingerprint alone, by MMapper's RoomFingerprint (src/map/RoomFingerprint.cpp). tests/fixtures/room_keys.json holds all three
to the same rooms and the same keys: tests/test_room_keys.py here, tests/overlay_keys_smoke.gd on the client and
MMapper's TestMapStorage. Moved verbatim from tools/pandora_match.py, which re-exports every name for one release.
"""
import collections
import hashlib
from bake import vocab

LETTER = {letter: letter.upper() for letter in vocab.names()}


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


def overlay_keys(mm, source_hash=''):
    """MMapper id -> `mume:<server id>`, else `fp:<fingerprint>`, else `local:<export sha256>:<id>`."""
    digest = lambda text: hashlib.sha256(text.encode('utf-8')).hexdigest()[:12]
    keys, groups = {}, collections.defaultdict(list)
    for i, room in mm.items():
        if room.get('server'):
            keys[i] = 'mume:' + room['server']
        else:
            groups[digest(fingerprint_text(mm, i))].append(i)
    wider = collections.defaultdict(list)
    for own, ids in groups.items():
        if len(ids) == 1:
            keys[ids[0]] = 'fp:' + own
        else:
            for i in ids:
                wider[digest(fingerprint_text(mm, i, True))].append(i)
    for own, ids in wider.items():
        if len(ids) == 1 and own not in groups:
            keys[ids[0]] = 'fp:' + own
        else:
            for i in ids:
                keys[i] = 'local:%s:%d' % (source_hash, i)
    return keys
