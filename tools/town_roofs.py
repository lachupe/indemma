#!/usr/bin/env python3
"""Town roofs (TODO FIX.50, FIX.41, FIX.57, FIX.58): the buildings of every town written into
data/overlays/readings.json as hand entries, `environment: "interior"` per room.

A CITY room with no sun flag falls to the open sky (SkyRule.indoor() roofs a CITY room only when MMapper flags it
NO_SUNDEATH), so in the Grey Havens 112 of its 113 CITY rooms drew open, every shop, inn and house among them. The
user, 2026-10-03: "most rooms lack roofs", and the roofs to be applied literally per room as data, not as a new rule.
`environment: "interior"` is what the editor's own indoor toggle writes (OverlayDocument.cycle_environment()) and
what a NO_SUNDEATH CITY room gets from the rule (SkyRule.indoor()), the way Bree's houses are roofed: indoor() and
the sky (roofed) follow it, and with them the building's walls and lid (MapBuildings.encloses()), its ceiling and its
indoor light. Where the rule would still put the building under rock (its town-under-rock branches, FIX.51 and the
proofreading's B3) and the reading says roofed, the entry also says `sky: "roofed"` (ROOFED_SKY below).

Which rooms: every CITY room with no sun flag in a town (SUNDEATH rooms never, NO_SUNDEATH ones are roofed already),
by the proofreading's accepted class A1 (I1, I2, S2, S3; docs/proofreading/review.md), less A3 and A9 (kept open),
less the hand calls below; rooms A1 has no verdict for are decided by their name and words (HAND_ROOF). Areas under
rock (the Blue Mountains, Ost-in-Edhil, the Trollshaws' Hewn Halls, Weathertop's hall) are not towns and are A4/A5's.

  python3 tools/town_roofs.py [--write] [--table]

reads the proofreading's final store (<store>/readings-runs/proofreading/final/) and the map
($MUME_MAP); without --write it prints what it would write. Running it again replaces only its own
entries (notes beginning NOTE_HEAD); a room with another hand entry keeps it and gains the field.
"""
import argparse, collections, json, os, re, sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # the project, for the package bake
from bake.shared import paths as store_paths  # noqa: E402
ROOT = store_paths.ROOT
from bake.shared import mapxml  # noqa: E402
FINAL = os.path.join(store_paths.readings_runs(), 'proofreading', 'final') + os.sep
MAP = store_paths.map_path()
READINGS = os.path.join(ROOT, 'data', 'overlays', 'readings.json')
NOTE_HEAD = 'hand entry, 2026-10-03 (FIX.50, town roofs'
USER = 'the user, 2026-10-03: \\"most rooms lack roofs\\"'

# Areas whose CITY rooms are halls under rock, not a town's houses (A4, A5): left to those classes.
NOT_TOWNS = {'blue-mountains', 'ost-in-edhil', 'trollshaws', 'weathertop'}
# Rooms A1 does not name (or names with a street's word) that are buildings by their name and words.
HAND_ROOF = {
    1706: 'the bar buried under the lighthouse, below sea level (FOOD_SHOP; added 2026-10-15)',
    1781: 'the lantern room of the Forlond lighthouse ("In the centre of the room")',
    3859: 'a large, high barn, planks missing',
    3914: 'the reception area of the thermal baths',
    3929: "the Rangers' guild room (RANGER_GUILD)",
    8060: 'an indoor staircase up to the Royal Suites',
    8064: 'an entrance room with a mirror, a fur rug and a window',
    8067: 'the entrance of a house ("an entrance to a building")',
    11533: "a poorly lit passage into the Thirsty Ranger's Inn",
    17238: "the Waterside Inn's stables, stalls with a stablehand",
    17857: 'the machinery room above the gate, with a fireplace',
    97059: 'a hallway hung with tapestries',
    98947: 'an entrance room with a ladder, pictures and a carpet',
    113262: 'a jail (no words)',
    113272: 'a market hall with four doors to guildhalls ("this unpleasant abode")',
    113309: "the builders' waiting room",
    115631: 'the wharf inn ("A lit room, lined with round windows")',
    115632: 'the wharf inn\'s reception ("Large windows line the walls")',
    116181: "the entrance hall to the soldiers' quarters",
}
# A1 rooms roofed as A1 though they may want a roof without walls, or are a way through a wall: listed for the user.
DOUBTS = {
    3855: 'a cobbled passage under the outer wall, between two gates',
    3874: 'a street corner under "a large canopy"',
    101442: 'an open portico with a roof on supports',
    104156: 'a path by the overgrown Last Pavilion',
    111190: 'a balcony on a cliff shelf under a wooden roof',
}
# Rooms the name check flagged that are open by their words (kept open, listed for the record).
HAND_OPEN = {
    1764: 'a footbridge under the sky "between the two sections of the building" (an A1 doubt, decided 2026-10-15, FIX.50)',
    1607: 'a street inside the gate', 1635: 'the warriors\' yard', 1670: 'a passage between houses',
    1705: 'the lighthouse top, a view', 1714: 'a cove', 1730: '"This open area"', 1767: 'streets among homes',
    104482: 'a paved stable yard', 1794: 'a gateway', 1798: 'outside a mansion', 1807: 'a terrace under a tower',
    1823: 'a terrace before a house', 1824: 'a walled garden', 1827: 'inside the gates', 3176: 'a village square',
    3895: 'a street', 3896: 'a street', 3897: 'a street', 102574: 'a street', 7989: 'a pier',
    8037: 'an archway', 8043: 'a stand by a field', 9563: 'a training yard', 11507: 'inside a gate',
    11529: 'a street', 11545: 'a street', 11553: 'a river bank', 11576: 'a landing', 11586: 'a tower roof',
    17235: 'a courtyard', 17242: 'a fish market', 17243: 'a landing', 17856: 'a tower top', 17860: 'a tower top',
    21957: 'benches under a mallorn', 21985: 'a forge under a roof on pillars, in a clearing',
    21986: 'under a mallorn', 22009: 'a lawn', 96845: 'a training yard', 111195: 'a plain',
    117618: 'a passage through a wall', 117666: 'a road passage', 117719: 'before an inn',
}
# Roofed rooms the rule puts under rock although the reading says roofed (filled from the headless check,
# tests/room_sky_smoke.gd's town roofs): the entry says sky roofed as well.
ROOFED_SKY = {1649, 1811, 3892, 8012, 8055, 17836, 95149, 95771, 114395, 115011}

