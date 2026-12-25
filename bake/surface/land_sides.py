"""Step 8 of land_compile (FEAT.226): `sides` merged per room, lc > sd-2 > rr-6, and the room_land.json.gz rows.

sides: {letter: {"src": "lc"|"sd-2"|"rr-6", "v": value}} - the first source that has the side wins, whole:
  lc    the land reading's side rows (Room.land "sides": {letter: [cut, kind, height, conf, quote]}, lc-3)
  sd-2  the stored sides reading (Room.sides: rows with a "side" word)
  rr-6  the room's `rises` mark for the side and a `blocked` feature row, when either is there
A row also carries the room's land shape `form` and rock `rock` with their source (land_world.form_row(), rock_row(); FEAT.289).
"""
from bake.surface import land_edges, land_heights, land_hills
from bake.surface import land_world
from bake.surface.land_world import LETTER_OF, form_row, rock_row


def lc_sides(room):
    """{letter: value} of the land reading's side rows (none for a room it never read)."""
    return {LETTER_OF.get(s, s): v for s, v in ((room.land or {}).get('sides') or {}).items()}


def rr6_sides(room):
    out = {}
    for row in (room.reading or {}).get('rises') or ():
        letter = LETTER_OF.get(row[0])
        if letter and row[1] != '=':
            out.setdefault(letter, {})['rise'] = row[1]
    for row in (room.reading or {}).get('features') or ():
        letter = LETTER_OF.get(row[1]) if row[0] == 'blocked' else None
        if letter:
            out.setdefault(letter, {})['blocked'] = row[2]
    return out


def merge(room):
    """The merged sides of one room."""
    out = {l: {'src': 'rr-6', 'v': v} for l, v in rr6_sides(room).items()}
    for row in room.sides or ():
        letter = LETTER_OF.get(row.get('side'))
        if letter:
            out[letter] = {'src': 'sd-2', 'v': {k: v for k, v in row.items() if k != 'side'}}
    for letter, v in lc_sides(room).items():
        out[letter] = {'src': 'lc', 'v': v}
    return dict(sorted(out.items()))


def summit_sides(rooms, layout, hills):
    tops = {i for hill in hills for i in hill['summits']}
    climbs = {(a, b) if gap > 0 else (b, a)
              for a, b, kind, gap in land_heights.edges(rooms) if kind == 'soft' and gap}
    for i in sorted(tops):
        sides = {}
        for letter in land_world.HORIZONTAL:
            for j in layout.beside(i, letter):
                if j == i or j not in rooms or not land_hills.summit_ground(rooms[j]) or (i, j) in climbs:
                    continue
                if j not in tops or (j, i) in climbs:
                    sides[str(j)] = 'below'
                elif j in rooms[i].exs.get(letter, ()):
                    sides[str(j)] = 'level'
        yield i, sides


def room_rows(rooms, doc, layout=None):
    """{id: {"h_rel", "objects", "roles", "name_facts", "form", "rock", "sides", "edges"}} for every room (edges: see land_edges, the
    neighbours where `layout` draws the rooms: land_world.read_drawn(); by default the rooms' own cells)."""
    rooms, layout = land_world.on_layout(rooms, layout)
    objects = {}

    def put(i, kind, n, role):
        objects.setdefault(i, {'objects': [], 'roles': []})
        objects[i]['objects'].append([kind, n])
        objects[i]['roles'].append(kind + ':' + role)

    for n, h in enumerate(doc['hill']):
        for i in h['members']:
            put(i, 'hill', n, 'summit' if i in h['summits'] else 'ridge' if i in h['ridge'] else 'member')
        for f in h['flanks']:
            put(f['room'], 'hill', n, 'flank_' + f['side'])
    for i, sides in summit_sides(rooms, layout, doc['hill']):
        objects[i]['summit_sides'] = sides
    for n, f in enumerate(doc['fall']):
        for i in f['rooms']:
            put(i, 'fall', n, 'top' if i == f['top'] else 'bottom' if i == f['bottom'] else 'alone')
    for n, t in enumerate(doc['trench']):
        for i in t['members']:
            put(i, 'trench', n, 'floor' if i in t['floors'] else 'member')
        for i in t['rims']:
            put(i, 'trench', n, 'rim')
    for n, p in enumerate(doc['patch']):
        edge = {e['room'] for e in p['edge']}
        for i in p['members']:
            put(i, 'patch', n, 'edge' if i in edge else 'inner')
    for i, p in doc['perch'].items():
        put(int(i), 'perch', 0, p['kind'])
    bodies = land_edges.bodies_of(doc)
    inbound = land_edges.inbound_of(rooms)
    out = {}
    for i, room in sorted(rooms.items()):
        row = {}
        if str(i) in doc['h_rel']:
            row['h_rel'] = doc['h_rel'][str(i)]
        row.update(objects.get(i) or {})
        if str(i) in doc['name_facts']:
            row['name_facts'] = doc['name_facts'][str(i)]
        for name, row_of in (('form', form_row), ('rock', rock_row)):
            value = row_of(room)
            if value:
                row[name] = value
        sides = merge(room)
        if sides:
            row = {**row, 'sides': sides}
        row['edges'] = land_edges.edges_of(room, rooms, layout, bodies, doc['name_facts'], inbound, doc['not_hill'])
        out[str(i)] = row
    return out
