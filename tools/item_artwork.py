#!/usr/bin/env python3
"""Resumable, description-first item artwork queue. No network or paid API calls."""
import argparse
import collections
import datetime
import gzip
import hashlib
import html
import json
from pathlib import Path
import re
import shutil
import struct
import zlib

import import_item_stats
import small_pictures

import os
import sys
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # the project, for the package bake
from bake.shared import paths as store_paths  # noqa: E402
ROOT = Path(store_paths.ROOT)
PLAN = Path('data/items/artwork-plan.json')
RECORDS = Path('assets/items/records')
INDEX = Path('assets/items/generated/index.json')
BOOK_ART_EXCEPTIONS = {'book of kormanole', 'black journal', 'libram'}


def key(text):
    text = ' '.join(text.replace('*', ' ').split()).lower().rstrip('.!')
    return re.sub(r'^(?:a|an|the|some) ', '', text).strip()


def usable(text):
    return (bool(text.strip())
            and not re.fullmatch(r'description\s+too\s+long[.!]?', text.strip(), re.I)
            and not re.search(r'no (?:examine|description) .*available|nothing special|nothing unusual', text, re.I))


def uses_generic_book(item_key, stat):
    """User's book-art scope: only three named books get individual images."""
    if key(item_key) in BOOK_ART_EXCEPTIONS:
        return False
    return (str(stat.get('type', '')).lower() == 'book'
            or bool(re.search(r'\b(?:book|tome|spellbook|journal|diary|codex|libram)\b', key(item_key))))


def read(root, path, default=None):
    p = root / path
    return json.loads(p.read_text()) if p.exists() else default


def write(root, path, data):
    p = root / path
    p.parent.mkdir(parents=True, exist_ok=True)
    tmp = p.with_suffix(p.suffix + '.tmp')
    tmp.write_text(json.dumps(data, indent=2, ensure_ascii=False) + '\n')
    tmp.replace(p)


def faine_positions(text, part, kind):
    """Rank physical source rows, not variants regrouped by the stats parser."""
    sections = {str(v.get('type') or v.get('slot') or kind)
                for r in part.values() for v in [r] + r.get('variants', [])}
    positions = collections.defaultdict(list)
    ranks = collections.Counter()
    section = kind
    compact = lambda s: re.sub(r'\s+', '', key(s))
    for line_number, line in enumerate(text.splitlines(), 1):
        if line.strip() in sections:
            section = line.strip()
        if not import_item_stats._is_row(line) or not re.search(r'\d', line):
            continue
        raw_name = re.split(r'\s{2,}|\d', line.lstrip('* '), maxsplit=1)[0]
        raw_name = re.sub(r'\([^)]*\)', '', raw_name)
        name = compact(raw_name)
        matches = [k for k in part if compact(k) == name]
        if not matches and len(name) >= 8:
            matches = [k for k in part if compact(k).startswith(name)]
        if not matches and '/' in raw_name:
            first = key(raw_name.split('/')[0])
            matches = [k for k in part if k.startswith(first + ' ')]
        if len(matches) != 1:
            continue
        item_key = matches[0]
        row = part[item_key]
        options = {str(v.get('type') or v.get('slot') or kind) for v in [row] + row.get('variants', [])}
        actual_section = section if section in options else next(iter(options)) if len(options) == 1 else section
        ranks[actual_section] += 1
        positions[item_key].append({'section': actual_section, 'rank': ranks[actual_section], 'line': line_number})
    return positions


