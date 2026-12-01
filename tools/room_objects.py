#!/usr/bin/env python3
"""Sorting the lines MMapper's map keeps of what stands or lies in each room (the `<contents>` of 14,000 rooms) into
creatures, things a player can take and things fixed to the room, for FIX.349: a fixture is not a lootable heap and is
to be built as a prop. The sorting is a reading by a model through the batch tool (tools/claude_batch.py); this tool
makes the RUN folder and takes the answers back.

  python3 tools/room_objects.py unique MAP.xml OUT.json   the distinct lines with how many rooms hold each
  python3 tools/room_objects.py prepare LINES.json RUN    a RUN folder for claude_batch.py (packs of PACK lines)
  python3 tools/room_objects.py merge RUN LINES.json OUT.json [FIRST.json]
                                                          reads RUN/out, writes {line: {class, takable, noun, kind}};
                                                          with FIRST.json (an earlier sorting) also prints where the two
                                                          disagree

The answer to a pack is one line per input line: `n|class|takable|noun|kind`, class one of mob, item, fixture, feature,
unclear; takable yes, no or -; kind a prop kind for a fixture, else empty.
"""
import collections
import json
import os
import re
import sys

PACK = 25
MODEL = 'claude-sonnet-5-5'
CLASSES = ('mob', 'item', 'fixture', 'feature', 'unclear')

SYSTEM = """You sort lines of room descriptions of MUME, a text MUD in Tolkien's Middle-earth (set before The Hobbit), for a 3D client.
Each line is one entry of a room's content list: what stands, lies, grows or lives in the room, written as MUME prints it.
For every numbered line answer with ONE line: n|class|takable|noun|kind
class:
  mob      a creature or a person: an animal, a monster, a soldier, a shopkeeper, a named character, anything alive or animated
  item     a loose thing a player could pick up and carry: a weapon, armour, tool, food, herb, coin, lamp, key, book, a dropped object,
           a small box or chest lying about; a corpse lying on the ground is an item
  fixture  a thing in the room nobody can take: furniture, a well, fountain, bulletin board, sign, notice, statue, altar, fireplace, bench,
           anvil, forge, sarcophagus, a big chest or barrel against a wall, boulders, a lever, trees, a boat, anything mounted, built,
           hung, nailed or too large to carry
  feature  a condition or effect, not a thing: snow on the ground, a glow, a smell, flowers or moss growing, a pond, a stream, the weather
  unclear  a broken fragment or too little to tell
takable: yes for item, no for fixture and feature, - for mob and unclear.
noun: the head noun, lowercase, one or two words ("well", "bulletin board", "sword", "fox").
kind: only for a fixture, one word for the prop a 3D modeller would build: bulletin_board, well, fountain, chest, table, bench, statue,
altar, fireplace, anvil, forge, sign, bed, barrel, boulder, tree, lever, rack, cart, boat, other. Empty otherwise.
Use the whole sentence: "is mounted here", "has been built here", "stands in the corner", "is nailed to the wall" mean a fixture;
"lies here", "has been left here" mean an item. "On the table, there is X" is about X (an item), not the table. Answer only with the lines,
in order, no other text."""


def unique(map_path, out_path):
    text = open(map_path, encoding='utf-8', errors='ignore').read()
    lines = collections.Counter()
    first = {}
    for room in re.finditer(r'<room [^>]*?\bid="(\d+)"[^>]*>(.*?)</room>', text, re.S):
        contents = re.search(r'<contents>(.*?)</contents>', room.group(2), re.S)
        if not contents:
            continue
        for line in contents.group(1).split('\n'):
            line = line.strip()
            if line:
                lines[line] += 1
                first.setdefault(line, room.group(1))
    out = [{'line': line, 'rooms': n, 'example_room': first[line]} for line, n in lines.most_common()]
    with open(out_path, 'w', encoding='utf-8') as handle:
        json.dump(out, handle, indent=0)
    print('%d distinct lines' % len(out))


def prepare(lines_path, run):
    lines = [item['line'] for item in json.load(open(lines_path, encoding='utf-8'))]
    os.makedirs(os.path.join(run, 'in'), exist_ok=True)
    with open(os.path.join(run, 'system.txt'), 'w', encoding='utf-8') as handle:
        handle.write(SYSTEM)
    requests = []
    for start in range(0, len(lines), PACK):
        rid = 'p%04d' % (start // PACK)
        body = '\n'.join('%d|%s' % (i + 1, line) for i, line in enumerate(lines[start:start + PACK]))
        with open(os.path.join(run, 'in', rid + '.txt'), 'w', encoding='utf-8') as handle:
            handle.write(body + '\n')
        requests.append({'id': rid, 'file': 'in/%s.txt' % rid, 'max_tokens': 2000})
    with open(os.path.join(run, 'requests.jsonl'), 'w', encoding='utf-8') as handle:
        for request in requests:
            handle.write(json.dumps(request) + '\n')
    with open(os.path.join(run, 'job.json'), 'w', encoding='utf-8') as handle:
        json.dump({'model': MODEL, 'max_tokens': 2000, 'system_file': 'system.txt', 'out_tokens': 450,
                   'note': 'room contents lines, FIX.349'}, handle, indent=1)
    print('%d requests of up to %d lines in %s' % (len(requests), PACK, run))


def merge(run, lines_path, out_path, first_path=None):
    lines = [item['line'] for item in json.load(open(lines_path, encoding='utf-8'))]
    sorted_lines = {}
    missing = []
    for start in range(0, len(lines), PACK):
        rid = 'p%04d' % (start // PACK)
        path = os.path.join(run, 'out', rid + '.txt')
        pack = lines[start:start + PACK]
        if not os.path.exists(path):
            missing.extend(pack)
            continue
        answers = {}
        for row in open(path, encoding='utf-8').read().splitlines():
            parts = row.split('|')
            if len(parts) >= 3 and parts[0].strip().isdigit():
                answers[int(parts[0])] = parts
        for i, line in enumerate(pack):
            parts = answers.get(i + 1)
            if parts is None or parts[1].strip() not in CLASSES:
                missing.append(line)
                continue
            sorted_lines[line] = {'class': parts[1].strip(), 'takable': {'yes': True, 'no': False}.get(parts[2].strip()),
                                  'noun': parts[3].strip() if len(parts) > 3 else '',
                                  'kind': parts[4].strip() if len(parts) > 4 else ''}
    with open(out_path, 'w', encoding='utf-8') as handle:
        json.dump(sorted_lines, handle, indent=0, ensure_ascii=False, sort_keys=True)
    print('%d lines sorted, %d missing' % (len(sorted_lines), len(missing)))
    print(collections.Counter(v['class'] for v in sorted_lines.values()))
    if first_path:
        first = {item['line']: item for item in json.load(open(first_path, encoding='utf-8'))}
        names = {'loose_item': 'item'}
        disagree = [(line, first[line]['class'], v['class']) for line, v in sorted_lines.items()
                    if line in first and names.get(first[line]['class'], first[line]['class']) != v['class']]
        print('%d lines where the first sorting and the reading disagree' % len(disagree))
        for line, was, now in disagree[:40]:
            print('  %s -> %s : %s' % (was, now, line[:90]))


def main(argv):
    command = argv[1] if len(argv) > 1 else ''
    if command == 'unique' and len(argv) == 4:
        unique(argv[2], argv[3])
    elif command == 'prepare' and len(argv) == 4:
        prepare(argv[2], argv[3])
    elif command == 'merge' and len(argv) in (5, 6):
        merge(argv[2], argv[3], argv[4], argv[5] if len(argv) == 6 else None)
    else:
        print(__doc__)
        return 2
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
