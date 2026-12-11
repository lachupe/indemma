#!/usr/bin/env python3
"""Adopt visually reviewed generic category images and rebuild their runtime index."""
import argparse
import datetime
import json
import html
from pathlib import Path
import shutil

import item_artwork
import small_pictures

import os
import sys
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # the project, for the package bake
from bake.shared import paths as store_paths  # noqa: E402
ROOT = Path(store_paths.ROOT)
MANIFEST = Path('assets/items/default-batch.json')
INDEX = Path('assets/items/defaults/index.json')


def rebuild(root):
    manifest = json.loads((root / MANIFEST).read_text())
    kinds = {}
    for entry in manifest['entries']:
        record = json.loads((root / entry['record']).read_text())
        if record.get('selected_image'):
            kinds[record['category'] + '/' + record['kind']] = {
                'path': 'res://' + record['selected_image'], 'record': entry['record']}
    categories = {}
    for category, kind in manifest['representatives'].items():
        if category + '/' + kind in kinds:
            categories[category] = kinds[category + '/' + kind]
    index = {'schema': 1, 'generic': True, 'kinds': kinds, 'categories': categories,
             'fallback': categories.get('misc', {})}
    item_artwork.write(root, INDEX, index)
    cards = []
    for identity, entry in sorted(kinds.items()):
        url = '../../' + entry['path'].removeprefix('res://')
        record = '../../' + entry['record']
        label = html.escape(identity)
        cards.append(f'<article><h2>{label}</h2><a href="{url}"><img class="large" src="{url}" alt="{label}"></a>'
                     f'<div><img width="64" height="64" src="{url}" alt=""><img width="24" height="24" src="{url}" alt=""></div>'
                     f'<a href="{record}">Prompt and metadata</a></article>')
    gallery = root / 'assets/items/defaults-gallery.html'
    gallery.parent.mkdir(parents=True, exist_ok=True)
    gallery.write_text('<!doctype html><meta charset="utf-8"><title>Generic item defaults</title>'
                       '<style>body{background:#20252a;color:#ddd;font:16px system-ui;margin:24px}'
                       'main{display:grid;grid-template-columns:repeat(auto-fit,minmax(240px,1fr));gap:16px}'
                       'article{background:#30363c;padding:16px;border-radius:8px}h2{font-size:16px}'
                       '.large{width:100%;height:240px;object-fit:contain}a{color:#aad6ff}</style>'
                       '<h1>Generic item defaults</h1><p>Ordinary placeholders; specific item art takes priority. '
                       'Preview at source, 64px and 24px. <a href="gallery.html">Named item gallery</a></p><main>'
                       + ''.join(cards) + '</main>')



def adopt(root, identity, source):
    manifest = json.loads((root / MANIFEST).read_text())
    entry = next(e for e in manifest['entries'] if e['id'] == identity)
    record = json.loads((root / entry['record']).read_text())
    version = len(record['versions']) + 1
    relative = Path('assets/items/defaults') / identity / f'v{version:03}.png'
    destination = root / relative
    destination.parent.mkdir(parents=True, exist_ok=True)
    if destination.exists():
        raise ValueError('Refusing to replace an existing default image')
    metadata = {'id': identity, 'generic': True, 'category': record['category'],
                'kind': record['kind'], 'image': str(relative), 'record': entry['record'],
                'version': version, 'image_prompt': record['image_prompt'],
                'tool': 'built-in image_gen', 'at': datetime.date.today().isoformat(),
                'source_file': str(source.resolve())}
    temporary = destination.with_suffix('.tmp')
    shutil.copyfile(source, temporary)
    try:
        item_artwork.png_metadata(temporary, metadata)
        full = temporary.read_bytes()
        small_pictures.keep_original(root, relative, full)
        temporary.write_bytes(small_pictures.shrink(full, small_pictures.ITEM_LIMIT))
        temporary.replace(destination)
    finally:
        temporary.unlink(missing_ok=True)
    item_artwork.write(root, relative.with_suffix('.json'), metadata)
    record['versions'].append(metadata)
    record['selected_image'] = str(relative)
    record['image_status'] = 'generated'
    item_artwork.write(root, entry['record'], record)
    rebuild(root)
    print(destination)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--root', type=Path, default=ROOT)
    parser.add_argument('identity')
    parser.add_argument('--source', type=Path, required=True)
    args = parser.parse_args()
    adopt(args.root, args.identity, args.source)


if __name__ == '__main__':
    main()
