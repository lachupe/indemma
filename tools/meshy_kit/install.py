#!/usr/bin/env python3
"""Installs a Meshy kit's items as Indemma props, from the kit's catalogue.

A catalogue (data/props/meshy_kits/<kit>.json) is the part of an import that needs judgement: what each split
item is, the name it is kept under, and which prop kinds of data/props/rules.json it draws. Everything else is
this tool's:

1. split the kit (tools/meshy_kit/split.py, with the catalogue's hand merges and drops), unless --split-dir
   names a split already made;
2. finish every catalogued item in Blender (tools/blender/meshy_finish.py, headless, at the machine's NICE): its triangles
   kept (never cut, decimated or remeshed: docs/current/model-process.md step 4; a model over 1.25 x its class's cap is
   refused, regenerate it), textures at most the catalogue's size, Meshy's smooth normals kept; written to the
   catalogue's folder under assets/props/ as <Name>.glb;
   Before any of it, every catalogued item must name where it is used (`target`, below), else the run stops and lists them.
3. measure each finished model and register it as a piece in data/props/imported_pieces.json, which NatureKit
   reads beside its own PIECES (path, width, depth, height; centred on its bounds); an item with a `way` (a stair
   model standing in for a built way) keeps it there, a spiral with where its treads start and how far they turn;
   a piece data/props/bridges.json names as a `model` gets its roadway's `walk` (tools/meshy_kit/bridge_walk.py);
4. give each assigned kind its new pieces in data/props/rules.json, rewriting only those kinds' blocks;
5. import the new files in Godot (./run.sh --headless --import), set their pictures to the import rule
   (texture_imports.compress_pictures) and import again; record every file with its size and hash
   in data/asset-provenance.json, under the catalogue's provenance id.

  tools/meshy_kit/install.py data/props/meshy_kits/rustic-timber-stone.json [--split-dir DIR] [--only 17,21]
      [--no-blender] [--no-import]

An item's `target` (a string or a list; or an item named in the catalogue's `assign`, which is a kind target) is where the
model is used: a rules.json kind, `kind` or `kind:appearance` (an object {"kind", "appearance", "culture": [...], "state": [...]}
also tags the model's entry in the piece's `any` list: PropLooks.matching_models()), or {"front": note} (a building front, picked
in bake/planes/building_fronts.py), {"kit": note} (a wall kit, tools/found_gd/rooms/wall_kit_rule.gd), {"hand": note, "rooms": [ids]} (a hand
line in data/overlays/layout_hand.json), or {"none": reason} (kept for a named later use; the reason is mandatory). Kinds are
written as before; for front, kit and hand the run prints a checklist of what the integrating session must still do (the tool
edits none of those files). An item's `class` (else the catalogue's; prop, module, building, tree, compound, gem) names its triangle cap; a `gem` names its
`study_target` (rock, compound, big_compound: GEM_TARGETS), the ceiling its place study set.

`picture_normals` (an item's, else the catalogue's; a size in pixels) gives a model whose source has no normal map one read from its own picture
(tools/meshy_kit/picture_normals.py), with --no-blender too; a model that has one keeps it.

--only redoes some items (their pieces and kinds), leaving the rest as installed. See docs/current/assets-and-models.md, "Meshy kits".

A `source_file` (the catalogue's, an item's) is a record of a file in the Meshy store (tools/store_paths.py: MESHY_STORE,
else storage/meshy beside the main checkout): {"path": "kits/rustic-timber-stone/kit.glb", "name": "kit.glb", "md5": ...,
"time": ..., "bytes": ...}, the last three written by tools/meshy_kit/stamp_sources.py where the file is. Before a
source is split it must be there and, when stamped, be that file (bytes, md5): otherwise the run stops and says which.
A plain path string, absolute too, is still read, with a warning. With --no-blender no source is opened, so none is
needed: the installed models are registered again, and a line says how many sources this machine's store lacks.
"""
import argparse, atexit, hashlib, json, os, pathlib, re, shutil, struct, subprocess, sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
from bake.shared.paths import ROOT, machine  # noqa: E402
BLENDER = os.environ.get('BLENDER') or machine('BLENDER_BIN')   # machine.conf BLENDER_BIN (tools/machine.sh)
PIECES_FILE = os.path.join(ROOT, 'data/props/imported_pieces.json')
RULES_FILE = os.path.join(ROOT, 'data/props/rules.json')
PROVENANCE_FILE = os.path.join(ROOT, 'data/asset-provenance.json')
sys.path.insert(0, os.path.join(ROOT, 'tools'))
from bake.shared import paths as store_paths
from bake.props.fields import STATES  # noqa: E402
from texture_imports import compress_pictures  # noqa: E402
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bridge_walk  # noqa: E402
import close_gaps  # noqa: E402
import picture_normals  # noqa: E402