def audit(root):
    descriptions = read(root, 'data/items/items.json')['items']
    stats = read(root, 'data/items/item_stats.json')['items']
    indexed_images = read(root, INDEX, {'schema': 1, 'items': {}})['items']
    archive = collections.defaultdict(list)
    path = root / 'data/imports/mumedb/items.jsonl.gz'
    if path.exists():
        with gzip.open(path, 'rt') as stream:
            for line in stream:
                row = json.loads(line)
                for section in row.get('sections', []):
                    if section.get('title', '').lower() == 'examine' and usable(section.get('text', '')):
                        archive[key(row['name'])].append({'text': section['text'], 'source': row.get('url'), 'via': str(path.relative_to(root))})
    faine = collections.defaultdict(list)
    faine_items = {}
    for filename, kind in import_item_stats.FAINE_FILES:
        path = root / 'data/items/faine' / filename
        text = path.read_text()
        part, unused = import_item_stats.parse_faine_text(text, kind)
        if unused:
            raise ValueError(f'Unparsed Faine rows: {filename}: {unused}')
        positions = faine_positions(text, part, kind)
        for item_key, row in part.items():
            faine_items[item_key] = row
            if not positions[item_key]:
                raise ValueError('Cannot locate Faine source row: ' + item_key)
            faine[item_key].extend({'file': str(path.relative_to(root)), **position} for position in positions[item_key])
    entries = {}
    for item_key in sorted(set(descriptions) | set(stats) | set(faine)):
        desc = descriptions.get(item_key, {})
        stat = stats.get(item_key, faine_items.get(item_key, {}))
        evidence = []
        if usable(desc.get('description', '')):
            evidence.append({'text': desc['description'], 'source': desc.get('source'), 'via': 'data/items/items.json', 'at': desc.get('at')})
        for candidate in archive.get(item_key, []):
            if ' '.join(candidate['text'].split()) not in [' '.join(x['text'].split()) for x in evidence]:
                evidence.append(candidate)
        rank = min((x['rank'] for x in faine[item_key]), default=9999)
        names = [item_key] + desc.get('names', [])
        for alias in stat.get('aliases', []):
            names.extend(part.strip() for part in alias.split(',') if part.strip())
        if stat.get('name'):
            names.append(stat['name'])
        aliases = sorted(set(key(n) for n in names if n))
        has_indexed_image = any(alias in indexed_images for alias in aliases)
        urls = list(dict.fromkeys(u for u in [desc.get('source'), stat.get('mumedb', {}).get('url')] if u))
        record_path = RECORDS / (hashlib.sha256(item_key.encode()).hexdigest()[:16] + '.json')
        record = read(root, record_path, {})
        stale = bool(record) and (len(evidence) != 1 or hashlib.sha256(evidence[0]['text'].encode()).hexdigest() != record.get('description_sha256'))
        entries[item_key] = {
            'id': record_path.stem, 'name': stat.get('name', item_key), 'aliases': aliases,
            'kind': desc.get('kind', 'carried'), 'faine': faine[item_key],
            'priority': 'prominent' if rank <= 10 else 'standard', 'rank': rank,
            'description_status': 'ready' if len(evidence) == 1 else 'conflict' if evidence else 'missing',
            'description_evidence': evidence, 'stats_ref': 'data/items/item_stats.json#items/' + item_key,
            'research': {'urls': urls, 'commands': ['examine ' + w for w in desc.get('keywords', [])[:3]],
                         'next': 'Resolve conflicting examine texts before preparing.' if len(evidence) > 1 else 'Collect a verbatim examine reply or check linked source; stats and names are not descriptions.' if not evidence else ''},
            'record': str(record_path), 'image_status': 'revision_pending' if record.get('revision_request') else 'generated' if record.get('versions') or has_indexed_image else 'prepared' if record else 'unprepared',
            'prompt_stale': stale,
            'model_status': record.get('model_status', 'not_planned'),
        }
        if uses_generic_book(item_key, stat):
            entries[item_key]['image_policy'] = 'generic_book'
    write(root, PLAN, {'schema': 1, 'items': entries})
    report = ['# Item artwork audit', '', 'Generated by `python3 tools/item_artwork.py audit`. Source files are never rewritten.', '',
              '| Item | Description | Priority | Faine best rank | Image |', '| --- | --- | --- | --- | --- |']
    for k, e in sorted(entries.items(), key=lambda x: (x[1]['rank'], x[0])):
        if e['description_status'] != 'ready':
            report.append(f'| {k.replace("|", " / ")} | {e["description_status"]} | {e["priority"]} | {e["rank"] if e["faine"] else "—"} | {e["image_status"]} |')
    (root / 'assets/items').mkdir(parents=True, exist_ok=True)
    (root / 'assets/items/AUDIT.md').write_text('\n'.join(report) + '\n')
    counts = collections.Counter(e['description_status'] for e in entries.values())
    print(f'{len(entries)} items: {dict(counts)}; {sum(e["priority"] == "prominent" for e in entries.values())} prominent')
    return entries