BUILD = re.compile(r"\b(shop|store|inn|tavern|hall|house|home|homes|library|temple|guild|chamber|room|stables?|"
                   r"workshop|cottage|lighthouse|tower|office|barracks|bakery|smithy|forge|armou?ry|post|kitchen|"
                   r"cellar|loft|attic|study|bedroom|lobby|foyer|reception|sanctuary|chapel|hut|dwelling|enclave|"
                   r"hideout|cell|jail|vault|baths?|weapons|armou?r|supply|lodge|mansion|quarters|mess|corridor|"
                   r"hallway|passage|observatory|inside|landing|lounge|treasury|archive|stall)\b", re.I)
OPEN = re.compile(r"\b(street|road|lane|alley|square|quay|jetty|wharf|pier|dock|garden|gardens|yard|path|bridge|"
                  r"rampart|wall|terrace|balcony|platform|park|court|courtyard|forecourt|market|orchard|grove|beach|"
                  r"shore|shoreline|cove|gate|way|green|field|spring|fountain|aboard|deck|top|atop|roof|outside|"
                  r"entrance|crag|trees|meadow|vineyard|ruins?|steps|stairs?|walk|lawn|pen|grounds|clearing)\b", re.I)
SHOP_FLAGS = {'ARMOUR_SHOP', 'CLERIC_GUILD', 'FOOD_SHOP', 'GUILD', 'MAGE_GUILD', 'PET_SHOP', 'RANGER_GUILD', 'RENT',
              'SCOUT_GUILD', 'SHOP', 'WARRIOR_GUILD', 'WEAPON_SHOP'}


def classes():
    found = {c['id']: c for c in json.load(open(store_paths.require(FINAL + 'classes.json'))) if 'id' in c}
    sets = {}
    for name, ids in (('A1', ['I1', 'I2', 'S2', 'S3']), ('A3', ['I6', 'I7']), ('A9', ['Y7'])):
        keys = {}
        for i in ids:
            for k in found[i]['keys']:
                keys.setdefault(k, i)
        sets[name] = keys
    return sets


def map_rooms():
    rooms = {}
    for r in mapxml.rooms_of(MAP):
        if r.terrain == 'CITY' and not r.sundeath:
            rooms[int(r.id)] = {'name': r.name, 'mob': set(r.mobflags)}
    return rooms