# Triangle caps by class (docs/current/model-process.md step 4); a model is refused above CAP_SLACK times its cap.
# tree: a whole tree (FEAT.321 round 2, the batch notes of indemma-knowledge generations/image-batches/2026-11-19-trees.md: 10k goal, 12k cap); a small tree
# (holly) takes building's 8k.
CAPS = {'prop': 4000, 'module': 4000, 'building': 8000, 'tree': 12000, 'compound': 15000}
CAP_SLACK = 1.25
# A gem model (class `gem`, FEAT.324: one whole special place): its ceiling is the target its place study set (`study_target`, the item's or the
# catalogue's), a hard one, no slack. The ordinary building cap stays.
GEM_TARGETS = {'rock': 14000, 'compound': 20000, 'big_compound': 24000}
FREE_TARGETS = ('front', 'kit', 'hand')
CHECKLIST = {'front': 'pick it as a building front in bake/planes/building_fronts.py',
             'kit': 'add it as a wall kit in tools/found_gd/rooms/wall_kit_rule.gd',
             'hand': 'add a hand line in data/overlays/layout_hand.json'}


def source_path(value, catalogue, key):
    """The file a catalogue's `source_file` names, in the Meshy store, checked before it is used: there, and the file
    its record's stamp says (store_paths.source(), differs())."""
    store = store_paths.store('meshy')
    file, record = store_paths.source(value, store, f'{catalogue}: {key}')
    if not os.path.isfile(file):
        sys.exit(f'{catalogue}: {key}: ' + store_paths.missing_message(file, record, 'meshy') +
                 '\n  (--no-blender registers the installed models again without it)')
    wrong = store_paths.differs(record, file)
    if wrong:
        sys.exit(f'{catalogue}: {key}: not the source the catalogue names: {wrong}\n'
                 f'  (replaced on purpose? tools/meshy_kit/stamp_sources.py {catalogue} records the new file)')
    return file


def sources_here(cat):
    """(how many sources the catalogue names, those not in this machine's store)."""
    store = store_paths.store('meshy')
    paths = [v['path'] if isinstance(v, dict) else v for _, _, v in store_paths.sources(cat)]
    return len(paths), [p for p in paths if not os.path.isfile(p if store_paths.is_machine_path(p) else os.path.join(store, p))]


def portable(row):
    """A row written into data (a provenance entry), with any path into the Meshy store made relative to it, through
    lists and nested rows; prose keys are left as they are."""
    if isinstance(row, list): return [portable(v) for v in row]
    if not isinstance(row, dict): return row
    return {k: store_paths.relative(v, store_paths.store('meshy')) if k in store_paths.PATH_KEYS and isinstance(v, str)
            else portable(v) for k, v in row.items()}


def cap_problem(tris, item, cat, label):
    """Why a model of `tris` triangles is refused, or None: over CAP_SLACK times its class's cap (an item's `class`, else the
    catalogue's, else prop). Nothing is cut or decimated; a model past it is generated again."""
    klass = item.get('class', cat.get('class', 'prop'))
    if klass == 'gem':
        target = item.get('study_target', cat.get('study_target'))
        if target not in GEM_TARGETS:
            return f'{label}: a gem model names its study_target, one of {", ".join(GEM_TARGETS)} (got {target!r})'
        if tris > GEM_TARGETS[target]:
            return (f'{label}: {tris} triangles is over its study target {target} ({GEM_TARGETS[target]}); '
                    'regenerate it (never decimate: model-process.md step 4)')
        return None
    if klass not in CAPS: return f'{label}: class {klass!r} is none of {", ".join(CAPS)}'
    if tris > CAPS[klass] * CAP_SLACK:
        return (f'{label}: {tris} triangles is over {CAP_SLACK} x the {klass} cap of {CAPS[klass]} '
                f'({int(CAPS[klass] * CAP_SLACK)}); regenerate it (never decimate: model-process.md step 4)')
    return None


def target_entries(item):
    """An item's `target` as a list of entries (strings and objects)."""
    t = item.get('target', [])
    return [t] if isinstance(t, (str, dict)) else list(t)


def kind_target(entry):
    """(kind, appearance, tags) of a target entry that names a rules.json kind, else None."""
    if isinstance(entry, str):
        kind, _, look = entry.partition(':')
        return kind, look, {}
    if isinstance(entry, dict) and 'kind' in entry:
        return entry['kind'], entry.get('appearance', ''), {k: list(entry[k]) for k in ('culture', 'state') if k in entry}
    return None


