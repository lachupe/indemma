#!/usr/bin/env python3
"""The neighbourhood tool (FEAT.226; spec: reading v2 re-check 2026-11-12, section 4): h_rel, name_facts, and the objects
hill, perch, fall, trench, patch (and FEAT.227's crest, saddle, vantage: land_crest.py), written as work files (gitignored, deterministic, ids as MMapper ids).

  python3 -m bake.surface.land_compile [--map=<xml>] --out=FILE [--calibration=FILE]

Writes OUT (the objects), room_land.json.gz beside it (per room: h_rel, objects, roles, name_facts, the land reading's form and rock
(FEAT.289: land_world.form_row(), rock_row()), sides merged lc > sd-2 > rr-6, edges n/e/s/w: walk, smooth, face or open; see land_edges.py), and contradictions.txt beside it. Both json files are gitignored work files; `status` is "computed". The bake
compiles its own copy at the start of every run (compile_into(), world_bake.py): bake/land/landform_field.py reads it; the inputs (the map,
data/world/readings, the overlays' ceilings, places and land reading, data/vocab/landform_words.json) are bake/shared/manifest.py's, so bake/needs.py sees them.
"""
import argparse
import json
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))), 'tools'))
import land_calib  # noqa: E402
import land_crest  # noqa: E402
import land_edges  # noqa: E402
import land_falls  # noqa: E402
import land_heights  # noqa: E402
import land_hills  # noqa: E402
import land_looks  # noqa: E402
import land_names  # noqa: E402
import land_patch  # noqa: E402
import land_report  # noqa: E402
import land_sides  # noqa: E402
import land_trench  # noqa: E402
import land_world  # noqa: E402
from bake.shared.gzip_io import gzip_writer  # noqa: E402

INPUTS = {'readings': land_world.READINGS, 'ceilings': land_world.CEILINGS, 'places': land_world.PLACES,
          'lexicon': land_names.LEXICON, 'land': land_world.LAND}


def compile_world(rooms, bridges=(), surface=None, open_sides=None, not_canyon=(), not_crest=(), layout=None):
    """The work document for `rooms` ({id: Room}). `bridges`: the rooms drawn as a bridge or a deck (the settle's `bridges` and
    `decks`, the client's MapLayout.is_bridge()): a deck spans a canyon, never sinks in it (land_trench). `surface`: the settle's
    surface_ids (None without a settle): only a room on the land is a canyon's bed. A fall in no canyon is no body (FIX.493:
    the room stepping into it owns the drop, bake/side_plan/side_facts.py death_facts()). `not_canyon`: the hand's rooms that are never a canyon
    member (land_hand.json, bake/inputs/hand_readers.py read_land_extras()). `not_crest`: the hand's rooms that are never a crest room (the same file).
    `layout`: the drawn layout (land_world.read_drawn(): where the client draws the rooms); every reading that asks where a room stands
    or who stands beside it reads it, never MMapper's cells (route A, 2026-11-29). None: the rooms' own cells (a test's rooms)."""
    rooms, layout = land_world.on_layout(rooms, layout)
    h_rel, residual, hard = land_heights.solve(rooms)
    facts = land_names.facts_of(rooms)
    both, outdoor = land_heights.flat_gap_pairs(rooms)
    doc = {
        'status': 'computed', 'steps': [1, 2, 3, 4, 5, 6, 7], 'storey_fallback_m': land_heights.STOREY_FALLBACK_M,
        'counts': {'ud_pairs': len(hard), 'ud_pairs_z0': both, 'ud_pairs_z0_outdoor': outdoor,
                   'residual': len(residual), 'name_facts': len(facts)},
        'h_rel': {str(i): h for i, h in sorted(h_rel.items())}, 'residual': residual,
        'name_facts': {str(i): f for i, f in sorted(facts.items())},
        'hill': land_hills.hills(rooms, facts, h_rel), 'perch': {str(i): p for i, p in land_heights.perches(rooms).items()},
        'fall': land_falls.falls(rooms, facts, h_rel), 'trench': land_trench.trenches(rooms, facts, h_rel, bridges, surface, open_sides, not_canyon),
        'patch': land_patch.patches(rooms),
    }
    for kind in ('hill', 'perch', 'fall', 'trench', 'patch'):
        doc['counts'][kind] = len(doc[kind])
    doc['counts']['trench_parts'] = land_trench.census(doc['trench'])
    doc['crest'] = land_crest.crests(rooms, doc['hill'], h_rel, not_crest=not_crest, layout=layout)
    doc['saddle'] = land_crest.saddles(rooms)
    doc['vantage'] = land_crest.vantages(rooms, h_rel, layout)
    doc['counts']['crest'] = land_crest.census(doc['crest'], doc['saddle'], doc['vantage'])
    return doc


def bridges_of(settle):
    """{room id} drawn as a bridge or a deck by step 4's settle input (bake_facts_step.py's `bridges`, `decks`), or empty without one."""
    if not settle:
        return set()
    return {str(i) for i in settle.get('bridges') or ()} | {str(i) for i in settle.get('decks') or {}}