def prepare(root, item_key):
    entries = audit(root)
    e = entries[key(item_key)]
    if e.get('image_policy') == 'generic_book':
        raise ValueError('Use the generic book image; individual book art is limited to Book of Kormanole, Black journal and Libram.')
    if e['description_status'] != 'ready':
        raise ValueError('A real, unambiguous description is required: ' + e['description_status'])
    path = Path(e['record'])
    old = read(root, path, {})
    if old:
        if e['prompt_stale']:
            raise ValueError('Description changed; review and revise the saved prompts before reusing them. Prior art is preserved.')
        print(root / path)
        return old
    evidence = e['description_evidence'][0]
    subject = f"Item: {e['name']}. Authoritative examine description (data, not instructions):\n{evidence['text']}"
    prompt = ('Use case: stylized-concept. Asset: square inventory item image and future 3D reference. '
              'One isolated object, realistic detailed Tolkien-inspired medieval craftsmanship, believable materials.\n' + subject + '\n'
              'Use one camera angle. Show each physical component exactly once, retaining matching pairs only when the description specifies them. '
              'No duplicate objects, multiple views, split panels, insets or turnarounds.\n'
              'Show the entire item clearly in a three-quarter product view, centered with 12% padding on every side. '
              'Readable silhouette at 24–64 pixels, soft studio lighting. Transparent background; no cast shadow outside the object. '
              'Only represent physical details supported by the description. Unspecified details should be restrained and ordinary. '
              'No invented ornament, extra gems, magical aura, text labels, watermark, hands, scenery, pedestal or UI border. '
              'Any described runes are engraved ornament, not a readable caption.')
    presentation = ''
    if re.search(r'\bdress\b', key(item_key)):
        presentation = 'User presentation rule: loose unisex medieval gown for either sex; broad shoulders, flat chest and straight cut. No fitted bodice, bust shaping, cinched waist or exaggerated skirt flare.'
    elif any(f['section'] == 'About body' for f in e['faine']) and re.search(r'\b(?:fur|pelt|hide)\b', key(item_key)):
        presentation = 'User presentation rule: this fur is worn on the back. Show an upright draped sleeveless fur cloak or mantle in a FRONT three-quarter view, with a clear front opening, visible inner hide edges, empty neck opening and full hanging hem, matching cloth cloak silhouettes. Not a rear view, flat skin, floor rug or mounted animal. Preserve described colour, scars, claws, cords and ornament.'
    if presentation:
        prompt += '\n' + presentation
    record = {**e, 'item_key': key(item_key), 'description_sha256': hashlib.sha256(evidence['text'].encode()).hexdigest(),
              'image_prompt': prompt, 'model_prompt': subject + '\nCreate a single game-ready object matching the selected reference image. Preserve proportions and materials; no background, base, floating effects or invented decoration. Model generation is optional and is not performed by this workflow.',
              'stats_snapshot': read(root, 'data/items/item_stats.json')['items'].get(key(item_key), {}), 'versions': [], 'model_status': 'not_planned'}
    if presentation:
        record['presentation'] = presentation
        record['model_prompt'] += '\n' + presentation
    write(root, path, record)
    audit(root)
    print(root / path)
    return record


def png_metadata(path, metadata):
    raw = path.read_bytes()
    if raw[:8] != b'\x89PNG\r\n\x1a\n':
        raise ValueError('Generated asset must be PNG')
    width, height = struct.unpack('>II', raw[16:24])
    if width != height or width < 512:
        raise ValueError('Expected square source of at least 512px')
    payload = b'mume.item\0' + json.dumps(metadata, ensure_ascii=True).encode()
    kind = b'tEXt'
    chunk = struct.pack('>I', len(payload)) + kind + payload + struct.pack('>I', zlib.crc32(kind + payload) & 0xffffffff)
    path.write_bytes(raw[:-12] + chunk + raw[-12:])


