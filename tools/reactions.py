#!/usr/bin/env python3
"""The shipped reactions (data/config/system/reactions.txt) as {id: {field: value}}, for the tools and tests that need
to know which event is shown where and which sound it makes. The game reads the same file through InputProfile.

    python3 tools/reactions.py [GROUP]
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.shared import paths as store_paths  # noqa: E402

ROOT = str(store_paths.ROOT)
TABLE = os.path.join(ROOT, 'data', 'config', 'system', 'reactions.txt')
VERB = '#reaction '


def parse(text):
    out = {}
    for line in text.splitlines():
        if not line.startswith(VERB):
            continue
        name, *words = line[len(VERB):].split()
        if name in out:
            raise ValueError('%s has two lines' % name)
        out[name] = dict(word.split('=', 1) for word in words)
    return out


def shipped():
    with open(TABLE, encoding='utf-8') as handle:
        return parse(handle.read())


def sounds(table):
    return {name: row['sound'] for name, row in table.items() if row.get('sound', 'off') != 'off'}


def answer(table, name):
    out = {}
    parts = name.split('.')
    for size in range(1, len(parts) + 1):
        out.update(table.get('.'.join(parts[:size]), {}))
    return out


def main():
    group = sys.argv[1] + '.' if len(sys.argv) > 1 else ''
    for name, row in shipped().items():
        if name.startswith(group):
            print(name, ' '.join('%s=%s' % pair for pair in row.items()))
    return 0


if __name__ == '__main__':
    sys.exit(main())
