#!/usr/bin/env python3
"""Dry run, a proposal of docs/current/map-knowledge.md, "The generated layers": the accepted sky, indoor and stance verdicts (review A1-A11,
docs/proofreading/review.md) taken through the found tool, in one area. Nothing is written but the table.

For each room of the area whose reading disagrees with today's rule in an accepted class, it lists the fact the found
tool would store (`origin: reading`, the basis and the quote, the rule's answer beside it), and what stands in its way
by the precedence of docs/current/map-knowledge.md, "Contracts" (hand > review holds > reading > rule):
  - a hand entry in data/overlays/readings.json with the same field (sky, up_a_tree): the hand wins;
  - found.json's `held` list: the rule's answer stays;
  - a basis of lore or guess: the rule's answer stays (section 8);
  - a sky fact found.json already holds for the room (the rules' found pass): shown, and the reading's replaces it.
The B1/B2 rule fixes and B3 are not here (another package and an open question).

  python3 tools/readings_dryrun_sky.py [--area=shire] [--map=...]
writes <storage>/readings-proposals/dryrun-sky.tsv and .json.
"""
import collections
import json
import os

import readings_dryrun_common as c
from bake.shared import found_layer  # noqa: E402

ACCEPTED = {
    'A1': 'I1 I2 S2 S3', 'A2': 'I3 I4 I5 I10 S10', 'A3': 'I6 I7', 'A4': 'S5 S6 S12', 'A5': 'S14', 'A6': 'I9 S13',
    'A7': 'T1 T2', 'A8': 'S9 T3', 'A9': 'Y7', 'A10': 'P1 P2 P4', 'A11': 'S15',
}
GROUP_OF = {cid: a for a, ids in ACCEPTED.items() for cid in ids.split()}
# Which found.json fact each verdict becomes (R.4 section 4's facts: sky, ways, maze, aloft; indoor, stance and storey
# are new sections, named here as the proposal names them).
FACT = {'sky': 'sky', 'indoors': 'indoor', 'up_a_tree': 'aloft', 'stance': 'stance', 'storey': 'storey'}
SIGMA_OK = ('stated', 'implied', 'context')


def main():
    a = c.args(__doc__, 'shire').parse_args()
    w = c.World(a)
    ids = set(w.rooms())
    joined = c.joined(ids)
    cls_id = c.class_ids()
    found = found_layer.load(part=found_layer.document)
    found_sky = found.get('facts', {}).get('sky', {})
    held = found.get('held') or {}
    hand = json.load(open(os.path.join(c.rr.ROOT, 'data', 'overlays', 'readings.json'), encoding='utf-8'))['rooms']

    rows, census, by_group = [], collections.Counter(), collections.Counter()
    other_classes = collections.Counter()
    for i in sorted(ids):
        j = joined.get(i)
        if not j:
            continue
        key = w.keys[i]
        for d in j.get('disagree') or []:
            cid = cls_id.get(d['cls'])
            group = GROUP_OF.get(cid)
            if d['verdict'] not in FACT:
                continue
            if not group:
                other_classes['%s %s' % (cid or '?', d['verdict'])] += 1
                continue
            v = w.verdict(i, d['verdict'])
            value, basis = (v[0], v[1]) if v else (None, None)
            ev = [e for e in (v[2:] if v else []) if isinstance(e, str)]
            rule = j['rule']
            rule_v = {'sky': rule.get('sky'), 'indoors': rule.get('indoor'), 'up_a_tree': rule.get('aloft'),
                      'stance': rule.get('stance'), 'storey': rule.get('storey')}[d['verdict']]
            fact = FACT[d['verdict']]
            hand_field = {'sky': 'sky', 'up_a_tree': 'up_a_tree'}.get(d['verdict'])
            if hand_field and key in hand and hand_field in hand[key]:
                outcome = 'hand wins (readings.json %s=%s)' % (hand_field, hand[key][hand_field])
            elif key in held:
                outcome = 'held: rule stays'
            elif basis not in SIGMA_OK:
                outcome = 'basis %s: rule stays' % basis
            else:
                outcome = 'reading'
            before_found = found_sky.get(key, '') if fact == 'sky' else ''
            census[outcome.split(' (')[0].split(':')[0]] += 1
            by_group[group] += 1
            rows.append([group, cid, i, key, w.mm[i]['name'], w.mm[i]['terrain'],
                         w.mm[i]['flags'].get('sundeath', ''), fact, json.dumps(rule_v), json.dumps(value), basis,
                         (ev[0] if ev else '')[:70], before_found, outcome])
    rooms = len({r[2] for r in rows})
    summary = {'area': a.area, 'rooms in the area': len(ids), 'rooms with an accepted change': rooms,
               'facts': len(rows), 'by accepted group': dict(sorted(by_group.items())),
               'by fact': dict(collections.Counter(r[7] for r in rows)), 'outcome': dict(census),
               'disagreements in other (not accepted) classes, for comparison': dict(other_classes.most_common(12))}
    c.write(a, 'dryrun-sky', rows, ['group', 'class', 'id', 'key', 'room', 'terrain', 'sun', 'fact', 'rule', 'reading',
                                    'basis', 'evidence', 'found.json sky today', 'outcome'], summary)


if __name__ == '__main__':
    main()
