#!/usr/bin/env python3
"""The game flags' furniture sets of the props bake (FEAT.126, tools/props_bake.py): which kinds a room's MMapper mob and
load flags add, from the registry's `flag_sets` (data/props/registry.json, loaded by tools/props_registry.py).

The user, 2026-10-31: "Yes use flags for shops, herbs and similar to add furniture and some other objects, if needed."
The bake adds each kind as `origin: flag` with the flag as its `rule`. The reading wins: a kind the room already has is
not added again, and a set whose `unless` kind is there is skipped whole. A covered room (its sky or a hand layer's roof) takes the
set's `indoor` list and an open room its `outdoor` list (`kinds` serves both); a slot that is a list of alternatives takes one
by a hash of the room's key and the flag, so the choice is stable per room.
"""
import collections
import hashlib
import re

ARMOUR_SHOP_FLAG = 'mob:ARMOUR_SHOP'
ARMOUR_SHOP_GEAR = frozenset(('shield', 'anvil'))
NON_ARMOUR_SHOP = re.compile(
    r'\b(?:tailors?|clothes|clothing|garments?|clothier|haberdasher|draper|general\s+(?:store|shop)|basic\s+necessities)\b',
    re.IGNORECASE,
)
ARMOUR_OR_SMITHY = re.compile(
    r'\b(?:armour(?:y|er|ers)?|armor(?:y|er|ers)?|smithy|smith|blacksmith|forge|anvil|shield|mail|plate|helm|helmet|weapons?)\b',
    re.IGNORECASE,
)


def _armour_shop_skips_gear(flag, room):
    if flag != ARMOUR_SHOP_FLAG:
        return False
    text = '%s %s' % (room.get('name', ''), room.get('desc', '') or room.get('description', ''))
    return bool(NON_ARMOUR_SHOP.search(text)) and not ARMOUR_OR_SMITHY.search(text)


def set_kinds(spec, roofed, key, flag):
    """The kinds (kind[:look]) of a flag set for one room."""
    out = []
    for n, slot in enumerate(spec.get('kinds') or spec.get('indoor' if roofed else 'outdoor') or ()):
        if isinstance(slot, list):
            h = int(hashlib.md5(('%s|%s|%d' % (key, flag, n)).encode('utf-8')).hexdigest(), 16)
            slot = slot[h % len(slot)]
        out.append(slot)
    return out


def deals_in(sets, room, kind):
    """Whether a game flag of the room brings `kind` with its furniture set: the room sells it."""
    present = {'mob:' + f for f in room.get('mob', ())} | {'load:' + f for f in room.get('load', ())}
    slots = (slot for flag in present & set(sets) for field in ('kinds', 'indoor', 'outdoor') for slot in sets[flag].get(field) or ())
    return any(kind in (slot if isinstance(slot, list) else [slot]) for slot in slots)


def room_sets(sets, room, key, have, place, suppress, owned, roofed):
    """Counter((flag, why)) of the set kinds not added to one room; `place(flag, kind, look)` places each other kind and says whether it
    stood. sets: the registry's flag_sets; room: the MMapper room (mob, load); have: the kinds the room already has (the reading's);
    owned: a reason the whole room takes no set (no reading, a hand layer's room); roofed: the room's one roof answer. Flags go in the
    registry's order, not the map's, so a class guild's banner comes before the plain GUILD set's unless."""
    present = {'mob:' + f for f in room.get('mob', ())} | {'load:' + f for f in room.get('load', ())}
    have, skipped = set(have), collections.Counter()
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
        skip_gear = _armour_shop_skips_gear(flag, room)
        for name in set_kinds(spec, roofed, key, flag):
            kind, _, look = name.partition(':')
            if skip_gear and kind in ARMOUR_SHOP_GEAR:
                skipped[(flag, 'shop words name clothes or general goods, not armour')] += 1
            elif kind in have:
                skipped[(flag, 'the room already has the kind')] += 1
            elif kind in suppress:
                skipped[(flag, 'a hand layer suppresses the kind')] += 1
            elif place(flag, kind, look):
                have.add(kind)
    return skipped


def evidence(flag):
    where, name = flag.split(':', 1)
    return "game flag %s (MMapper %s flag): the registry's furniture set for it" % (name, where)
