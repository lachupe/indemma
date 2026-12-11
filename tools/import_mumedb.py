#!/usr/bin/env python3
"""Download and archive MumeDB item/mob findings for later Indemma conversion.

Uses only Python's standard library. Run from any directory; writes beside this
script under data/imports/mumedb. The source HTML is retained as gzip JSONL.
"""
from __future__ import annotations

import concurrent.futures
import gzip
import hashlib
import html
import json
import re
import sys
import threading
import time
from datetime import datetime, timezone
from html.parser import HTMLParser
from pathlib import Path
from urllib.parse import unquote, urljoin, urlparse
from urllib.error import HTTPError, URLError
from urllib.request import Request, urlopen

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from bake.shared.gzip_io import gzip_writer  # noqa: E402

BASE = 'https://mumedb.org'
OUT = Path(__file__).resolve().parents[1] / 'data' / 'imports' / 'mumedb'
USER_AGENT = 'Indemma research archive contact: local user project'
MAX_WORKERS = 4
MIN_INTERVAL = 0.2  # shared request spacing across workers

ITEM_CATEGORIES = [
    ('all_items', '/items/'),
    ('weapons_two_handed', '/weapons/smite/'), ('weapons_swords', '/weapons/swords/'),
    ('weapons_axes', '/weapons/axes/'), ('weapons_concussion', '/weapons/concussion/'),
    ('weapons_piercing', '/weapons/piercing/'), ('weapons_spears', '/weapons/spears/'),
    ('weapons_lances', '/weapons/lances/'), ('weapons_whips', '/weapons/whips/'),
    ('weapons_shields', '/weapons/shields/'), ('weapons_bucklers', '/weapons/bucklers/'),
    ('equipment_head', '/equipment/head/'), ('equipment_neck', '/equipment/neck/'),
    ('equipment_chest', '/equipment/chest/'), ('equipment_back', '/equipment/back/'),
    ('equipment_arms', '/equipment/arms/'), ('equipment_hands', '/equipment/hands/'),
    ('equipment_legs', '/equipment/legs/'), ('equipment_feet', '/equipment/feet/'),
    ('equipment_belt', '/equipment/belt/'), ('items_missing', '/items/missing/'),
]
MOB_CATEGORIES = [('all_mobs', '/mobs/'), ('mobs_neutral', '/mobs/neutral/'),
                  ('mobs_evil', '/mobs/evil/'), ('mobs_good', '/mobs/good/')]

class PageParser(HTMLParser):
    def __init__(self):
        super().__init__(convert_charrefs=True)
        self.links = []
        self._link = None
        self._link_text = []
        self.texts = []
        self.h1 = ''
        self.h1_active = False
        self.sections = []
        self._section = None
        self._section_depth = 0
        self._section_heading = False
        self._prose_active = False
        self._prose_depth = 0
        self._prose = []
        self._comments = False
        self._comments_depth = 0
        self._comment_text = []
        self.times = []
        self.prompt = ''
        self._prompt_active = False
        self._prompt_text = []
        self.inputs = {}

    @staticmethod
    def _classes(attrs):
        return set(dict(attrs).get('class', '').split())

    def handle_starttag(self, tag, attrs):
        a = dict(attrs)
        if tag == 'a':
            self._link = a.get('href', '')
            self._link_text = []
        if tag == 'h1': self.h1_active = True
        if tag == 'time' and a.get('datetime'):
            self.times.append(a['datetime'])
        if tag == 'input' and a.get('name'):
            self.inputs[a['name']] = a.get('value', '')
        if tag == 'p' and 'mume-prompt' in self._classes(attrs):
            self._prompt_active = True
            self._prompt_text = []
        if tag == 'section' and 'item-section' in self._classes(attrs):
            self._section = {'title': '', 'text': ''}
            self._section_depth = 1
        elif self._section is not None and tag == 'section':
            self._section_depth += 1
        if self._section is not None and tag == 'h2': self._section_heading = True
        if self._section is not None and tag == 'div' and 'prose' in self._classes(attrs):
            self._prose_active = True
            self._prose_depth = 1
            self._prose = []
        elif self._prose_active and tag == 'div': self._prose_depth += 1
        if tag == 'section' and a.get('id') == 'comments':
            self._comments = True
            self._comments_depth = 1
        elif self._comments and tag == 'section': self._comments_depth += 1
        if self._comments and tag == 'br': self._comment_text.append('\n')
        if self._prose_active and tag == 'br': self._prose.append('\n')

    def handle_endtag(self, tag):
        if tag == 'a' and self._link is not None:
            self.links.append((''.join(self._link_text).strip(), self._link))
            self._link = None
        if tag == 'h1': self.h1_active = False
        if tag == 'h2': self._section_heading = False
        if self._prose_active and tag == 'div':
            self._prose_depth -= 1
            if self._prose_depth <= 0:
                self._section['text'] = ''.join(self._prose).strip()
                self._prose_active = False
        if self._section is not None and tag == 'section':
            self._section_depth -= 1
            if self._section_depth <= 0:
                self.sections.append(self._section)
                self._section = None
        if self._comments and tag == 'section':
            self._comments_depth -= 1
            if self._comments_depth <= 0: self._comments = False
        if tag == 'p' and self._prompt_active:
            self.prompt = ''.join(self._prompt_text).strip()
            self._prompt_active = False

    def handle_data(self, data):
        self.texts.append(data)
        if self._link is not None: self._link_text.append(data)
        if self.h1_active: self.h1 += data
        if self._section is not None and self._section_heading:
            self._section['title'] += data
        if self._prose_active: self._prose.append(data)
        if self._comments: self._comment_text.append(data)
        if self._prompt_active: self._prompt_text.append(data)

    def handle_entityref(self, name): self.handle_data(html.unescape('&'+name+';'))
    def handle_charref(self, name): self.handle_data(html.unescape('&#'+name+';'))


