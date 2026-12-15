"""Step 8 of land_compile (FEAT.226): the contradiction report (a text file beside the outputs) and the provenance.

Contradictions are things the inputs say that cannot all be true; each is a line the user can look at, none is fixed here:
  height     an up/down or stated-rise edge the solved heights break (land_heights residual)
  name       a room named for a form whose land shape (land_world.form(), lc-3) that form cannot be (a hill on a canyon floor)
  fall       a fall whose bottom is not below its top
  trench     a trench whose floor is not below its rims
  wall_exit  a land reading `wall` side on a direction that has an exit
  edge_vs_sd2  a face (land_edges) on a side an sd-2 reading calls open or flat (review rows)
"""
import hashlib
import os

from bake.surface.land_world import form as land_form

LOW_FORMS = ('trench_floor', 'gully', 'valley_floor', 'hollow', 'riverbank', 'shore')
NAME_CLASH = {'hill': LOW_FORMS, 'ridge': LOW_FORMS, 'trench': ('hilltop', 'ridge', 'downs'), 'canyon': ('hilltop', 'ridge', 'downs')}


def digest(path):
    """sha256 (first 16 hex) of a file, or None when it is absent."""
    try:
        h = hashlib.sha256()
        with open(path, 'rb') as handle:
            for block in iter(lambda: handle.read(1 << 20), b''):
                h.update(block)
        return h.hexdigest()[:16]
    except OSError:
        return None


def provenance(paths):
    """{name: digest} over input files (a dict name -> path) and a name for each readings file under a directory path."""
    out = {}
    for name, path in sorted(paths.items()):
        if os.path.isdir(path):
            for f in sorted(os.listdir(path)):
                if f.endswith(('.jsonl.gz', '.json')):
                    out[name + '/' + f] = digest(os.path.join(path, f))
        else:
            out[name] = digest(path)
    return out


def contradictions(rooms, doc):
    """{category: [text lines]} as described above."""
    found = {'height': [], 'name': [], 'fall': [], 'trench': [], 'wall_exit': []}
    for r in doc['residual']:
        found['height'].append('%d %s %d: %s wants %+.1f m, solved %+.1f m (%s -> %s)' % (
            r['a'], r['kind'], r['b'], r['kind'], r['wanted_m'], r['got_m'], rooms[r['a']].name, rooms[r['b']].name))
    for i, facts in sorted((int(k), v) for k, v in doc['name_facts'].items()):
        land = land_form(rooms[i])
        for form in facts['forms']:
            if land in NAME_CLASH.get(form, ()):
                found['name'].append('%d "%s" names %s (%s) but reads land shape %s' % (i, rooms[i].name, form, facts['words'][form], land))
    for f in doc['fall']:
        top, bottom = doc['h_rel'].get(str(f['top'])), doc['h_rel'].get(str(f['bottom']))
        if f['partner'] and top is not None and bottom is not None and (top < bottom or (top == bottom and f['partner'] == 'ud')):
            found['fall'].append('%s top %d is not above bottom %d' % (f['rooms'], f['top'], f['bottom']))
    for t in doc['trench']:
        if t['rims'] and t['depth_m'] <= 0:
            found['trench'].append('%s rims %s are not above the floor (depth %.1f m)' % (t['members'][:4], t['rims'][:4], t['depth_m']))
    for room in rooms.values():
        for letter, v in ((room.land or {}).get('sides') or {}).items():
            if isinstance(v, list) and v and v[0] == 'wall' and letter in room.exs:
                found['wall_exit'].append('%d "%s" has a land reading wall %s with an exit' % (room.id, room.name, letter))
    return found


def render(found, limit=200):
    lines = ['# land_compile contradictions', '']
    lines += ['%-10s %d' % (k, len(v)) for k, v in found.items()]
    for k, v in found.items():
        lines += ['', '## %s (%d)' % (k, len(v))] + v[:limit] + (['... and %d more' % (len(v) - limit)] if len(v) > limit else [])
    return '\n'.join(lines) + '\n'