def assigned_items(cat):
    """{kind: set of item numbers} the catalogue's `assign` gives pieces to."""
    out = {}
    for kind, specs in cat.get('assign', {}).items():
        for spec in (specs if isinstance(specs, list) else [specs]):   # a list: several looks of one kind
            for p in list(spec.get('pieces', [])) + list(spec.get('of', {}).values()):
                out.setdefault(kind, set()).update(p.get('items', [p.get('item')]))
    return out


def check_targets(cat, kinds, only=None):
    """(problems, checklist): every catalogued item (not skipped, in `only`) must say where it is used: a kind (its `target`, or
    named in `assign`), a front, a kit or a hand line with a note, or none with a reason. Problems stop the run before it does anything."""
    problems, todo = [], []
    assigned = assigned_items(cat)
    for key, item in cat['items'].items():
        n = int(key)
        if item.get('skip') or (only and n not in only): continue
        label = f"item {n} ({item.get('name', '?')})"
        entries = target_entries(item)
        if not entries and not any(n in used for used in assigned.values()):
            problems.append(f'{label}: no target (a kind, front, kit, hand, or none with a reason)')
            continue
        for e in entries:
            k = kind_target(e)
            if k:
                kind, _, tags = k
                if kind not in kinds: problems.append(f'{label}: target kind {kind!r} is not in rules.json')
                elif n not in assigned.get(kind, ()): problems.append(f"{label}: target kind {kind} is not given this item in the catalogue's `assign`")
                for st in tags.get('state', []):
                    if st not in STATES: problems.append(f'{label}: state {st!r} is none of {", ".join(STATES)}')
            elif isinstance(e, dict) and len(set(e) & set(FREE_TARGETS + ('none',))) == 1:
                way = next(iter(set(e) & set(FREE_TARGETS + ('none',))))
                if not str(e[way]).strip():
                    problems.append(f'{label}: target {way} needs ' + ('a reason' if way == 'none' else 'a short note of where'))
                elif way == 'hand' and not e.get('rooms'):
                    problems.append(f'{label}: target hand needs `rooms`, the room ids')
                elif way != 'none':
                    todo.append(f"{label}: {way}: {CHECKLIST[way]}: {e[way]}" + (f" (rooms {', '.join(map(str, e['rooms']))})" if way == 'hand' else ''))
            else:
                problems.append(f'{label}: unknown target {e!r}')
    return problems, todo


def bounds(path):
    """Width (x), height (y) and depth (z) of a GLB's meshes, read from the accessors' min and max."""
    f = open(path, 'rb').read()
    j = json.loads(f[20:20 + struct.unpack('<I', f[12:16])[0]])
    lo, hi = [1e9] * 3, [-1e9] * 3
    for mesh in j['meshes']:
        for prim in mesh['primitives']:
            a = j['accessors'][prim['attributes']['POSITION']]
            lo = [min(x, y) for x, y in zip(lo, a['min'])]; hi = [max(x, y) for x, y in zip(hi, a['max'])]
    return [round(h - l, 4) for l, h in zip(lo, hi)]


def spiral(path):
    """Where a spiral stair's treads start and how far they turn, in degrees of atan2(z, x) about its middle: the angle
    of the treads' middle in the lowest of twelve slices, and the signed turn from there to the highest. A model whose
    treads turn the other way from the built stair's is mirrored when placed (RoomWaysBuilder.way_model())."""
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    import numpy as np
    from split import read_glb
    j, _, acc = read_glb(path)
    P = np.concatenate([acc(p['attributes']['POSITION']) for m in j['meshes'] for p in m['primitives']]).astype(float)
    lo, hi = P.min(0), P.max(0)
    Q = P - [(lo[0] + hi[0]) / 2, 0, (lo[2] + hi[2]) / 2]
    r = np.hypot(Q[:, 0], Q[:, 2]); y = (Q[:, 1] - lo[1]) / (hi[1] - lo[1])
    angles = []
    for k in range(12):
        m = (y >= k / 12) & (y < (k + 1) / 12) & (r > 0.5 * r.max())
        if m.sum() >= 20: angles.append(np.degrees(np.arctan2(Q[m, 2].mean(), Q[m, 0].mean())))
    turn = sum((b - a + 180) % 360 - 180 for a, b in zip(angles, angles[1:]))
    return round(float(angles[0]), 1), round(float(turn), 1)