def fetch(url):
    req = Request(url, headers={'User-Agent': USER_AGENT})
    for attempt in range(5):
        try:
            with urlopen(req, timeout=45) as r:
                raw = r.read()
                charset = r.headers.get_content_charset() or 'utf-8'
                return raw.decode(charset, errors='replace')
        except (HTTPError, URLError, TimeoutError) as e:
            if isinstance(e, HTTPError) and e.code not in (429, 500, 502, 503, 504): raise
            if attempt == 4: raise
            time.sleep((2 ** attempt) + 0.3)
    raise RuntimeError(url)

_rate_lock = threading.Lock()
_next_request = 0.0
def polite_fetch(url):
    global _next_request
    with _rate_lock:
        wait = _next_request - time.monotonic()
        if wait > 0: time.sleep(wait)
        _next_request = time.monotonic() + MIN_INTERVAL
    return fetch(url)


def polite_fetch_bytes(url):
    global _next_request
    with _rate_lock:
        wait = _next_request - time.monotonic()
        if wait > 0: time.sleep(wait)
        _next_request = time.monotonic() + MIN_INTERVAL
    req = Request(url, headers={'User-Agent': USER_AGENT})
    with urlopen(req, timeout=45) as r:
        return r.read(), r.headers.get_content_type()


def canonical_url(path):
    return path if path.startswith('http') else BASE + path


def list_category(key, start_path):
    first = polite_fetch(canonical_url(start_path))
    m = re.search(r'page\s+\d+\s+of\s+(\d+)', first, re.I)
    page_count = int(m.group(1)) if m else 1
    pages = [(1, start_path, first)]
    for n in range(2, page_count + 1):
        path = start_path + ('&' if '?' in start_path else '?') + f'page={n}'
        pages.append((n, path, polite_fetch(canonical_url(path))))
    links, page_metadata = [], []
    raw_pages = []
    for number, path, source in pages:
        p = PageParser(); p.feed(source)
        entity_prefix = '/mob/' if '/mobs/' in start_path else '/item/'
        here = []
        for label, href in p.links:
            if href.startswith(entity_prefix):
                record = {'name': label, 'url': canonical_url(href)}
                if record not in links: links.append(record)
                if record not in here: here.append(record)
        page_metadata.append({'page': number, 'url': canonical_url(path), 'listed_count': len(here)})
        raw_pages.append({'url': canonical_url(path), 'html': source})
    return {'key': key, 'url': canonical_url(start_path), 'page_count': page_count,
            'listed_count': len(links), 'entries': links, 'pages': page_metadata}, raw_pages


def parse_detail(record, kind):
    source = polite_fetch(record['url'])
    p = PageParser(); p.feed(source)
    return {
        'kind': kind,
        'name': html.unescape(p.h1.strip()) or record['name'],
        'url': record['url'],
        'source_prompt': p.prompt,
        'sections': [{'title': s['title'].strip(), 'text': s['text']} for s in p.sections],
        'updated_at': p.times[0] if p.times else None,
        'source_ids': {k: v for k, v in p.inputs.items() if k in ('item_id', 'mob_id')},
        'comments_text': ''.join(p._comment_text).strip() or None,
        'source_list_name': record['name'],
        '_html': source,
    }


