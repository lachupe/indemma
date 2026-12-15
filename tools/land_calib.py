"""land_compile --calibration=FILE (FEAT.226): the calibration rows of reading-v2 DESIGN.md 3.6 that this tool can check.

FILE is JSON `{"rows": [{"id", "check", ...}]}` (data/vocab/land_calibration.json holds the rows). Checks, each over the
compiled document (rows with another `check`, e.g. "skip", are listed as skipped, never failed):
  trench_together {rooms, min_members}   all rooms are members of one trench of at least min_members
  trench_floor    {floor, rims, drop_m}  floor is a floor, rims are its rims, h_rel(first rim) - h_rel(floor) > drop_m
  fall_pair       {rooms}                the two rooms are one fall with a partner, the higher above the lower
  fall_alone      {room, side}           a fall with no partner, water leaving by side
  patch_edge      {room, density}        an edge room of a patch, density class as given
  hill_flank      {summit, side}         the room is a summit of a hill with a flank on the side and no exit there
  perch           {room, min_gap_m}      a perch above its parent by at least min_gap_m
"""
import json


def _find(items, room, key='members'):
    return next((x for x in items if room in x[key]), None)


def run_row(row, doc, rooms):
    """(ok, message) for one row."""
    kind = row['check']
    h = doc['h_rel']
    if kind == 'trench_together':
        t = _find(doc['trench'], row['rooms'][0])
        if not t or any(r not in t['members'] for r in row['rooms']):
            return False, 'not one trench'
        return len(t['members']) >= row.get('min_members', 1), '%d members' % len(t['members'])
    if kind == 'trench_floor':
        t = _find(doc['trench'], row['floor'])
        if not t or row['floor'] not in t['floors'] or any(r not in t['rims'] for r in row['rims']):
            return False, 'floor %s rims %s' % (t and t['floors'], t and t['rims'])
        drop = h[str(row['rims'][0])] - h[str(row['floor'])] if str(row['floor']) in h else None
        return drop is not None and drop > row['drop_m'], 'drop %s m' % drop
    if kind == 'fall_pair':
        f = _find(doc['fall'], row['rooms'][0], 'rooms')
        if not f or row['rooms'][1] not in f['rooms'] or not f['partner']:
            return False, 'not a pair'
        return h.get(str(f['top']), 0) > h.get(str(f['bottom']), 0), 'top %s bottom %s' % (f['top'], f['bottom'])
    if kind == 'fall_alone':
        f = _find(doc['fall'], row['room'], 'rooms')
        return bool(f) and f['partner'] is None and f['side'] == row['side'], str(f)
    if kind == 'patch_edge':
        p = _find(doc['patch'], row['room'])
        edge = bool(p) and row['room'] in {e['room'] for e in p['edge']}
        from bake.surface.land_patch import density_class
        return edge and density_class(rooms[row['room']]) == row['density'], 'edge %s' % edge
    if kind == 'hill_flank':
        hill = _find(doc['hill'], row['summit'])
        ok = bool(hill) and row['summit'] in hill['summits'] and {'room': row['summit'], 'side': row['side']} in hill['flanks']
        return ok and row['side'][0] not in rooms[row['summit']].exs, 'summits %s' % (hill and hill['summits'])
    if kind == 'perch':
        p = doc['perch'].get(str(row['room']))
        return bool(p) and p['gap_m'] >= row['min_gap_m'], str(p)
    return None, 'skipped'


def calibrate(doc, rooms, path):
    """[{"id", "ok": True|False|None, "msg"}] over the file's rows; a row naming a room the map lacks is skipped."""
    with open(path, encoding='utf-8') as handle:
        rows = json.load(handle)['rows']
    out = []
    for row in rows:
        ids = [x for k in ('rooms', 'room', 'floor', 'summit') for x in (row.get(k) if isinstance(row.get(k), list) else [row.get(k)])
               if isinstance(x, int)]
        if row['check'] not in RUNNABLE or any(i not in rooms for i in ids):
            out.append({'id': row['id'], 'ok': None, 'msg': 'skipped: ' + row.get('note', 'room absent or no check')})
            continue
        ok, msg = run_row(row, doc, rooms)
        out.append({'id': row['id'], 'ok': ok, 'msg': msg})
    return out


RUNNABLE = ('trench_together', 'trench_floor', 'fall_pair', 'fall_alone', 'patch_edge', 'hill_flank', 'perch')