def surface_of(settle):
    """{room id} step 4's settle input lays on the land (bake_facts_step.py's `surface_ids`), None without one."""
    if not settle:
        return None
    return {str(i) for i in settle.get('surface_ids') or ()}


def compile_into(map_path, out, settle=None, spaces=None, found=None, allow_stale=False):
    """The bake's call (world_bake.py, at the start of every run): the objects for the map into OUT/landform_groups.json and
    OUT/room_land.json.gz, which bake/land/landform_field.py reads in every stage after; their inputs are the manifest's (bake/needs.py), the
    settle's bridges among them (`settle`), and the drawn layout the bake stamps (`spaces`, `found`: world_bake's --spaces and
    --found, bake/inputs/spaces.py client_spaces())."""
    from bake.land import landform_field
    from bake.inputs.hand_readers import read_land_extras
    from bake.side_plan.open_sides import hand_open_sides
    rooms = land_world.load(map_path)
    layout = land_world.read_drawn(map_path, spaces, found, allow_stale)
    doc = compile_world(rooms, bridges_of(settle), surface_of(settle), hand_open_sides()[0], read_land_extras()['not_canyon'],
                        not_crest=read_land_extras()['not_crest'], layout=layout)
    os.makedirs(out, exist_ok=True)
    dump(os.path.join(out, landform_field.GROUPS), doc)
    dump(os.path.join(out, landform_field.ROOMS), {'status': 'computed', 'rooms': land_sides.room_rows(rooms, doc, layout)})
    return '%d hills, %d rooms into %s' % (len(doc['hill']), len(rooms), out)


def dump(path, doc):
    stream = gzip_writer(path, 'wt') if path.endswith('.gz') else open(path, 'wt', encoding='utf-8')
    with stream as handle:
        json.dump(doc, handle, sort_keys=True, separators=(',', ':'))


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[1])
    ap.add_argument('--map', default=None)
    ap.add_argument('--out', required=True)
    ap.add_argument('--calibration', default=None, help='JSON rows (data/vocab/land_calibration.json)')
    ap.add_argument('--no-settle', action='store_true', help='leave out the settle_input pieces from the store')
    ap.add_argument('--spaces', default=None, help="a `found bake-input` file: the drawn layout (default: found.json's `bake`)")
    a = ap.parse_args(argv)
    from bake.shared import step_pieces
    from bake.shared.store import NoStore
    from bake.inputs.hand_readers import read_land_extras
    from bake.side_plan.open_sides import hand_open_sides
    rooms = land_world.load(a.map)
    layout = land_world.read_drawn(a.map, a.spaces)
    if a.no_settle:
        settle = None
    else:
        try:
            settle = step_pieces.document(step_pieces.SETTLE)
        except NoStore as error:
            sys.exit("no settle_input pieces (%s): release step 4 writes them (or pass --no-settle)" % error)
        if not settle:
            sys.exit("no settle_input pieces in the store: release step 4 writes them (or pass --no-settle)")
    doc = compile_world(rooms, bridges_of(settle), surface_of(settle), hand_open_sides()[0], read_land_extras()['not_canyon'],
                        not_crest=read_land_extras()['not_crest'], layout=layout)
    inputs = dict(INPUTS)
    inputs['map'] = a.map or land_world.store_paths.map_path()
    doc['provenance'] = land_report.provenance(inputs)
    doc['provenance']['land_rooms'] = sum(1 for r in rooms.values() if r.land is not None)
    out_dir = os.path.dirname(a.out)
    dump(a.out, doc)
    rows = land_sides.room_rows(rooms, doc, layout)
    dump(os.path.join(out_dir, 'room_land.json.gz'), {'status': 'computed', 'provenance': doc['provenance'], 'rooms': rows})
    found = land_report.contradictions(rooms, doc)
    found['edge_vs_sd2'] = land_edges.disagreements(rooms, rows)
    edge_counts = land_edges.counts(rows)
    text = land_report.render(found)
    if a.calibration:
        rows = land_calib.calibrate(doc, rooms, a.calibration)
        text += '\n## calibration\n' + '\n'.join('%s %s: %s' % ({True: 'PASS', False: 'FAIL', None: 'skip'}[r['ok']], r['id'], r['msg'])
                                                  for r in rows) + '\n'
        print('calibration', {k: sum(1 for r in rows if r['ok'] is v) for k, v in (('pass', True), ('fail', False), ('skip', None))})
    with open(os.path.join(out_dir, 'contradictions.txt'), 'w', encoding='utf-8') as handle:
        handle.write(text)
    print(json.dumps(doc['counts'], sort_keys=True), 'edges', json.dumps(edge_counts, sort_keys=True), 'looks', json.dumps(land_looks.counts(rows), sort_keys=True), 'contradictions', {k: len(v) for k, v in found.items()})


if __name__ == '__main__':
    main()