def flight(path):
    """Which way a straight flight climbs: the axis (x or z) along which the tops of its slices rise most, the way they
    rise (+1 or -1), its run and its width across in the model's units, and its steepness (height over run). The
    builder turns it to rise to +Z (RoomWaysBuilder.way_model())."""
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    import numpy as np
    from split import read_glb
    j, _, acc = read_glb(path)
    P = np.concatenate([acc(p['attributes']['POSITION']) for m in j['meshes'] for p in m['primitives']]).astype(float)
    lo, hi = P.min(0), P.max(0)
    best = None
    for axis, k in (('x', 0), ('z', 2)):
        bins = np.clip(((P[:, k] - lo[k]) / (hi[k] - lo[k]) * 10).astype(int), 0, 9)
        tops = np.array([P[bins == b, 1].max() if (bins == b).any() else np.nan for b in range(10)])
        ok = ~np.isnan(tops)
        slope = np.polyfit(np.arange(10)[ok], tops[ok], 1)[0]
        if best is None or abs(slope) > abs(best[1]): best = (axis, slope, k)
    axis, slope, k = best
    run = float(hi[k] - lo[k]); across = float(hi[2 - k] - lo[2 - k])
    return {'run_axis': axis, 'rise_toward': 1 if slope > 0 else -1, 'run': round(run, 4), 'across': round(across, 4),
            'slope': round(float(hi[1] - lo[1]) / run, 3)}