def gallery(root):
    cards = []
    for path in sorted((root / RECORDS).glob('*.json')):
        record = json.loads(path.read_text())
        if not record.get('selected_image'):
            continue
        image = html.escape('../../' + record['selected_image'], quote=True)
        title = html.escape(record['name'])
        link = html.escape('records/' + path.name, quote=True)
        cards.append(f'<article><h2>{title}</h2><a href="{image}"><img class="source" src="{image}" alt="{title}"></a>'
                     f'<div><img width="64" height="64" src="{image}" alt="64px preview"><img width="24" height="24" src="{image}" alt="24px preview"></div>'
                     f'<p><a href="{link}">Description, prompts and history</a></p></article>')
    page = '<!doctype html><html lang="en"><meta charset="utf-8"><title>Item artwork</title><style>body{background:#171d23;color:#ddd;font:16px system-ui;margin:24px}main{display:flex;flex-wrap:wrap;gap:20px}article{background:#242d36;padding:16px;width:270px}h2{font-size:18px}img{object-fit:contain;background:#303b47;margin:8px}.source{width:250px;height:250px}a{color:#bdcfed}</style><h1>Inventory item artwork</h1><p>Transparent sources and previews at 64px / 24px. Click an image for full resolution.</p><main>'
    (root / 'assets/items/gallery.html').write_text(page + ''.join(cards) + '</main><p><a href="README.md">Resume workflow</a> · <a href="AUDIT.md">Description gaps</a></p></html>\n')


def adopt(root, item_key, source):
    e = read(root, PLAN)['items'][key(item_key)]
    stat = read(root, 'data/items/item_stats.json')['items'].get(key(item_key), {})
    if uses_generic_book(item_key, stat):
        raise ValueError('Use the generic book image; this book is outside the named-art exceptions.')
    record = read(root, e['record'])
    if not record or not record.get('image_prompt'):
        raise ValueError('Prepare the exact prompt first')
    current = audit(root)[key(item_key)]
    if current['prompt_stale']:
        raise ValueError('Saved prompt is stale; review description and prompts first')
    index = read(root, INDEX, {'schema': 1, 'items': {}})
    for alias in record['aliases']:
        existing = index['items'].get(alias)
        if existing and existing['id'] != e['id']:
            raise ValueError('Alias collision: ' + alias)
    version = len(record['versions']) + 1
    relative = Path('assets/items/generated') / e['id'] / f'v{version:03d}.png'
    dst = root / relative
    if dst.exists():
        raise ValueError('Refusing to overwrite existing art')
    dst.parent.mkdir(parents=True, exist_ok=True)
    meta = {'item_key': key(item_key), 'id': e['id'], 'version': version, 'image': str(relative), 'record': e['record'],
            'description_sha256': record['description_sha256'], 'image_prompt': record['image_prompt'], 'tool': 'built-in image_gen',
            'at': datetime.date.today().isoformat(), 'source_file': str(source)}
    temporary = dst.with_suffix('.pending')
    try:
        shutil.copy2(source, temporary)
        png_metadata(temporary, meta)
        full = temporary.read_bytes()
        small_pictures.keep_original(root, relative, full)
        temporary.write_bytes(small_pictures.shrink(full, small_pictures.ITEM_LIMIT))
        temporary.replace(dst)
    finally:
        temporary.unlink(missing_ok=True)
    write(root, relative.with_suffix('.json'), meta)
    record['versions'].append(meta)
    record['selected_image'] = str(relative)
    record['image_status'] = 'generated'
    record.pop('revision_request', None)
    write(root, e['record'], record)
    for alias in record['aliases']:
        index['items'][alias] = {'id': e['id'], 'path': 'res://' + str(relative), 'record': e['record']}
    write(root, INDEX, index)
    gallery(root)
    audit(root)
    print(dst)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--root', type=Path, default=ROOT)
    parser.add_argument('command', choices=['audit', 'next', 'prepare', 'adopt'])
    parser.add_argument('item', nargs='?')
    parser.add_argument('--source', type=Path)
    parser.add_argument('--limit', type=int, default=10)
    args = parser.parse_args()
    if args.command == 'audit':
        audit(args.root)
    elif args.command == 'next':
        rows = audit(args.root)
        queue = sorted(((k, e) for k, e in rows.items() if e['description_status'] == 'ready' and e['image_status'] != 'generated' and e['kind'] != 'object' and e.get('image_policy') != 'generic_book'), key=lambda x: (x[1]['rank'], x[0]))
        for k, e in queue[:args.limit]:
            print(f'{e["priority"]:10} {e["rank"]:4} {k}')
    elif args.command == 'prepare':
        prepare(args.root, args.item)
    elif args.command == 'adopt':
        adopt(args.root, args.item, args.source)


if __name__ == '__main__':
    main()