def decide():
    sets = classes()
    rooms = map_rooms()
    joined = {}
    for line in open(store_paths.require(FINAL + 'joined.jsonl')):
        r = json.loads(line)
        if r['id'] in rooms:
            joined[r['id']] = r
    out = []
    for i, x in sorted(rooms.items()):
        r = joined.get(i)
        key = r['key'] if r else ''
        area = (r['area'] if r else '') or 'no-area'
        name = x['name']
        a1 = sets['A1'].get(key)
        verdict, why = 'open', ''
        read_sky = (r['reading'].get('sky') or [''])[0] if r else ''
        if area in NOT_TOWNS or (a1 and read_sky == 'under_rock'):
            # Halls under rock (A4/A5, the user): no roof line at all, left to the readings' sky layer.
            verdict, why = 'skip', 'under rock'
        elif key in sets['A3'] or key in sets['A9']:
            verdict, why = 'open', 'A3/A9'
        elif i in HAND_ROOF:
            verdict, why = 'roof', HAND_ROOF[i]
        elif i in HAND_OPEN:
            verdict, why = 'open', HAND_OPEN[i]
        elif a1:
            # The whole of A1 is this tool's (the coordinator's split, 2026-10-03); DOUBTS are roofed as A1
            # and listed for the user.
            reading = r['reading'].get('indoors') or r['reading'].get('sky') or []
            quote = reading[2] if len(reading) > 2 and not str(reading[2]).startswith(('near:', 'flag', 'exit:')) else ''
            verdict, why = 'roof', 'proofreading class A1 (%s)%s' % (a1, ', "%s"' % quote if quote else '')
        elif (BUILD.search(name) or x['mob'] & SHOP_FLAGS) and not OPEN.search(name):
            verdict, why = 'undecided', 'not looked at'
        tag = 'A1' if a1 else 'town words'
        out.append({'id': i, 'key': key, 'area': area, 'name': name, 'verdict': verdict, 'why': why, 'tag': tag,
                    'doubt': i in DOUBTS})
    return out


def entry_note(o):
    return '%s: %s; %s): %s (%d, %s), a building: %s; roofed and indoors.' % (
        o['tag'], NOTE_HEAD, USER.replace('\\"', '"'), o['name'], o['id'], o['area'], o['why'])


def write(out):
    text = open(READINGS, encoding='utf-8').read()
    data = json.loads(text)
    rooms = data['rooms']
    head, sep, rest = text.partition('\t"rooms": {\n')
    body, sep2, tail = rest.partition('\n\t},\n\t"schema"')
    assert sep and sep2, 'readings.json: rooms block not found'
    # Split the rooms block into its entries, each kept as written.
    blocks = {}
    for chunk in re.split(r',\n(?=\t\t"[^"]+": \{)', body):
        key = re.match(r'\t\t"([^"]+)": \{', chunk).group(1)
        blocks[key] = chunk
    assert set(blocks) == set(rooms), 'readings.json: entries not split cleanly'
    # This tool's own entries are written afresh each run.
    for key in list(blocks):
        if NOTE_HEAD in str(rooms[key].get('note', '')) and set(rooms[key]) <= {'environment', 'sky', 'curated', 'note'}:
            del blocks[key]
            del rooms[key]
    for o in out:
        if o['verdict'] != 'roof' or not o['key']:
            continue
        fields = {'environment': 'interior'}
        if o['id'] in ROOFED_SKY:
            fields['sky'] = 'roofed'
        note = entry_note(o)
        own = rooms.get(o['key'])
        if own is not None:
            merged = dict(own)
            merged.update(fields)
            if NOTE_HEAD not in str(own.get('note', '')):
                merged['note'] = (str(own.get('note', '')) + ' ' + note).strip()
            blocks[o['key']] = '\t\t%s: %s' % (json.dumps(o['key']), dump(merged))
            continue
        entry = dict(fields)
        entry['curated'] = True
        entry['note'] = note
        blocks[o['key']] = '\t\t%s: %s' % (json.dumps(o['key']), dump(entry))
    new = head + sep + ',\n'.join(blocks[k] for k in sorted(blocks)) + sep2 + tail
    json.loads(new)
    open(READINGS, 'w', encoding='utf-8').write(new)


def dump(entry):
    lines = ['\t\t\t%s: %s' % (json.dumps(k), json.dumps(v, ensure_ascii=False)) for k, v in entry.items()]
    return '{\n' + ',\n'.join(lines) + '\n\t\t}'


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--write', action='store_true')
    ap.add_argument('--table', action='store_true')
    ap.add_argument('--list', default='')
    args = ap.parse_args()
    out = decide()
    counts = collections.defaultdict(collections.Counter)
    for o in out:
        counts[o['area']][o['verdict']] += 1
    if args.table:
        print('| Town (area) | Roofed | Left open | Undecided | Skipped |')
        print('|---|---:|---:|---:|---:|')
        for area in sorted(counts, key=lambda a: -sum(counts[a].values())):
            c = counts[area]
            print('| %s | %d | %d | %d | %d |' % (area, c['roof'], c['open'], c['undecided'], c['skip']))
    if args.list:
        for o in out:
            if o['verdict'] == args.list:
                print('%s\t%s\t%d\t%s\t%s\t%s' % (o['tag'], o['area'], o['id'], o['key'], o['name'], o['why']))
    if args.list == 'roof':
        print(collections.Counter(o['tag'] for o in out if o['verdict'] == 'roof'))
    if args.write:
        write(out)
        print('wrote', sum(1 for o in out if o['verdict'] == 'roof'), 'roofs to', READINGS)


if __name__ == '__main__':
    main()