def write_json(path, obj):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(obj, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')

def write_jsonl_gz(path, rows):
    path.parent.mkdir(parents=True, exist_ok=True)
    with gzip_writer(path, 'wt', compresslevel=6) as handle:
        handle.writelines(json.dumps(row, ensure_ascii=False) + '\n' for row in rows)


def archive_item_images():
    """Download and index non-site-chrome images referenced by item pages."""
    refs = {}
    raw_path = OUT / 'raw_items_detail_pages.jsonl.gz'
    with gzip.open(raw_path, 'rt', encoding='utf-8') as f:
        for line in f:
            page = json.loads(line)
            for tag in re.findall(r'<img\b[^>]*>', page['html'], re.I):
                src_match = re.search(r'\bsrc=["\']([^"\']+)', tag, re.I)
                if not src_match:
                    continue
                src = html.unescape(src_match.group(1))
                if src.startswith('/assets/img/mumedb_'):
                    continue
                image_url = urljoin(BASE, src)
                alt_match = re.search(r'\balt=["\']([^"\']*)', tag, re.I)
                alt = html.unescape(alt_match.group(1)) if alt_match else ''
                entry = refs.setdefault(image_url, {'url': image_url, 'alt': alt,
                    'source_pages': [], 'item_names': []})
                if page['url'] not in entry['source_pages']:
                    entry['source_pages'].append(page['url'])
                # Page title is available from the parsed records, keyed below.
    parsed_names = {}
    with gzip.open(OUT / 'items.jsonl.gz', 'rt', encoding='utf-8') as f:
        for line in f:
            item = json.loads(line)
            parsed_names[item['url']] = item['name']
    for entry in refs.values():
        entry['item_names'] = [parsed_names.get(u, u) for u in entry['source_pages']]
        basename = unquote(Path(urlparse(entry['url']).path).name)
        if not basename or Path(basename).name != basename:
            raise ValueError(f'Unsafe image filename from {entry["url"]!r}')
        data, content_type = polite_fetch_bytes(entry['url'])
        if not content_type.startswith('image/'):
            raise ValueError(f'Expected image at {entry["url"]}, got {content_type}')
        target = OUT / 'images' / basename
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_bytes(data)
        entry.update({'file': f'images/{basename}', 'content_type': content_type,
                      'size_bytes': len(data), 'sha256': hashlib.sha256(data).hexdigest()})
    write_json(OUT / 'images.json', list(refs.values()))
    print(f'Saved {len(refs)} item illustrations', flush=True)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    categories, all_raw_catalog_pages = {}, []
    memberships = {'items': {}, 'mobs': {}}
    detail_targets = {'items': {}, 'mobs': {}}
    for kind, specs in (('items', ITEM_CATEGORIES), ('mobs', MOB_CATEGORIES)):
        for key, path in specs:
            print(f'Catalog {key}: {path}', flush=True)
            catalog, raw = list_category(key, path)
            categories[key] = {k: v for k, v in catalog.items() if k != 'entries'}
            all_raw_catalog_pages.extend(raw)
            group = 'mobs' if kind == 'mobs' else 'items'
            for e in catalog['entries']:
                memberships[group].setdefault(e['url'], set()).add(key)
                detail_targets[group].setdefault(e['url'], e)
    # Main catalog names are the canonical list; filtered categories add membership.
    write_json(OUT / 'catalogs.json', categories)
    write_json(OUT / 'memberships.json', {k: {u: sorted(v) for u,v in d.items()} for k,d in memberships.items()})
    write_jsonl_gz(OUT / 'raw_catalog_pages.jsonl.gz', all_raw_catalog_pages)

    for kind, records in detail_targets.items():
        urls = list(records.values())
        print(f'Downloading {len(urls)} unique {kind} detail pages', flush=True)
        parsed = []
        failures = []
        with concurrent.futures.ThreadPoolExecutor(max_workers=MAX_WORKERS) as pool:
            futures = {pool.submit(parse_detail, r, 'mob' if kind == 'mobs' else 'item'): r for r in urls}
            done = 0
            for future in concurrent.futures.as_completed(futures):
                done += 1
                try: parsed.append(future.result())
                except Exception as e:
                    r = futures[future]
                    failures.append({'url': r['url'], 'name': r['name'], 'error': repr(e)})
                if done % 100 == 0: print(f'  {done}/{len(urls)}', flush=True)
        parsed.sort(key=lambda x: (x['name'].casefold(), x['url']))
        raw_detail_rows = [{'url': row['url'], 'html': row.pop('_html')} for row in parsed]
        write_jsonl_gz(OUT / f'{kind}.jsonl.gz', parsed)
        write_jsonl_gz(OUT / f'raw_{kind}_detail_pages.jsonl.gz', raw_detail_rows)
        if failures:
            write_json(OUT / f'{kind}_failures.json', failures)
            print(f'FAILED {len(failures)} {kind} pages', flush=True)
        else:
            failure_path = OUT / f'{kind}_failures.json'
            if failure_path.exists(): failure_path.unlink()
        print(f'Saved {len(parsed)} {kind} records', flush=True)

    archive_item_images()

    manifest = {
        'source': BASE,
        'retrieved_at_utc': datetime.now(timezone.utc).isoformat(),
        'description': 'Local research archive of MumeDB item and mob findings. Parsed JSONL is convenient for conversion; raw HTML JSONL preserves the fetched pages.',
        'counts': {'catalogs': len(categories), 'items': len(detail_targets['items']), 'mobs': len(detail_targets['mobs'])},
        'files': ['README.md', 'catalogs.json', 'memberships.json', 'items.jsonl.gz', 'mobs.jsonl.gz', 'images.json', 'raw_catalog_pages.jsonl.gz', 'raw_items_detail_pages.jsonl.gz', 'raw_mobs_detail_pages.jsonl.gz'],
    }
    write_json(OUT / 'manifest.json', manifest)
    print(json.dumps(manifest, indent=2), flush=True)

if __name__ == '__main__': main()
