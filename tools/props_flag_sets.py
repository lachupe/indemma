#!/usr/bin/env python3
"""The game flags' furniture sets of the props bake (FEAT.126, tools/props_bake.py): which kinds a room's MMapper mob and
load flags add, from the registry's `flag_sets` (data/props/registry.json, loaded by tools/props_registry.py).

The user, 2026-10-31: "Yes use flags for shops, herbs and similar to add furniture and some other objects, if needed."
The bake adds each kind as `origin: flag` with the flag as its `rule`. The reading wins: a kind the room already has is
not added again, and a set whose `unless` kind is there is skipped whole. A room under a roof, or a city's, takes the
set's `indoor` list, any other its `outdoor` list (`kinds` serves both); a slot that is a list of alternatives takes one
by a hash of the room's key and the flag, so the choice is stable per room.
"""
import collections
import hashlib

# Under a roof, or a city's room: the map does not say which city rooms have a roof, and a flagged shop, inn or guild
# in a city is a building (rules.json's `indoor: true` reads the same).
ROOFED = {'INDOORS', 'TUNNEL', 'CAVERN', 'CITY'}


def set_kinds(spec, roofed, key, flag):
    """The kinds (kind[:look]) of a flag set for one room."""
    out = []
    for n, slot in enumerate(spec.get('kinds') or spec.get('indoor' if roofed else 'outdoor') or ()):
        if isinstance(slot, list):
            h = int(hashlib.md5(('%s|%s|%d' % (key, flag, n)).encode('utf-8')).hexdigest(), 16)
            slot = slot[h % len(slot)]
        out.append(slot)
    return out


def room_sets(sets, room, key, have, suppress=(), owned='', hand_roofed=False):
    """([(flag, kind, look)] to add, Counter((flag, why)) not added) for one room. sets: the registry's flag_sets;
    room: the MMapper room (mob, load, terrain); have: the kinds the room already has (the reading's); owned: a reason
    the whole room takes no set (no reading, a hand layer's room). Flags go in the registry's order, not the map's, so a
    class guild's banner comes before the plain GUILD set's unless."""
    present = {'mob:' + f for f in room.get('mob', ())} | {'load:' + f for f in room.get('load', ())}
    roofed = room.get('terrain') in ROOFED or hand_roofed
    have, adds, skipped = set(have), [], collections.Counter()
    for flag, spec in sets.items():
        if flag.startswith('_') or flag not in present:
            continue
        if owned:
            skipped[(flag, owned)] += 1
            continue
        hit = sorted(have & set(spec.get('unless', ())))
        if hit:
            skipped[(flag, 'the room already has %s' % hit[0])] += 1
            continue
        for name in set_kinds(spec, roofed, key, flag):
            kind, _, look = name.partition(':')
            if kind in have:
                skipped[(flag, 'the room already has the kind')] += 1
            elif kind in suppress:
                skipped[(flag, 'a hand layer suppresses the kind')] += 1
            else:
                have.add(kind)
                adds.append((flag, kind, look))
    return adds, skipped


def evidence(flag):
    where, name = flag.split(':', 1)
    return "game flag %s (MMapper %s flag): the registry's furniture set for it" % (name, where)
