#!/usr/bin/env python3
"""Rolls old entries off the end of CHANGELOG.md into an archive file, so the root file stays short.

    tools/changelog_roll.py [--changelog FILE] [--archive FILE] [--max-lines 300] [--max-days 7]
                            [--today YYYY-MM-DD] [--dry]

An entry is a `## YYYY-MM-DD ...` heading and the lines up to the next one (the format tools/changelog_add.py
writes). The file keeps its header and the newest entries, as many as fit in --max-lines lines and are not
older than --max-days days before --today (default: today); whichever limit is stricter wins. The entries rolled off are
appended to the archive verbatim, oldest last, as they stood. Entries are never reordered or edited; nothing is written
when nothing rolls. The default archive is history/changelog-rolled.md in the archive inside keep/ beside the repository's
main checkout (tools/store_paths.py keep(): <above the checkout>/keep/archive/indemma-docs/; moved there 2026-10-29). tools/changelog_add.py (and so
tools/land.sh) calls it after writing an entry; run it by hand for a roll on its own."""
import argparse
import datetime
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
DATE = re.compile(r'^## (\d{4}-\d{2}-\d{2})')


def split(text):
    """(header lines, entries as lists of lines); an entry starts at a `## ` line."""
    head, entries = [], []
    for line in text.split('\n'):
        if line.startswith('## '):
            entries.append([line])
        elif entries:
            entries[-1].append(line)
        else:
            head.append(line)
    return head, entries


def entry_date(entry):
    m = DATE.match(entry[0])
    return datetime.date.fromisoformat(m.group(1)) if m else None


def trimmed(entry):
    """The entry without trailing blank lines."""
    out = list(entry)
    while out and not out[-1].strip():
        out.pop()
    return out


def roll(text, today, max_lines=300, max_days=7):
    """(new changelog text, the rolled entries' text or ''). Entries are newest first; the tail rolls off."""
    head, entries = split(text)
    entries = [trimmed(e) for e in entries]
    cutoff = today - datetime.timedelta(days=max_days)
    used = len(head) if head and head[-1] == '' else len(head) + 1
    keep = 0
    for entry in entries:
        date = entry_date(entry)
        size = len(entry) + 1  # the blank line after it
        if (date is not None and date < cutoff) or used + size > max_lines:
            break
        used += size
        keep += 1
    kept, rolled = entries[:keep], entries[keep:]
    if not rolled:
        return text, ''
    body = '\n\n'.join('\n'.join(e) for e in kept)
    new = '\n'.join(head).rstrip('\n') + '\n\n' + (body + '\n' if body else '')
    return new, '\n\n'.join('\n'.join(e) for e in rolled) + '\n'


def default_archive():
    sys.path.insert(0, os.path.dirname(HERE))
    from bake.shared import paths as store_paths
    return os.path.join(store_paths.keep(), 'archive', 'indemma-docs', 'history', 'changelog-rolled.md')


def main(argv=None):
    p = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    p.add_argument('--changelog', default=os.path.join(ROOT, 'CHANGELOG.md'))
    p.add_argument('--archive')
    p.add_argument('--max-lines', type=int, default=300)
    p.add_argument('--max-days', type=int, default=7)
    p.add_argument('--today', type=datetime.date.fromisoformat, default=datetime.date.today())
    p.add_argument('--dry', action='store_true')
    a = p.parse_args(argv)
    text = open(a.changelog, encoding='utf-8').read()
    new, rolled = roll(text, a.today, a.max_lines, a.max_days)
    if not rolled:
        print('changelog_roll: nothing to roll')
        return 0
    count = sum(1 for line in rolled.split('\n') if line.startswith('## '))
    if a.dry:
        print('changelog_roll: would roll %d entries (%d lines kept)' % (count, new.count('\n')))
        return 0
    archive = a.archive or default_archive()
    os.makedirs(os.path.dirname(archive), exist_ok=True)
    with open(archive, 'a', encoding='utf-8') as f:
        if f.tell():
            f.write('\n')
        f.write(rolled)
    with open(a.changelog, 'w', encoding='utf-8') as f:
        f.write(new)
    print('changelog_roll: rolled %d entries into %s' % (count, os.path.basename(archive)))
    return 0


if __name__ == '__main__':
    sys.exit(main())
