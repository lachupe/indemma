"""The Pandora survey's readers: MMapper's rooms and the Pandora map as dicts, and the pairing by unique name and description
(ARCH.11: moved from bake/tools/pandora_survey.py, which is the command and imports them back)."""
import collections
import re

from bake.shared import mapxml, vocab

DIRS = vocab.letters()


def load_mmapper(path):
    rooms = {}
    for r in mapxml.rooms_of(path):
        exits, targets, flags = {}, {}, {}
        for e in r.exits:
            d = DIRS.get(e.dir, '?')
            exits[d] = int(e.to[0]) if e.to and (e.to[0] or '').isdigit() else None
            targets[d] = [int(v) for v in e.to if (v or '').strip().isdigit()]
            flags[d] = {(f or '').strip() for f in e.flags}
        load = [(f or '').strip() for f in r.loadflags]
        # `ex` is the first target of each exit, as the survey always read it; `exs` and `xf` are every target
        # and the exit's flags (NO_EXIT, RANDOM, ...), which tools/pandora_match.py votes and keys by.
        rooms[int(r.id)] = dict(
            name=r.name, desc=r.desc, area=r.area, server=r.server, terrain=r.terrain,
            x=r.x, y=r.y, z=r.z, ex=exits, exs=targets, xf=flags, load=load)
    return rooms


def load_pandora(path):
    return mapxml.read_pandora(path)


def key(room):
    return room['name'], re.sub(r'\s+', ' ', room['desc'].replace('|', ' ')).strip()


def pair(mm, pd):
    """MMapper id -> Pandora id, for keys unique in both maps."""
    im, ip = collections.defaultdict(list), collections.defaultdict(list)
    for i, r in mm.items():
        im[key(r)].append(i)
    for i, r in pd.items():
        ip[key(r)].append(i)
    return {v[0]: ip[k][0] for k, v in im.items() if len(v) == 1 and len(ip.get(k, [])) == 1}