def triangles(path):
    f = open(path, 'rb').read()
    j = json.loads(f[20:20 + struct.unpack('<I', f[12:16])[0]])
    return sum(j['accessors'][p['indices']]['count'] // 3 for m in j['meshes'] for p in m['primitives'])


def write_json(path, data):
    with open(path, 'w', encoding='utf-8') as o:
        o.write(json.dumps(data, indent='\t', ensure_ascii=False) + '\n')


def kind_span(text, kind):
    """Start and end of a kind's block ("kind": {...}) in rules.json, matched brace by brace outside strings."""
    m = re.search(r'\n\t\t"%s": \{' % re.escape(kind), text)
    if not m: return None
    i = m.end() - 1; depth = 0; in_str = False; esc = False
    while True:
        c = text[i]
        if in_str:
            if esc: esc = False
            elif c == '\\': esc = True
            elif c == '"': in_str = False
        elif c == '"': in_str = True
        elif c == '{': depth += 1
        elif c == '}':
            depth -= 1
            if depth == 0: return m.start() + 1, i + 1
        i += 1


def entry_name(entry):
    return entry['piece'] if isinstance(entry, dict) else entry


def tagged(catalogue, n, kind, name):
    """The `any` entry of item `n`'s model `name` in kind `kind`: the name, or {"piece", "culture", "state"} where the item's target
    for that kind carries tags (PropLooks.matching_models())."""
    for e in target_entries(catalogue['items'][str(n)]):
        k = kind_target(e)
        if k and k[0] == kind and k[2]: return {'piece': name, **k[2]}
    return name


def assign_kinds(catalogue, pieces_of, only):
    text = open(RULES_FILE, encoding='utf-8').read()
    kit = catalogue['kit']
    steps = [(kind, spec) for kind, specs in catalogue.get('assign', {}).items() for spec in (specs if isinstance(specs, list) else [specs])]
    for kind, spec in steps:
        kinds = json.loads(text)['kinds']   # each step reads the kinds as the one before wrote them
        used = [n for p in list(spec.get('pieces', [])) + list(spec.get('of', {}).values()) for n in p.get('items', [p.get('item')])]
        if only and not any(u in only for u in used): continue
        if kind not in kinds: sys.exit(f'rules.json has no kind {kind}')
        new = dict(kinds[kind])
        if spec.get('mode') == 'appearance':
            # A culture's or a word's look of one piece among a kind's several (MapProps.place(): an appearance's `of`,
            # by the name of the kind's piece it swaps): {"mode": "appearance", "appearance": "dwarven",
            # "of": {"pickaxe": {"item": 4}}}. The kind's own pieces and its other appearances stay.
            looks = dict(new.get('appearances', {}))
            look = dict(looks.get(spec['appearance'], {}))
            of = dict(look.get('of', {}))
            # A look with its own size (the dwarven furniture at 0.735 of a Man's) sizes what it swaps in: an `of` that
            # repeats the size would stand the model at another (FIX.589: a dwarven bench 1.99 long at a Man's 2.0).
            sized = [k for k in ('height', 'width', 'tallest') if k in look]
            for name, p in spec['of'].items():
                clash = [k for k in sized if k in p]
                if clash: sys.exit(f'{kind}:{spec["appearance"]} sets its own {", ".join(clash)}; its `of` {name} must not set it again')
                of[name] = {'piece': pieces_of[p['item']], **{k: v for k, v in p.items() if k != 'item'}}
            look['of'] = of; looks[spec['appearance']] = look; new['appearances'] = looks
            pieces = new['pieces']
        elif spec.get('mode') == 'add':
            # Another kit's models beside the kind's own: each named piece of the kind gains them in its `any` list
            # (PropLooks.any_piece(): one per room and slot by a stable hash), its size and place kept.
            pieces = [dict(p) for p in new['pieces']]
            for p in spec['pieces']:
                at = p.get('index', 0)
                old = pieces[at]
                pool = list(old.get('any', [old['piece']] if 'piece' in old else []))
                for n in p.get('items', [p.get('item')]):
                    if pieces_of[n] not in [entry_name(m) for m in pool]: pool.append(tagged(catalogue, n, kind, pieces_of[n]))
                old['any'] = pool
                old.setdefault('piece', entry_name(pool[0]))
                # Limits for models of unlike shapes (`widest`, `tallest`: MapProps.kit_piece()) and the like.
                old.update({k: v for k, v in p.items() if k not in ('index', 'item', 'items')})
        else:
            pieces = []
            own = set(pieces_of.values())
            for at, p in enumerate(spec['pieces']):
                if 'procedural' in p:
                    # A built shape kept beside the kit's model, as written (a hearth's fire in the model's firebox).
                    pieces.append(dict(p)); continue
                items = p.get('items', [p.get('item')])
                q = {'piece': pieces_of[items[0]]}
                # Other kits' models at this place (their `"mode": "add"`) stay when this kit is installed again.
                old = new['pieces'][at] if at < len(new['pieces']) else {}
                others = [m for m in old.get('any', []) if entry_name(m) not in own] if old.get('piece') == q['piece'] else []
                if len(items) > 1 or others: q['any'] = [tagged(catalogue, n, kind, pieces_of[n]) for n in items] + others
                q.update({k: v for k, v in p.items() if k not in ('item', 'items')})
                pieces.append(q)
        new['pieces'] = pieces
        note = f"Drawn by the Meshy kit {kit} (data/props/meshy_kits/{kit}.json): {spec.get('why', '')}".strip()
        comment = str(new.get('_comment', ''))
        if spec.get('mode') in ('add', 'appearance'):
            note = f"Also the Meshy kit {kit}'s ({spec.get('why', '')})".strip()
            comment = re.sub(r' ?Also the Meshy kit %s\'s \(.*?\)' % re.escape(kit), '', comment)
        else:
            comment = re.sub(r' ?Drawn by the Meshy kit .*$', '', comment)
        new['_comment'] = (comment + ' ' + note).strip()
        new = {'_comment': new.pop('_comment'), **new}
        start, end = kind_span(text, kind)
        # {"kind": {...}} at the kinds' depth: each line one tab deeper than json.dumps puts it
        block = json.dumps({kind: new}, indent='\t', ensure_ascii=False).split('\n')[1:-1]
        text = text[:start] + '\n'.join('\t' + line for line in block) + text[end:]
        print(f'kind {kind}: {", ".join(str(q.get("any", q.get("piece", q.get("procedural")))) for q in pieces)}')
    json.loads(text)
    open(RULES_FILE, 'w', encoding='utf-8').write(text)


def merge_files(recorded, seen):
    """The pack's file records after a run: those seen on disk, and the recorded ones for files this worktree cannot see
    (a worktree where the packs are not pulled would otherwise drop every other item's files)."""
    now = {f['path']: f for f in seen}
    kept = [f for f in recorded if f['path'] not in now and not os.path.exists(os.path.join(ROOT, f['path']))]
    return sorted(kept + seen, key=lambda f: f['path'])


def keep_order(pieces, original, prefix):
    """The pieces in the file's own order; a new piece goes after the last piece of its kit (same prefix), else last."""
    ordered = {k: pieces[k] for k in original if k in pieces}
    for new in sorted(set(pieces) - set(original)):
        keys = list(ordered)
        at = max((i for i, k in enumerate(keys) if k.startswith(prefix)), default=len(keys) - 1) + 1
        ordered = dict(list(ordered.items())[:at] + [(new, pieces[new])] + list(ordered.items())[at:])
    return ordered


def record_provenance(catalogue, dest):
    data = json.load(open(PROVENANCE_FILE, encoding='utf-8'))
    prov = portable(dict(catalogue['provenance']))
    files = []
    own = tuple(item['name'] + suffix for item in catalogue['items'].values() for suffix in ('.', '_Image_'))
    for name in sorted(os.listdir(os.path.join(ROOT, dest))):
        # Only this catalogue's files: a folder may hold another's (the stairs share assets/props/meshy-stairs).
        if name.endswith('.import') or not name.startswith(own): continue
        path = os.path.join(ROOT, dest, name)
        files.append({'path': f'{dest}/{name}', 'bytes': os.path.getsize(path),
                      'sha256': hashlib.sha256(open(path, 'rb').read()).hexdigest()})
    old = next((p for p in data['packs'] if p['id'] == prov['id']), {})
    prov['imported'] = dest; prov['files'] = merge_files(old.get('files', []), files)
    prov['notes'] = list(prov.get('notes', [])) + [
        f"Split, finished and registered by tools/meshy_kit/install.py from data/props/meshy_kits/{catalogue['kit']}.json."]
    packs = [p for p in data['packs'] if p['id'] != prov['id']]
    packs.append(prov); data['packs'] = packs
    write_json(PROVENANCE_FILE, data)
    print(f'provenance {prov["id"]}: {len(files)} files seen, {len(prov["files"])} recorded')


def whole_dir():
    """A scratch folder (store_paths.scratch(), removed at exit) for one whole-model split."""
    folder = store_paths.scratch_dir('meshy_kit_')
    atexit.register(shutil.rmtree, folder, True)
    return folder


def main():
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    ap.add_argument('catalogue')
    ap.add_argument('--split-dir', help='use this split instead of splitting the kit again')
    ap.add_argument('--only', help='item numbers to redo, e.g. 17,21')
    ap.add_argument('--no-blender', action='store_true', help='keep the finished models already installed')
    ap.add_argument('--no-import', action='store_true', help='skip the Godot import and the provenance hashes')
    a = ap.parse_args()
    cat = json.load(open(a.catalogue, encoding='utf-8'))
    only = {int(x) for x in a.only.split(',')} if a.only else None
    problems, checklist = check_targets(cat, json.load(open(RULES_FILE, encoding='utf-8'))['kinds'], only)
    if problems:
        sys.exit(f'{a.catalogue}: nothing done; every item must name where it is used:\n  ' + '\n  '.join(problems) +
                 '\n  (target: a rules.json kind, or {"front"|"kit"|"hand": note}, or {"none": reason}; see the header of tools/meshy_kit/install.py)')
    dest = cat['dest']; os.makedirs(os.path.join(ROOT, dest), exist_ok=True)

    split_dir = a.split_dir
    if not split_dir and not a.no_blender and cat.get('source_file'):
        split_dir = store_paths.scratch_dir('meshy_kit_')
        atexit.register(shutil.rmtree, split_dir, True)
        cmd = [sys.executable, os.path.join(ROOT, 'tools/meshy_kit/split.py'),
               source_path(cat['source_file'], a.catalogue, 'source_file'), split_dir,
               cat['kit'].replace('-', '_')]
        for m in cat.get('split', {}).get('merge', []): cmd += ['--merge', m]
        for d in cat.get('split', {}).get('drop', []): cmd += ['--drop', str(d)]
        if 'metallic' in cat.get('split', {}): cmd += ['--metallic', str(cat['split']['metallic'])]
        subprocess.run(cmd, check=True, stdout=subprocess.DEVNULL)
    if a.no_blender:
        named, absent = sources_here(cat)
        if absent:
            print(f'note: {len(absent)} of {named} sources are not in this machine\'s store '
                  f'({store_paths.store("meshy")}); not needed with --no-blender', file=sys.stderr)
    index = {}
    if split_dir and os.path.exists(os.path.join(split_dir, 'index.json')):
        index = {it['n']: it for it in json.load(open(os.path.join(split_dir, 'index.json')))['items']}
    if not a.no_blender:
        # Single models in one catalogue (a set of stairs): an item with a source_file of its own is that file, split
        # alone (origin at the bottom centre, its own atlas); its largest part, should Meshy have left crumbs beside it.
        for key, item in cat['items'].items():
            n = int(key)
            if 'source_file' not in item or item.get('skip') or (only and n not in only): continue
            own = os.path.join(split_dir or whole_dir(), f'item{n}')
            cmd = [sys.executable, os.path.join(ROOT, 'tools/meshy_kit/split.py'),
                   source_path(item['source_file'], a.catalogue, f'items.{key}.source_file'), own, f'item{n}', '--whole']
            if 'metallic' in item: cmd += ['--metallic', str(item['metallic'])]
            subprocess.run(cmd, check=True, stdout=subprocess.DEVNULL)
            parts = json.load(open(os.path.join(own, 'index.json')))['items']
            biggest = max(parts, key=lambda it: it['triangles'])
            index[n] = dict(biggest, file=os.path.join(own, biggest['file']))

    # No decimation: the finish keeps the model's triangles, so a source over its class's cap is refused before anything is written.
    over = [m for key, item in cat['items'].items() if not item.get('skip') and (not only or int(key) in only) and int(key) in index and not a.no_blender
            for m in [cap_problem(index[int(key)]['triangles'], item, cat, f"item {key} ({item['name']})")] if m]
    if over: sys.exit(f'{a.catalogue}: nothing done:\n  ' + '\n  '.join(over))

    reg = json.load(open(PIECES_FILE, encoding='utf-8')) if os.path.exists(PIECES_FILE) else \
        {'_comment': 'Pieces brought in by tools/meshy_kit/install.py; NatureKit.entry_of() reads them beside its PIECES. docs/meshy-kits.md.', 'pieces': {}}
    original_order = list(reg['pieces'])
    pieces_of = {}
    for key, item in cat['items'].items():
        n = int(key)
        piece = cat['piece_prefix'] + item['piece']
        pieces_of[n] = piece
        if item.get('skip') or (only and n not in only): continue
        out = f"{dest}/{item['name']}.glb"
        if not a.no_blender:
            if n not in index: sys.exit(f'item {n} is not in the split (merged or dropped?)')
            src = index[n]['file'] if os.path.isabs(index[n]['file']) else os.path.join(split_dir, index[n]['file'])
            if item.get('gaps', cat.get('gaps', False)):
                # Tiles that look inwards turned round and the missing ones laid in (tools/meshy_kit/close_gaps.py): a roof.
                whole = os.path.join(whole_dir(), os.path.basename(src))
                close_gaps.close_file(src, whole)
                src = whole
            cmd = ['nice', '-n', store_paths.nice(), BLENDER, '-b', '--factory-startup', '-P',
                   os.path.join(ROOT, 'tools/blender/meshy_finish.py'), '--', '--input', src,
                   '--output', os.path.join(ROOT, out), '--texture', str(item.get('texture', cat.get('texture', 1024))),
                   '--smooth']
            # A model Meshy remeshed (its item's `source_file`): flat-faced, its vertices split along thousands of
            # texture seams, and about 2 units high whatever went in. `weld` joins them, `angle` smooths across edges
            # flatter than it (180: all), `height` stands it that tall again (a kit's item at the kit's own size).
            if item.get('weld', cat.get('weld', False)): cmd += ['--weld']
            # `mute` tones a hue band down (meshy_finish.py --mute: an orange oak, a bright green crown).
            # `lift` brightens a dark texture (meshy_finish.py --lift): a room's palette multiplies a prop's colours by
            # its rock's grey, and a dark piece comes out black in Moria (the archway of skulls).
            for key in ('angle', 'height', 'tall', 'lift', 'mute'):
                if key in item or key in cat: cmd += ['--' + key, str(item.get(key, cat.get(key)))]
            r = subprocess.run(cmd, capture_output=True, text=True)
            if r.returncode != 0 or not os.path.exists(os.path.join(ROOT, out)):
                sys.exit(f'Blender failed on item {n}:\n{r.stdout[-2000:]}\n{r.stderr[-2000:]}')
        if item.get('picture_normals', cat.get('picture_normals')):
            picture_normals.give(pathlib.Path(ROOT, out), int(item.get('picture_normals', cat.get('picture_normals'))))
        w, h, d = bounds(os.path.join(ROOT, out))
        before = reg['pieces'].get(piece, {})
        reg['pieces'][piece] = {'path': f'res://{out}', 'width': max(w, d), 'depth': min(w, d), 'height': h,
                                'centre': True, 'kit': cat['kit'], 'item': n, 'what': item['what']}
        reg['pieces'][piece].update({key: before[key] for key in ('drawn', 'plant', 'base') if key in before})
        if 'footprint_of' in item:
            # A second model of a piece already installed (a lighter set of a kit's trees): it takes that piece's
            # measured footprint, so whatever plants either by its width and height plants both alike. Refused when
            # the model's own differs by more than a twentieth: then it is not the same shape.
            first = reg['pieces'].get(item['footprint_of'])
            if first is None: sys.exit(f"item {n}: footprint_of names {item['footprint_of']}, which is not installed")
            for key, own in (('width', max(w, d)), ('depth', min(w, d)), ('height', h)):
                if abs(own - first[key]) > 0.05 * first[key]:
                    sys.exit(f"item {n} ({piece}): its {key} {own} is not {item['footprint_of']}'s {first[key]}")
                reg['pieces'][piece][key] = first[key]
            reg['pieces'][piece]['footprint_of'] = item['footprint_of']
        if 'entrance' in item:
            # A model that may draw a portal's way in (EntranceModels): the looks it stands for.
            reg['pieces'][piece]['entrance'] = dict(item['entrance'])
        # A model that hangs from its top (PropSlots.model_hangs(): a piece with a `hang` height hangs it there), and the
        # fire one holds (MapProps.kit_piece(), as FIRE_PIECES: kind, width, height, at).
        # `painted_light`: whether a flame or glow is painted into the model; such a model never stands for an unlit thing.
        # `tree`: a tree, whose trunk and not its whole crown keeps the ways clear where it is scattered (NatureKit.is_kit_tree()).
        # `ground_line`: the share of its height over its lowest point where the land meets it (WayModel.ground_line()).
        # `sink`: metres a scattered piece is sunk so its thin base disc lies under the land (the maker measures it).
        # `earthen`: a doorway set in turf, sunk into the land and drawn in a mound (PortalIcon's earthen, HillDoor).
        for key in ('lod', 'hangs', 'fire', 'tree', 'far_copy', 'ground_line', 'earthen', 'sink', 'mouth', 'painted_light'):
            if key in item: reg['pieces'][piece][key] = item[key]
        if 'spec' in item:
            # A gem model made to a spec (tools/gem_spec.py spec ROW): measured and checked before any row is written. A FAIL stops the
            # install unless the item's `spec_accept` says why it stands (a plug or a turn the row will take).
            import gem_spec
            spec = item['spec'] if isinstance(item['spec'], dict) else json.load(open(os.path.join(ROOT, item['spec']), encoding='utf-8'))
            quarters, spec_rows, spec_fails = gem_spec.check(spec, gem_spec.measure(os.path.join(ROOT, out), item.get('gem')))
            print(f"item {n} ({piece}) against its spec, best at {quarters} quarter turn(s): {spec_fails} FAIL(s)\n" + gem_spec.table(spec_rows))
            if spec_fails and not item.get('spec_accept'):
                sys.exit(f"item {n} ({piece}): the model fails its spec; fix it (a plug, a turn, a regeneration) or say why in `spec_accept`")
        if 'gem' in item:
            # A model seated whole in a socket (FEAT.287, data/overlays/gems_hand.json): its gem block, copied so the bake never opens
            # the model: `size` [width, depth] of its footprint, `floor` the walking floor over its bottom, `sink` how far a sunk base
            # goes into its bed, `doors` its doorways' bearings at turn 0, `spots` its marked spots [east, up, north] (`top`: an atop room).
            reg['pieces'][piece]['gem'] = dict(item['gem'])
        if 'way' in item:
            # A stair that stands in for a built way (RoomWaysBuilder.way_model()): its kind, materials and fit.
            way = dict(item['way'])
            if way.get('kind') == 'winding':
                way['bottom_angle'], way['turn'] = spiral(os.path.join(ROOT, out))
            elif way.get('kind') == 'stairs':
                way.update(flight(os.path.join(ROOT, out)))
            reg['pieces'][piece]['way'] = way
        if piece in bridge_walk.bridge_pieces():
            bridge_walk.record(reg['pieces'][piece])
        tris = triangles(os.path.join(ROOT, out))
        over = cap_problem(tris, item, cat, f'item {n} ({piece})')
        if over: print('warning: ' + over, file=sys.stderr)   # an item installed before the rule, registered again by --no-blender
        print(f'{piece}: {out}, {tris} triangles, {max(w, d):.3f} x {h:.3f}')
    reg['pieces'] = keep_order(reg['pieces'], original_order, cat['piece_prefix'])
    write_json(PIECES_FILE, reg)
    assign_kinds(cat, pieces_of, only)
    if checklist: print('still to do by the integrating session:\n  ' + '\n  '.join(checklist))
    if not a.no_import:
        godot_import = lambda: subprocess.run([os.path.join(ROOT, 'run.sh'), '--headless', '--import'], cwd=ROOT,
                                              check=False, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        godot_import()
        # Godot extracts each model's pictures with lossless .import settings; the rule (tools/texture_imports.py, FEAT.148)
        # wants them VRAM-compressed with mipmaps, and store.sh push refuses a picture that breaks it (FIX.588).
        for item in cat['items'].values():
            model = pathlib.Path(ROOT, dest, f"{item['name']}.glb")
            if model.exists(): compress_pictures(model)
        godot_import()
        record_provenance(cat, dest)


if __name__ == '__main__':
    main()
