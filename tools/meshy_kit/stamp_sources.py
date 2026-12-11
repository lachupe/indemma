#!/usr/bin/env python3
"""Writes down which file each source of the Meshy catalogues is: path, name, md5, time, bytes.

A catalogue (data/props/meshy_kits/<kit>.json) names the models it was made from, the kit's and single items'
`source_file` and an item's `from`, by a record (tools/store_paths.py has the shape and the reason):

    "source_file": {"path": "kits/rustic-timber-stone/kit.glb", "name": "kit.glb", "md5": "...", "time": "...", "bytes": 1}

`path` is relative to the Meshy store (MESHY_STORE, else storage/meshy beside the main checkout). This tool makes every
source such a record (a plain string, absolute or relative, becomes one) and fills md5, time and bytes from the file,
on a machine whose store has it. Where the file is not there, what the record already says is kept, and the three are
left absent, never empty.

    tools/meshy_kit/stamp_sources.py [catalogue.json ...] [--dry]     (no names: every catalogue)

Run it again at any time: a record that is right is not touched, and nothing but these records changes in a file
(each is rewritten on its own line, the rest of the file byte for byte). It prints one line per source that it
stamped, found changed (another file under the same name: look before committing) or could not find, and a count.
Exit 1 only when a catalogue cannot be read.
"""
import argparse, glob, json, os, re, sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
from bake.shared.paths import ROOT  # noqa: E402
sys.path.insert(0, os.path.join(ROOT, 'tools'))
from bake.shared import paths as store_paths

# A source as it stands in a catalogue: a string, or a record on one line (no nested braces).
SOURCE = re.compile(r'"(%s)": ("(?:[^"\\]|\\.)*"|\{[^{}]*\})' % '|'.join(store_paths.SOURCE_KEYS))


def stamp_text(text, base):
    """The catalogue's text with every source a stamped record, and [(key, path, state)] for each."""
    seen = []

    def one(m):
        record, state = store_paths.stamped(json.loads(m.group(2)), base)
        seen.append((m.group(1), record['path'], state))
        return '"%s": %s' % (m.group(1), json.dumps(record, ensure_ascii=False))
    return SOURCE.sub(one, text), seen


def main():
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    ap.add_argument('catalogues', nargs='*')
    ap.add_argument('--dry', action='store_true', help='say what would change, write nothing')
    a = ap.parse_args()
    base = store_paths.store('meshy')
    count = {'same': 0, 'new': 0, 'changed': 0, 'missing': 0}
    written = 0
    for path in a.catalogues or sorted(glob.glob(os.path.join(ROOT, 'data/props/meshy_kits/*.json'))):
        text = open(path, encoding='utf-8').read()
        json.loads(text)
        out, seen = stamp_text(text, base)
        json.loads(out)
        for key, source, state in seen:
            count[state] += 1
            if state != 'same': print(f'{state:8} {os.path.relpath(path, ROOT)}: {key} {source}')
        if out != text:
            written += 1
            if not a.dry: open(path, 'w', encoding='utf-8').write(out)
    print(f'{sum(count.values())} sources in the store {base}: {count["new"]} stamped, {count["changed"]} changed, '
          f'{count["same"]} as recorded, {count["missing"]} not here; {written} catalogues '
          f'{"would be " if a.dry else ""}rewritten')


if __name__ == '__main__':
    main()
