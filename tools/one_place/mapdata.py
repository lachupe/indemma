# The S-18 probe (docs/current/map-knowledge.md, "The dynamic rules"): reads the map (MUME_MAP, default tools/store_paths.py map) and
# data/overlays/found.json with no Godot. survey.py: which spaces S-18 would merge (from found.json, approximate);
# diff_summary.py [RUN_DIR]: the places a found run made, from .found/. Scratch goes to build/.
import json, pickle, os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
from bake import paths as store_paths
from bake import mapxml
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, '../..'))
CACHE = os.path.join(ROOT, 'build', 'one_place_map.pkl')  # scratch, gitignored
DIRS = {'north': (0, 1, 0), 'south': (0, -1, 0), 'east': (1, 0, 0), 'west': (-1, 0, 0), 'up': (0, 0, 1), 'down': (0, 0, -1)}


def found():
    return json.load(open(os.path.join(ROOT, 'data/overlays/found.json')))


def load():
    if os.path.exists(CACHE):
        return pickle.load(open(CACHE, 'rb'))
    rooms = {}
    for m in mapxml.rooms_of(store_paths.map_path()):
        r = {'id': m.id, 'name': m.name, 'sid': m.server, 'area': m.area, 'terrain': m.terrain,
             'xyz': (m.x, m.y, m.z), 'desc': m.desc, 'align': m.align,
             'loadflags': list(m.loadflags), 'mobflags': list(m.mobflags), 'contents': m.contents,
             'exits': [{'dir': ex.dir, 'to': list(ex.to), 'flags': list(ex.flags), 'door': list(ex.doorflags)}
                       for ex in m.exits]}
        rooms[r['id']] = r
    # The overlay's keys (bake/keys.py overlay_keys(), FIX.915): the server id, else the map id.
    key = {i: ('mume:' + r['sid']) if r['sid'] else 'mm:' + str(i) for i, r in rooms.items()}
    tomap = {k: i for i, k in key.items() if k}
    data = {'rooms': rooms, 'key': key, 'tomap': tomap}
    pickle.dump(data, open(CACHE, 'wb'))
    return data


def resolve(d, k):
    if k.startswith('mm:'):
        return k.split(':', 1)[1]
    return d['tomap'].get(k)
