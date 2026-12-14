#!/usr/bin/env python3
"""The one way a tool builds and writes a shipped overlay layer (ARCH.21).

A generated layer (data/overlays/readings_*.json and the like) is an envelope: `schema`, `world`, the empty sections
the tool does not fill, and the `rooms` / `spaces` it does, with a `_comment` saying which tool wrote it. The schema
number is `OverlaySchema.SCHEMA` in src/shared/map/overlay_schema.gd; this module holds the same number and
tests/test_overlay_layer.py asserts the two agree. `write_layer()` writes the canonical form (indent 1, keys sorted,
non-ASCII kept, one trailing newline) through a temporary file and an atomic replace, so a stopped run never leaves
half a layer.
"""
import hashlib
import json
import os

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

SCHEMA = 3
WORLD = 'mume'
# The sections of the envelope a tool may leave empty.
SECTIONS = ('terrain', 'regions', 'areas', 'spaces', 'rooms')


def layer(comment, rooms=None, spaces=None, **sections):
    """The envelope: `comment` (a string, the list of lines, or None for none), the `rooms` and `spaces` given, every other section
    empty; `sections` fills one of SECTIONS (terrain=, regions=, areas=) or adds a key of its own (pandora=)."""
    out = {} if comment is None else {'_comment': comment}
    out.update(schema=SCHEMA, world=WORLD)
    for name in SECTIONS:
        out[name] = {}
    out['rooms'] = {} if rooms is None else rooms
    out['spaces'] = {} if spaces is None else spaces
    out.update(sections)
    return out


def text(data):
    """The canonical text of a layer, with its trailing newline."""
    return json.dumps(data, ensure_ascii=False, indent=1, sort_keys=True) + '\n'


def write_layer(path, data):
    """Writes `data` to `path` in the canonical form, atomically (a temporary file beside it, then os.replace)."""
    temporary = path + '.tmp'
    with open(temporary, 'w', encoding='utf-8') as handle:
        handle.write(text(data))
    os.replace(temporary, path)


# --- The laid-out form of a hand layer (OverlayIO.layout() in src/shared/map/overlay_io.gd, ARCH.30) ---------------------------
# A line for each section, entry and field of an entry; a room's `place`, `fingerprints`, `props`, `add` and `hand` one
# item to a line when they hold more than one; in `spaces` an entry that says one thing stays on its line whole. Keys
# sorted. tests/data/layer_layout.txt is the golden both writers are tested against (tests/test_overlay_layer.py,
# tests/found_tool_smoke.gd).
GROUPS = ('terrain', 'regions', 'areas', 'rooms', 'spaces')
SPREAD_FIELDS = ('place', 'fingerprints', 'props', 'add', 'hand')


def inline(value):
    """A value on one line, keys sorted, a space after each separator (OverlayIO.inline())."""
    return json.dumps(value, ensure_ascii=False, separators=(', ', ': '), sort_keys=True)


def layout_entry(entry):
    """One entry of a section, a field to a line (OverlayIO.layout_entry()); the text starts at its opening brace."""
    if not entry:
        return '{}'
    lines = []
    for field in sorted(entry):
        value = entry[field]
        text = inline(value)
        if field in SPREAD_FIELDS and isinstance(value, dict) and len(value) > 1:
            parts = ['\t\t\t\t%s: %s' % (json.dumps(key, ensure_ascii=False), inline(value[key])) for key in sorted(value)]
            text = '{\n' + ',\n'.join(parts) + '\n\t\t\t}'
        elif field in SPREAD_FIELDS and isinstance(value, list) and len(value) > 1:
            text = '[\n' + ',\n'.join('\t\t\t\t' + inline(item) for item in value) + '\n\t\t\t]'
        lines.append('\t\t\t%s: %s' % (json.dumps(field, ensure_ascii=False), text))
    return '{\n' + ',\n'.join(lines) + '\n\t\t}'


def layout_block(section, id, entry):
    """The text of one entry as the section holds it: `\t\t"id": {...}` (OverlayIO.layout_section()'s line), no comma."""
    laid = inline(entry)
    if isinstance(entry, dict) and not (section == 'spaces' and len(entry) <= 1):
        laid = layout_entry(entry)
    return '\t\t%s: %s' % (json.dumps(id, ensure_ascii=False), laid)


def layout(file):
    """A layer as OverlayIO.layout() lays it out, with its trailing newline."""
    lines = []
    for key in sorted(file):
        value = file[key]
        if key in GROUPS and isinstance(value, dict):
            if value:
                text = '{\n' + ',\n'.join(layout_block(key, id, value[id]) for id in sorted(value)) + '\n\t}'
            else:
                text = '{}'
        else:
            text = inline(value)
        lines.append('\t%s: %s' % (json.dumps(key, ensure_ascii=False), text))
    return '{\n' + ',\n'.join(lines) + '\n}\n'


def inputs_digest(input_files, map_path=None, readings_dir=None, root=None):
    """{'digest', 'files': {name: sha256}} of a generated layer's inputs: the reading files the layers read (room_reading.reading_files: the stored room readings, not the other readings beside
    them), each of `input_files`
    (paths under `root`) and, where given, the map. Kept in the layer's header (`inputs`) and compared with the tree by its freshness test
    (FIX.738: the materials; FIX.755: the light), so an input changed without the tool run again is caught. Each file is summed by
    manifest.code_sha(), the bake's one rule for a code sum: a Python module by its syntax tree without docstrings, a script without its
    comments, the found layer by its view, any other file by its bytes; a docstring or comment edit leaves the digest."""
    from bake.shared import manifest
    root = root or ROOT
    files = {}

    def add(name, path):
        files[name] = manifest.code_sha(path)
    if readings_dir:
        from bake.inputs import room_reading
        for path in room_reading.reading_files([readings_dir]):
            add(os.path.relpath(path, root), path)
    for rel in input_files:
        if os.path.exists(os.path.join(root, rel)):
            add(rel, os.path.join(root, rel))
    if map_path and os.path.exists(map_path):
        from bake.shared import map_seed
        files['map:' + map_seed.file_name(map_path)] = map_seed.file_digest(map_path)
    return {'digest': hashlib.sha256(json.dumps(files, sort_keys=True).encode()).hexdigest(), 'files': files}
