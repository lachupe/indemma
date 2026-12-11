#!/usr/bin/env python3
"""Find installed models by what they are (skill indemma-curate-rooms, "Match a picture to our assets"): reuse first.
The pieces part of `tools/assets.py find` (ADR 0197), which adds the library's files, things, requests and keep/ jobs.

A curator reading a scene picture or a room's words lists the things in it ("a long feast table", "a wall lantern"), then
asks which models we already have for each, and looks at their pictures beside the new one before asking for a model.

    python3 tools/asset_find.py feast table                 every installed piece whose name, kit or `what` has all words
    python3 tools/asset_find.py lantern --culture dwarven   only kits of that culture (a catalogue's `culture`)
    python3 tools/asset_find.py throne --sheet OUT.jpg      also a contact sheet of the hits' source pictures
    python3 tools/asset_find.py tongs --deep                 also search the models' prompts (thing records)

Each hit: the piece key (what a hand line or rules.json names), its kit and culture, the kinds and looks of
data/props/rules.json that draw it (none: installed, placed by nothing), its `what` (the short description, in
data/props/imported_pieces.json from its catalogue) and its source picture in the
picture library (data/images/library.json, found through the thing record of its model) when one is known.
"""
from __future__ import annotations

import argparse
import glob
import json
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from bake.shared import paths  # noqa: E402
ROOT = paths.ROOT


def load(rel):
    return json.load(open(os.path.join(ROOT, rel), encoding='utf-8'))


def kit_cultures():
    out = {}
    for f in glob.glob(os.path.join(ROOT, 'data/props/meshy_kits/*.json')):
        d = json.load(open(f, encoding='utf-8'))
        culture = str(d.get('culture', ''))
        # A few catalogues hold a sentence there; a culture is one word.
        out[str(d.get('kit', os.path.basename(f)[:-5]))] = culture if re.fullmatch(r'[a-z_]+', culture) else ''
    return out


def drawn_by(kinds):
    """piece -> ['kind', 'kind:look', ...] from rules.json (pieces, their `any` lists and the looks' pieces)."""
    out = {}

    def note(piece, where):
        out.setdefault(piece, [])
        if where not in out[piece]:
            out[piece].append(where)

    def walk(node, where):
        if isinstance(node, dict):
            for key in ('piece',):
                if isinstance(node.get(key), str):
                    note(node[key], where)
            for entry in node.get('any', []) if isinstance(node.get('any'), list) else []:
                note(entry['piece'] if isinstance(entry, dict) else str(entry), where)
            for value in node.values():
                walk(value, where)
        elif isinstance(node, list):
            for value in node:
                walk(value, where)

    for kind, spec in kinds.items():
        if not isinstance(spec, dict):
            continue
        walk(spec.get('pieces', []), kind)
        for look, piece in (spec.get('appearances') or {}).items():
            walk(piece, f'{kind}:{look}')
    return out


def pictures_by_asset():
    """asset path -> (its source picture id, its prompts' text) from the thing records."""
    out = {}
    for f in glob.glob(os.path.join(ROOT, 'data/things/*/*.json')):
        d = json.load(open(f, encoding='utf-8'))
        pics = [p['id'] for p in d.get('pictures', []) if p.get('id')]
        prompts = ' '.join(str(p.get(k, '')) for p in d.get('prompts', []) for k in ('picture', 'model', 'quote'))
        for m in d.get('models', []):
            asset = (m.get('installed') or {}).get('asset')
            if asset:
                out[asset] = (pics[-1] if pics else '', prompts)
    return out


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    ap.add_argument('words', nargs='+')
    ap.add_argument('--culture', help="only kits of this culture (dwarven, elven, mannish, orcish ...)")
    ap.add_argument('--limit', type=int, default=40)
    ap.add_argument('--deep', action='store_true', help='also search the models\' prompts (thing records); every prompt of a\n'
                    'culture shares its style words, so ask for the object\'s own words')
    ap.add_argument('--sheet', help='write a contact sheet of the hits\' source pictures here')
    a = ap.parse_args(argv)
    data = load('data/props/imported_pieces.json')
    pieces = data.get('pieces', data)
    cultures = kit_cultures()
    draws = drawn_by(load('data/props/rules.json')['kinds'])
    pics = pictures_by_asset()
    words = [w.lower() for w in a.words]
    hits = []
    for key, p in pieces.items():
        if not isinstance(p, dict):
            continue
        kit = str(p.get('kit', ''))
        culture = cultures.get(kit, '')
        asset = str(p.get('path', '')).replace('res://', '')
        pic, prompts = pics.get(asset, ('', ''))
        text = ' '.join([key, kit, str(p.get('what', '')), prompts if a.deep else '']).lower().replace('_', ' ')
        if not all(re.search(r'\b' + re.escape(w), text) for w in words):
            continue
        if a.culture and culture != a.culture:
            continue
        hits.append((key, kit, culture, draws.get(key, []), str(p.get('what', '')), pic))
    for key, kit, culture, by, what, pic in hits[:a.limit]:
        print(f"{key}  [{kit}{'/' + culture if culture else ''}]  drawn by: {', '.join(by) or 'NOTHING (unplaced)'}")
        if what:
            print(f'    {what[:160]}')
        if pic:
            print(f'    picture: {pic}')
    print(f'{len(hits)} hits' + (f' (first {a.limit})' if len(hits) > a.limit else ''))
    if a.sheet and hits:
        from PIL import Image, ImageDraw
        images = paths.store('images')
        shown = [h for h in hits[:a.limit] if h[5]]
        size, cols = 256, 6
        sheet = Image.new('RGB', (cols * size, max(1, (len(shown) + cols - 1) // cols) * (size + 18)), 'white')
        draw = ImageDraw.Draw(sheet)
        for n, (key, *_rest, pic) in enumerate(shown):
            found = [f for f in glob.glob(os.path.join(images, pic + '.*')) if f.endswith(('.png', '.jpg', '.jpeg', '.webp'))]
            if not found:
                continue
            im = Image.open(found[0]).convert('RGB')
            im.thumbnail((size, size))
            x, y = (n % cols) * size, (n // cols) * (size + 18)
            sheet.paste(im, (x, y + 18))
            draw.text((x + 3, y + 3), key, fill='black')
        sheet.save(a.sheet, quality=85)
        print(f'sheet: {a.sheet} ({len(shown)} pictures)')
    return 0


if __name__ == '__main__':
    sys.exit(main())
