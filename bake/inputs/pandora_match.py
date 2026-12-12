#!/usr/bin/env python3
"""Match MMapper's rooms to the user's 2015 Pandora map (docs/current/map-knowledge.md, "The Pandora map").

MMapper's graph is the truth. The Pandora map is a consultant for 3D shape and heights, never a source of rooms.
The tool pairs rooms of the two maps over the whole world, then keeps the pairs of the AREAS asked for. An area is
defined on MMapper's graph by data/world/pandora_areas.json (anchors, ways in, a traversal with stop rules, or a
hand list), not by Pandora's region tags, which were made by hand.

  tools/pandora_match.py --all --out=FILE      every area of the config (the bake's step 1m; a release ships data/world/pandora_match.json)
  tools/pandora_match.py --area=noc --report --out=FILE   one area (the others in FILE are kept), with the report
  tools/pandora_match.py --all --holdout       the hold-out tests on the real maps (hide seeds, match them again)
  tools/pandora_match.py --selftest            a made-up pair of maps: a split, a merge, a moved room; needs no file
  options: --map=adra.xml --pandora=mume.xml --areas=... --out=... --dry (write nothing) --dump=FILE (every pair)

The Pandora file is pandoramapper210_530/mume.xml inside pandoramapper210_530.7z (the store's maps/, `tools/store_paths.py pandora`):
  7z e pandoramapper210_530.7z pandoramapper210_530/mume.xml -o/tmp/indemma-pandora
Exit code 1 when an area that is not a draft is refused (under 70% of its rooms matched at high or medium) or one
of its anchors or checks is not matched at high through the exit expected, and when a test fails. A check (not an
anchor) may say `accept: "medium"` with the reason in `accept_why`: it then passes when its room is paired at medium,
through the exit and to the Pandora ids expected; the output's row says `accepted` and repeats the reason.

How it matches (the plan's 2.1, with the adviser's changes of 2026-10-01 marked *):

1. Seeds: rooms whose name and whitespace-normalised description are unique in both maps. A seed is kept when an
   exit agrees: the same direction leads, in both maps, to another seed pair.* It is rejected when it has seed
   neighbours through shared directions and agrees with none (text cloned or moved), when it has no graph evidence
   and its offset `pd - 2*mm` is more than 3 from the median of the paired rooms within 4 hops, when both rooms
   have compass exits and share no direction, or when the description is empty. The offset decides only without
   graph evidence, because MMapper draws houses, caves and whole sheets (Goblin-town) apart from where they are.
2. Propagation, best first. A candidate (m, p) gets one vote per matched neighbour ROOM a with m = a.exit(d) and
   p = pd(a).exit(d), or the same through the exits leading into a. No vote passes a RANDOM exit, an exit with
   several targets, a self-loop or an undefined Pandora exit.
   score = 2*votes + same name + (description ratio >= 0.8) + 0.5*same exit directions + 0.5*same terrain
           - contradicting exits.
   Candidates that qualify as high go first, then by score, then the ones nearest a high room. Equal rivals are
   put off until nothing else is left*, then taken in id order and capped at medium (`tie`).
3. Confidence is worked out again on the finished matching, so it does not depend on the order. Two rooms are
   ALIKE when they have the same name (case and punctuation aside) or, renamed, kept the description (ratio >= 0.9).
   high    a seed; or alike, description ratio >= 0.6, no contradicting exit and two high voters; or a room told
           by its text (`method: text`): alike, ratio >= 0.9, the description unique in each map, one high voter
           (a lightly edited or renamed room, and a rejected seed its neighbour vouches for).
   medium  no contradicting exit, and alike with one voter, or not alike with two voters and ratio >= 0.6; and*
           one of: a telling description (ratio >= 0.8, no twin within 2 hops), a high room within 2 agreeing
           hops, or a chain that reaches high rooms on two sides.
   low     everything else that was paired: written under `low`, never counted and never to be used.
   Hiding seeds and matching them again (--holdout) found no wrong high in any run, also with every hidden room
   given one name and description and 5% of them a false exit; medium went wrong (2 in 1,466) only at 30%.
4. Splits: a second MMapper room may share a claimed Pandora room when it is joined to a room that holds it, has
   the same name and description, and MMapper's run of such rooms is longer than Pandora's* (`method: split`).
   Merges stay one to one; the Pandora rooms left over are `unmatched_pd`.

The output, keyed by overlay keys (`mume:<server id>`, `fp:<fingerprint>`): `rooms` holds every usable pair of the
areas' rooms and of the rooms next to them (pd, conf, method seed|vote|text|split, score, votes, offset `pd - 2*mm`,
pd_at, `agree`: the directions in which Pandora has the same exit to the matched neighbour, `tie`); `low` the pairs
not to be used; `areas` each area's mask, border, match rate, anchors and checks, entries, rooms without a pair,
Pandora rooms left over, conflicts, rejected seeds and the z audit. Only raw Pandora x, y, z are stored.
"""
import argparse
import collections
import difflib
import hashlib
import heapq
import json
import math
import os
import random
import re
import statistics
import sys

from bake.shared import exit_rule  # noqa: E402
from bake.inputs.pandora_survey import load_mmapper, load_pandora, key as text_key  # noqa: E402
from bake.shared import map_seed  # noqa: E402

from bake.shared import paths as store_paths  # noqa: E402
ROOT = store_paths.ROOT
SIX = 'nesudw'
COMPASS = frozenset('nesw')
TERRAIN = {'SHALLOWWATER': 'SHALLOW'}
OFFSET_TOLERANCE = 3
OFFSET_HOPS = 4
REFUSE_UNDER = 0.70
BLANK = ('*', '*')
RANK = {'high': 2, 'medium': 1, 'low': 0}


# --- Keys: the overlay's, now bake/shared/keys.py (RoomKey, MapCatalogue.index_fingerprints()) -----------------

from bake.shared.keys import LETTER, file_hash, fingerprint_text, overlay_keys  # noqa: E402,F401  (moved to bake/shared/keys.py)


# --- The two maps as the matcher reads them ----------------------------------------------------------------

class Side:
    """One map: text keys, the exits a vote may pass (`vx`), the exits leading in (`inc`), and who is next to whom."""

    def __init__(self, rooms, blank=()):
        self.rooms = rooms
        self.key, self.nn, self.terr, self.vx, self.dirs = {}, {}, {}, {}, {}
        self.adj = collections.defaultdict(set)
        self.inc = collections.defaultdict(lambda: collections.defaultdict(list))
        for i, room in rooms.items():
            self.key[i] = BLANK if i in blank else text_key(room)
            self.nn[i] = re.sub(r'[^a-z0-9]+', ' ', self.key[i][0].lower()).strip()
            self.terr[i] = TERRAIN.get(room.get('terrain', ''), room.get('terrain', ''))
            if 'exs' in room:
                flags = room.get('xf', {})
                self.dirs[i] = frozenset(d for d in room['exs'] if d in SIX and exit_rule.is_exit(flags.get(d, ())))
                self.vx[i] = {d: t[0] for d, t in room['exs'].items()
                              if d in self.dirs[i] and len(t) == 1 and 'RANDOM' not in flags.get(d, ())
                              and t[0] in rooms and t[0] != i}
                every = [t for d in self.dirs[i] for t in room['exs'][d]]
            else:
                self.dirs[i] = frozenset(d for d in room['ex'] if d in SIX)
                self.vx[i] = {d: t for d, t in room['ex'].items() if d in SIX and t in rooms and t != i}
                every = list(self.vx[i].values())
            for t in every:
                if t in rooms and t != i:
                    self.adj[i].add(t)
                    self.adj[t].add(i)
        for i in sorted(self.vx):
            for d, t in self.vx[i].items():
                self.inc[t][d].append(i)
        self.count = collections.Counter(k[1] for k in self.key.values())

    def within(self, start, hops):
        seen, front = {start}, [start]
        for _ in range(hops):
            front = [b for a in front for b in self.adj[a] if b not in seen and not seen.add(b)]
        seen.discard(start)
        return seen

    def twin_near(self, i, hops=2):
        return any(self.key[b] == self.key[i] for b in self.within(i, hops))

    def run(self, i, limit=400):
        """How many joined rooms carry this room's name and description, itself included."""
        seen, stack = {i}, [i]
        while stack and len(seen) < limit:
            for b in self.adj[stack.pop()]:
                if b not in seen and self.key[b] == self.key[i]:
                    seen.add(b)
                    stack.append(b)
        return len(seen)


def links(M, P, mate, back, m, p):
    """The matched neighbours of m that agree with (m, p), and those that contradict it.

    Agree: the same direction joins m and b in MMapper and p and mate[b] in Pandora. Contradict: both maps have
    the exit, both ends are matched, and not to each other. A room Pandora or MMapper has one more of (a merge, a
    split, a new room) is neither."""
    agree, contra = set(), set()
    for d, b in M.vx[m].items():
        q, pb = P.vx[p].get(d), mate.get(b)
        if q is None or pb is None or pb == p:
            continue
        if pb == q:
            agree.add(b)
        elif q in back:
            contra.add(b)
    for d, sources in M.inc[m].items():
        for b in sources:
            pb = mate.get(b)
            if pb is None or pb == p:
                continue
            q = P.vx[pb].get(d)
            if q == p:
                agree.add(b)
            elif q is not None and q in back:
                contra.add(b)
    return agree, contra - agree


def find_seeds(M, P, hide=()):
    """Step 1. Returns (seeds m -> p, unchecked seeds, rejected [(m, p, why, deviation)])."""
    by_m, by_p = collections.defaultdict(list), collections.defaultdict(list)
    for i, k in M.key.items():
        by_m[k].append(i)
    for i, k in P.key.items():
        by_p[k].append(i)
    seeds, rejected = {}, []
    for k, ids in by_m.items():
        if k == BLANK or len(ids) != 1 or len(by_p.get(k, ())) != 1 or ids[0] in hide:
            continue
        m, p = ids[0], by_p[k][0]
        cm, cp = M.dirs[m] & COMPASS, P.dirs[p] & COMPASS
        if not k[1]:
            rejected.append((m, p, 'empty', None))
        elif cm and cp and not cm & cp:
            rejected.append((m, p, 'compass', None))
        else:
            seeds[m] = p
    offset = lambda m, p: (P.rooms[p]['x'] - 2 * M.rooms[m]['x'], P.rooms[p]['y'] - 2 * M.rooms[m]['y'])
    unchecked = set()
    while True:
        back = {p: m for m, p in seeds.items()}
        drop, unchecked = [], set()
        for m, p in seeds.items():
            agree, contra = links(M, P, seeds, back, m, p)
            if agree:
                continue
            if contra:
                drop.append((m, p, 'exits', None))
                continue
            near = [offset(b, seeds[b]) for b in M.within(m, OFFSET_HOPS) if b in seeds]
            if not near:
                unchecked.add(m)
                continue
            own = offset(m, p)
            deviation = max(abs(own[0] - statistics.median(o[0] for o in near)),
                            abs(own[1] - statistics.median(o[1] for o in near)))
            if deviation > OFFSET_TOLERANCE:
                drop.append((m, p, 'offset', deviation))
        if not drop:
            return seeds, unchecked, rejected
        for row in drop:
            del seeds[row[0]]
        rejected.extend(drop)


class Matcher:
    """Steps 2 to 4 on two Sides. After run(): pd, method, conf, score, votes, tie, conflicts."""

    def __init__(self, M, P, hide=()):
        self.M, self.P = M, P
        self.seeds, self.unchecked, self.rejected = find_seeds(M, P, hide)
        self.pd = dict(self.seeds)
        self.back = {p: m for m, p in self.pd.items()}
        self.sharers = collections.defaultdict(list)
        self.method = {m: 'seed' for m in self.pd}
        self.high = set(self.pd) - self.unchecked
        self.depth = {m: 0 if m in self.high else 1 for m in self.pd}
        self.voters = collections.defaultdict(set)
        self.by_m, self.by_p = collections.defaultdict(set), collections.defaultdict(set)
        self.dead, self.tie, self.conflicts, self.ratios, self.heap = set(), set(), [], {}, []
        self.conf, self.score, self.votes, self.contra = {}, {}, {}, {}

    def ratio(self, m, p):
        a, b = self.M.key[m][1], self.P.key[p][1]
        if a == b:
            return 1.0
        if (m, p) not in self.ratios:
            matcher = difflib.SequenceMatcher(None, a, b, autojunk=False)
            quick = matcher.quick_ratio()
            self.ratios[(m, p)] = matcher.ratio() if quick >= 0.6 else min(quick, 0.59)
        return self.ratios[(m, p)]

    def unique(self, m, p):
        """Whether each room's description is its map's only one of that wording."""
        return self.M.count[self.M.key[m][1]] == 1 and self.P.count[self.P.key[p][1]] == 1 and self.M.key[m] != BLANK

    def weigh(self, m, p, agree, contra):
        """(alike, ratio, score). Alike: the same name, or a renamed room that kept its description (ratio >= 0.9)."""
        same, ratio = self.M.nn[m] == self.P.nn[p], self.ratio(m, p)
        score = (2 * len(agree) + same + (ratio >= 0.8) + 0.5 * (self.M.dirs[m] == self.P.dirs[p])
                 + 0.5 * (self.M.terr[m] == self.P.terr[p]) - len(contra))
        return same or (ratio >= 0.9 and self.M.key[m] != BLANK), ratio, score

    def judge(self, m, p):
        """(tier now, score, depth, ratio) of a candidate: 2 qualifies as high, 1 as medium, 0 as nothing."""
        agree = self.voters[(m, p)]
        contra = links(self.M, self.P, self.pd, self.back, m, p)[1]
        same, ratio, score = self.weigh(m, p, agree, contra)
        high = len(agree & self.high)
        tier = 0
        if same and ratio >= 0.6 and not contra and (high >= 2 or (high == 1 and ratio >= 0.9 and self.unique(m, p))):
            tier = 2
        elif (same and agree) or (not same and len(agree) >= 2 and ratio >= 0.6):
            tier = 1
        depth = 0 if tier == 2 else 1 + min((self.depth[a] for a in agree), default=0)
        return tier, score, depth, ratio

    def vote(self, a, m, p):
        if m in self.pd or (m, p) in self.dead or a in self.voters[(m, p)]:
            return
        self.voters[(m, p)].add(a)
        self.by_m[m].add(p)
        self.by_p[p].add(m)
        tier, score, depth, ratio = self.judge(m, p)
        if tier:
            heapq.heappush(self.heap, (0, -tier, -score, depth, -ratio, m, p))

    def feed(self, a):
        """The votes a matched room gives."""
        pa = self.pd[a]
        for d, m in self.M.vx[a].items():
            p = self.P.vx[pa].get(d)
            if p is not None and p != pa:
                self.vote(a, m, p)
        for d, sources in self.M.inc[a].items():
            theirs = [p for p in self.P.inc[pa].get(d, ()) if p != pa]
            for m in sources:
                if len(sources) == 1 and len(theirs) == 1:
                    self.vote(a, m, theirs[0])
                    continue
                # Several rooms lead here by one direction: pair only what the names pair one to one.
                named = [p for p in theirs if self.P.nn[p] == self.M.nn[m]]
                if len(named) == 1 and sum(1 for b in sources if self.M.nn[b] == self.M.nn[m]) == 1:
                    self.vote(a, m, named[0])

    def rival(self, m, p, mine):
        for q in self.by_m[m]:
            if q != p and (m, q) not in self.dead and q not in self.back and self.judge(m, q)[:2] + self.judge(m, q)[3:] == mine:
                return True
        for b in self.by_p[p]:
            if b != m and (b, p) not in self.dead and b not in self.pd and self.judge(b, p)[:2] + self.judge(b, p)[3:] == mine:
                return True
        return False

    def may_split(self, m, p):
        M = self.M
        holders = [self.back[p]] + self.sharers[p]
        return (any(M.key[h] == M.key[m] and h in M.adj[m] for h in holders)
                and M.run(m) > self.P.run(p))

    def run(self):
        for a in sorted(self.seeds):
            self.feed(a)
        while self.heap:
            late, tier, score, depth, ratio, m, p = heapq.heappop(self.heap)
            if m in self.pd or (m, p) in self.dead:
                continue
            now = self.judge(m, p)
            if not now[0]:
                continue
            if (-tier, -score, depth) != now[:3]:
                heapq.heappush(self.heap, (late, -now[0], -now[1], now[2], -now[3], m, p))
                continue
            tied = self.rival(m, p, (now[0], now[1], now[3]))
            if tied and not late:
                heapq.heappush(self.heap, (1, tier, score, depth, ratio, m, p))
                continue
            if p in self.back:
                if not self.may_split(m, p):
                    self.dead.add((m, p))
                    self.conflicts.append({'pd': p, 'kept': self.back[p], 'lost': m})
                    continue
                self.sharers[p].append(m)
                self.method[m] = 'split'
            else:
                self.back[p] = m
                self.method[m] = 'vote'
            self.pd[m] = p
            if tied:
                self.tie.add(m)
            if now[0] == 2 and not tied and (self.method[m] != 'split' or self.back[p] in self.high):
                self.high.add(m)
            self.depth[m] = 0 if m in self.high else max(1, now[2])
            self.feed(m)
        self.classify()
        return self

    def classify(self):
        """Confidence from the finished matching alone."""
        M, P = self.M, self.P
        agree, same, ratio = {}, {}, {}
        for m, p in self.pd.items():
            agree[m], contra = links(M, P, self.pd, self.back, m, p)
            same[m], ratio[m], self.score[m] = self.weigh(m, p, agree[m], contra)
            self.votes[m], self.contra[m] = len(agree[m]), sorted(contra)
        # A room that lost a Pandora room to another, with a score as good, makes the holder a tie.
        for row in self.conflicts:
            lost = links(M, P, self.pd, self.back, row['lost'], row['pd']) if row['lost'] not in self.pd else None
            if lost is not None:
                row['lost_score'] = self.weigh(row['lost'], row['pd'], lost[0], lost[1])[2]
                row['kept_score'] = self.score[row['kept']]
                if row['lost_score'] >= row['kept_score'] and self.method[row['kept']] != 'seed':
                    self.tie.add(row['kept'])
        high = set(self.seeds) - self.unchecked
        changed = True
        while changed:
            changed = False
            for m, p in self.pd.items():
                if m in high or m in self.seeds or m in self.tie or self.contra[m] or not same[m] or ratio[m] < 0.6:
                    continue
                if self.method[m] == 'split' and self.back[p] not in high:
                    continue
                voters = len(agree[m] & high)
                if voters >= 2 or (voters == 1 and ratio[m] >= 0.9 and self.unique(m, p)):
                    if voters < 2:
                        self.method[m] = 'text'
                    high.add(m)
                    changed = True
        depth = {m: 0 for m in high}
        front = list(high)
        while front:
            front = [b for a in front for b in agree[a] if b not in depth and not depth.__setitem__(b, depth[a] + 1)]

        def closed(m):
            """Whether agreeing exits lead from m to high rooms on two sides."""
            sides = 0
            for start in agree[m]:
                seen, stack, found = {m, start}, [start], start in high
                while stack and not found and len(seen) < 400:
                    for b in agree[stack.pop()]:
                        if b in high:
                            found = True
                        elif b not in seen:
                            seen.add(b)
                            stack.append(b)
                sides += found
            return sides >= 2

        for m, p in self.pd.items():
            if m in high:
                self.conf[m] = 'high'
            elif m in self.seeds:
                self.conf[m] = 'medium'
            elif self.contra[m] or not ((same[m] and agree[m]) or (not same[m] and len(agree[m]) >= 2 and ratio[m] >= 0.6)):
                self.conf[m] = 'low'
            elif depth.get(m, 99) <= 2 or closed(m) or (
                    ratio[m] >= 0.8 and M.key[m] != BLANK and not M.twin_near(m) and not P.twin_near(p)):
                self.conf[m] = 'medium'
            else:
                self.conf[m] = 'low'
        self.agree = agree

    def usable(self, m):
        return self.conf.get(m) in ('high', 'medium')

    def entry(self, m):
        p = self.pd[m]
        room, there = self.M.rooms[m], self.P.rooms[p]
        row = {'pd': p, 'conf': self.conf[m], 'method': self.method[m], 'score': self.score[m],
               'votes': self.votes[m], 'offset': [there['x'] - 2 * room['x'], there['y'] - 2 * room['y']],
               'pd_at': [there['x'], there['y'], there['z']]}
        same = ''.join(d for d in SIX if self.pd.get(self.M.vx[m].get(d)) not in (None, p)
                       and self.P.vx[p].get(d) == self.pd[self.M.vx[m][d]])
        if same:
            row['agree'] = same
        if m in self.tie:
            row['tie'] = True
        return row


# --- Areas: masks on MMapper's graph -----------------------------------------------------------------------

class Areas:
    def __init__(self, mm, M, keys):
        self.mm, self.M, self.keys = mm, M, keys
        self.by_key = {k: i for i, k in keys.items()}

    def room(self, ref):
        """A room of the config: an overlay key, `map:<MMapper id>` or a bare MMapper id (not stable across exports)."""
        if isinstance(ref, int) or str(ref).isdigit() or str(ref).startswith('map:'):
            i = int(str(ref).replace('map:', ''))
            if i not in self.mm:
                raise ValueError('no MMapper room %s' % ref)
            return i
        if ref not in self.by_key:
            raise ValueError('no room keyed %s in this map' % ref)
        return self.by_key[ref]

    def way(self, row, label):
        """An anchor or a check: {'from': outside room, 'exit': direction, 'room': the room entered}."""
        a, d = self.room(row['from']), row['exit']
        targets = self.mm[a]['exs'].get(d, [])
        b = self.room(row['room']) if 'room' in row else (targets[0] if len(targets) == 1 else None)
        if b is None or b not in targets:
            raise ValueError('%s: exit %s of %s (%s) does not lead to %s' % (label, d, row['from'], self.mm[a]['name'], row.get('room')))
        return a, d, b

    def mask(self, cfg):
        """The area's rooms, in the order the traversal found them, and its ways in [(outside, dir, inside)]."""
        mm, stop = self.mm, cfg.get('stop', {})
        ways = [self.way(row, row.get('id', 'anchor')) for row in cfg.get('anchors', [])]
        for row in cfg.get('entries', []):
            a = self.room(row['room'])
            for b in mm[a]['exs'].get(row['exit'], []):
                if (a, row['exit'], b) not in ways:
                    ways.append((a, row['exit'], b))
        closed = {self.room(r) for r in stop.get('rooms', [])} | {a for a, _, _ in ways}
        cut = set()
        for row in stop.get('exits', []):
            a = self.room(row['room'])
            cut |= {frozenset((a, b)) for b in mm[a]['exs'].get(row['exit'], [])}
        areas, terrain, box = stop.get('areas'), set(stop.get('terrain', [])), stop.get('box')
        most, far = stop.get('max_rooms', 10 ** 9), stop.get('max_hops', 10 ** 9)
        hand = [self.room(r) for r in cfg.get('rooms', [])]
        start = [self.way(row, row.get('id', 'anchor'))[2] for row in cfg.get('anchors', [])]
        found = {i: 0 for i in start}
        queue = collections.deque(start)
        while queue and len(found) < most:
            a = queue.popleft()
            if found[a] >= far:
                continue
            for b in sorted(self.M.adj[a]):
                room = mm[b]
                if (b in found or b in closed or frozenset((a, b)) in cut or len(found) >= most
                        or (areas is not None and room['area'] not in areas) or room['terrain'] in terrain
                        or (box and not (box[0] <= room['x'] <= box[1] and box[2] <= room['y'] <= box[3]))):
                    continue
                found[b] = found[a] + 1
                queue.append(b)
        order = list(found) + [i for i in hand if i not in found]
        return order, ways

    def check(self, row, match, P, is_anchor=False):
        """One anchor or check: matched at high, through the exit expected, to the Pandora room expected. A check
        that says `accept: "medium"` with its reason in `accept_why` passes at medium too; everything else it is
        held to (the exit, the Pandora ids) stays."""
        a, d, b = self.way(row, row.get('id', '?'))
        pa, pb = match.pd.get(a), match.pd.get(b)
        through = pa is not None and pb is not None and P.vx[pa].get(d) == pb
        out = {'id': row.get('id', ''), 'from': self.keys[a], 'exit': d, 'room': self.keys[b],
               'name': '%s -> %s' % (self.mm[a]['name'], self.mm[b]['name']), 'pd_from': pa, 'pd': pb,
               'conf_from': match.conf.get(a), 'conf': match.conf.get(b), 'through_exit': through}
        if pa is not None and pb is not None:
            out['pd_step'] = [P.rooms[pb][c] - P.rooms[pa][c] for c in 'xyz']
        why = []
        accept = row.get('accept')
        if accept is not None:
            # A check (never an anchor: the layout hangs on it) may take a pair at medium, with the reason written.
            if is_anchor:
                why.append('accept is for checks: an anchor is matched at high')
            elif accept != 'medium' or not str(row.get('accept_why', '')).strip():
                why.append('accept must be "medium" and have its reason in accept_why')
            elif match.conf.get(b) == 'medium':
                out['accepted'], out['accept_why'] = 'medium', row['accept_why']
        if match.conf.get(b) != 'high' and 'accepted' not in out:
            why.append('the room is %s, not high' % (match.conf.get(b) or 'unmatched'))
        if not match.usable(a):
            why.append('the room it is entered from is %s' % (match.conf.get(a) or 'unmatched'))
        if not through and not why:
            why.append('Pandora has no exit %s between pd %s and pd %s' % (d, pa, pb))
        for field, got in (('pd', pb), ('pd_from', pa)):
            if row.get(field) is not None and got is not None and row[field] != got:
                why.append('%s is %s, expected %s' % (field, got, row[field]))
        out['ok'] = not why
        if why:
            out['why'] = '; '.join(why)
        return out

    def result(self, cfg, match, P):
        order, ways = self.mask(cfg)
        inside = set(order)
        border = sorted({b for a in order for b in self.M.adj[a]} - inside)
        tally = collections.Counter(match.conf.get(m, 'unmatched') for m in order)
        rate = (tally['high'] + tally['medium']) / len(order) if order else 0.0
        out = {'name': cfg['name'], 'kind': cfg.get('kind', 'surface'), 'step': cfg.get('step', 2.3),
               'draft': bool(cfg.get('draft', False)), 'rooms': len(order),
               'matched': {k: tally[k] for k in ('high', 'medium', 'low', 'unmatched')}, 'rate': round(rate, 4),
               'ok': rate >= REFUSE_UNDER and bool(order)}
        if not out['ok']:
            out['message'] = ('refused: %d of %d rooms (%.0f%%) match at high or medium, under %.0f%%; nothing of this '
                              'area is to be used' % (tally['high'] + tally['medium'], len(order), 100 * rate, 100 * REFUSE_UNDER))
        out['anchors'] = [self.check(row, match, P, True) for row in cfg.get('anchors', [])]
        out['checks'] = [self.check(row, match, P) for row in cfg.get('checks', [])]
        for row, source in zip(out['checks'], cfg.get('checks', [])):
            if self.room(source['room']) not in inside:
                row['ok'], row['why'] = False, 'the traversal does not reach this room'
        out['anchors_ok'] = all(row['ok'] for row in out['anchors'] + out['checks'])
        out['entries'] = [{'from': self.keys[a], 'exit': d, 'room': self.keys[b]} for a, d, b in ways]
        offsets = collections.Counter(tuple(match.entry(m)['offset']) for m in order if match.usable(m))
        out['offsets'] = [[list(o), n] for o, n in offsets.most_common(4)]
        z = sorted(P.rooms[match.pd[m]]['z'] for m in order if match.usable(m))
        out['pd_z'] = [z[0], z[-1]] if z else []
        out['mask'] = [self.keys[m] for m in order]
        out['border'] = [self.keys[m] for m in border]
        out['unmatched'] = [self.keys[m] for m in order if not match.usable(m)]
        # The Pandora rooms of the area that no MMapper room took: unmatched ones joined to the area's.
        used = set(match.back)
        seen, stack = set(), [match.pd[m] for m in order if match.usable(m)]
        while stack:
            for q in P.adj[stack.pop()]:
                if q not in used and q not in seen:
                    seen.add(q)
                    stack.append(q)
        out['unmatched_pd'] = sorted(seen)
        scope = inside | set(border)
        out['conflicts'] = [dict(row, kept=self.keys[row['kept']], lost=self.keys[row['lost']])
                            for row in match.conflicts if row['kept'] in scope or row['lost'] in scope]
        # `now`: what the room came to all the same, by its neighbours' votes.
        out['rejected_seeds'] = [{'room': self.keys[m], 'pd': p, 'why': why, **({'deviation': dev} if dev is not None else {}),
                                  'now': [match.pd[m], match.conf[m]] if m in match.pd else None}
                                 for m, p, why, dev in match.rejected if m in scope]
        out['z_audit'] = self.z_audit(order, match, P)
        return out, scope

    def z_audit(self, order, match, P):
        """Exits of the area whose two matched ends Pandora does not join that way: a compass exit across more
        than one z step, or an up or down exit going the other way. Evidence on the side, for P2."""
        rows = []
        for a in order:
            if not match.usable(a):
                continue
            for d, b in self.M.vx[a].items():
                if not match.usable(b) or P.vx[match.pd[a]].get(d) == match.pd[b] or match.pd[a] == match.pd[b]:
                    continue
                dz = P.rooms[match.pd[b]]['z'] - P.rooms[match.pd[a]]['z']
                if (d in COMPASS and abs(dz) > 1) or (d == 'u' and dz < 0) or (d == 'd' and dz > 0):
                    rows.append({'from': self.keys[a], 'exit': d, 'to': self.keys[b], 'dz': dz})
        return rows


# --- Output ------------------------------------------------------------------------------------------------

def totals(match):
    tally = collections.Counter(match.conf.values())
    methods = collections.Counter(match.method[m] for m in match.pd if match.usable(m))
    return {'mmapper_rooms': len(match.M.rooms), 'pandora_rooms': len(match.P.rooms), 'seeds': len(match.seeds),
            'seeds_unchecked': len(match.unchecked),
            'rejected_seeds': dict(collections.Counter(row[2] for row in match.rejected)),
            'high': tally['high'], 'medium': tally['medium'], 'low': tally['low'], 'methods': dict(methods),
            'ties': len(match.tie), 'conflicts': len(match.conflicts),
            'unmatched_pd': len(match.P.rooms) - len(match.back)}


def dump(data, path):
    """JSON with one room a line, so that a regenerated file diffs by room."""
    lines = ['{']
    for name, value in data.items():
        if name in ('rooms', 'low'):
            rows = ['  %s: %s' % (json.dumps(k), json.dumps(v, sort_keys=True)) for k, v in sorted(value.items())]
            lines.append(' %s: {\n%s\n },' % (json.dumps(name), ',\n'.join(rows)) if rows else ' %s: {},' % json.dumps(name))
        elif name == 'areas':
            lines.append(' "areas": {\n%s\n },' % ',\n'.join(
                '  %s: {\n%s\n  }' % (json.dumps(k), ',\n'.join('   %s: %s' % (json.dumps(f), json.dumps(x)) for f, x in v.items()))
                for k, v in value.items()))
        else:
            lines.append(' %s: %s,' % (json.dumps(name), json.dumps(value)))
    lines[-1] = lines[-1].rstrip(',')
    lines.append('}')
    with open(path, 'w', encoding='utf-8') as handle:
        handle.write('\n'.join(lines) + '\n')


def build(match, areas, configs, keys, head, previous=None, order=()):
    data = dict(head)
    data['totals'] = totals(match)
    rooms, low, out = {}, {}, {}
    if previous and all(previous.get(k) == head[k] for k in ('schema', 'source', 'sha1', 'map')):
        asked = {cfg['name'] for cfg in configs}
        out = {name: area for name, area in previous.get('areas', {}).items() if name not in asked}
        kept = {k for area in out.values() for k in area['mask'] + area['border']}
        rooms = {k: v for k, v in previous.get('rooms', {}).items() if k in kept}
        low = {k: v for k, v in previous.get('low', {}).items() if k in kept}
    for cfg in configs:
        out[cfg['name']], scope = areas.result(cfg, match, match.P)
        for m in scope:
            if m in match.pd:
                (rooms if match.usable(m) else low)[keys[m]] = match.entry(m)
    out = {name: out[name] for name in list(order) + list(out) if name in out}
    data['areas'] = out
    data['rooms'], data['low'] = rooms, low
    for field in ('unmatched_pd', 'conflicts', 'rejected_seeds'):
        merged = [row for area in out.values() for row in area[field]]
        data[field] = sorted(set(merged)) if field == 'unmatched_pd' else [row for i, row in enumerate(merged) if row not in merged[:i]]
    return data


def report(data, match=None, areas=None):
    t = data['totals']
    print('Pandora %s against %s' % (data['source'], data['map']['file']))
    print('  %d MMapper rooms, %d Pandora rooms; %d seeds (%d unchecked), rejected %s' % (
        t['mmapper_rooms'], t['pandora_rooms'], t['seeds'], t['seeds_unchecked'], t['rejected_seeds'] or 'none'))
    print('  matched over the whole map: high %d, medium %d, low %d (not used); by method %s; %d ties, %d conflicts, '
          '%d Pandora rooms unmatched' % (t['high'], t['medium'], t['low'], t['methods'], t['ties'], t['conflicts'], t['unmatched_pd']))
    for name, area in data['areas'].items():
        m = area['matched']
        print('\nArea %s%s (%s, step %s): %d rooms, high %d, medium %d, low %d, unmatched %d: %.1f%% -> %s' % (
            name, ' [draft]' if area['draft'] else '', area['kind'], area['step'], area['rooms'], m['high'], m['medium'],
            m['low'], m['unmatched'], 100 * area['rate'], 'ok' if area['ok'] else area['message']))
        print('  offsets pd - 2*mm (rooms): %s; Pandora z %s' % (
            ', '.join('%s x%d' % (tuple(o), n) for o, n in area['offsets']), area['pd_z']))
        for row in area['anchors'] + area['checks']:
            print('  %-3s %-52s %s via %s: pd %s -> %s, step %s: %s' % (
                row['id'], row['name'], row['conf'] or 'unmatched', row['exit'], row['pd_from'], row['pd'],
                row.get('pd_step'), ('ok' + (' (medium accepted: %s)' % row['accept_why'] if row.get('accepted') else ''))
                if row['ok'] else 'NOT OK, ' + row['why']))
        print('  %d border rooms, %d Pandora rooms left over, %d conflicts, %d rejected seeds, %d exits in the z audit' % (
            len(area['border']), len(area['unmatched_pd']), len(area['conflicts']), len(area['rejected_seeds']), len(area['z_audit'])))
        if match is None:
            continue
        back = areas.by_key
        label = lambda k: '%s %r' % (k, match.M.rooms[back[k]]['name'])
        for row in area['conflicts']:
            print('    conflict: pd %d %r kept by %s, lost by %s (scores %s, %s)' % (
                row['pd'], match.P.rooms[row['pd']]['name'], label(row['kept']), label(row['lost']),
                row.get('kept_score'), row.get('lost_score')))
        for row in area['rejected_seeds']:
            print('    rejected seed: %s -> pd %d (%s%s), now %s' % (
                label(row['room']), row['pd'], row['why'], ', off by %s' % row['deviation'] if 'deviation' in row else '',
                'pd %d at %s' % tuple(row['now']) if row['now'] else 'unmatched'))
        for k in area['unmatched']:
            i = back[k]
            state = 'low, pd %d' % match.pd[i] if i in match.pd else 'no Pandora room'
            print('    unused: %s at mm %s (%s)' % (label(k), (match.M.rooms[i]['x'], match.M.rooms[i]['y']), state))
        for k in area['mask']:
            i = back[k]
            if match.usable(i) and match.method[i] != 'seed':
                print('    %s by %s: %s -> pd %d, %d voters (%s)%s' % (
                    match.conf[i], match.method[i], label(k), match.pd[i], match.votes[i],
                    ', '.join(str(match.pd[b]) for b in sorted(match.agree[i])), ' tie' if i in match.tie else ''))
        for q in area['unmatched_pd']:
            room = match.P.rooms[q]
            print('    Pandora only: pd %d %r at %s' % (q, room['name'], (room['x'], room['y'], room['z'])))


# --- Hold-out tests ----------------------------------------------------------------------------------------

def wilson(good, n, z=2.576):
    """The lower end of the 99% Wilson interval of good/n."""
    if not n:
        return 0.0
    p = good / n
    return (p + z * z / (2 * n) - z * math.sqrt(p * (1 - p) / n + z * z / (4 * n * n))) / (1 + z * z / n)


def holdout(mm, pd, truth, hidden, blank=False, scope=None, rewire=0.0, seed=1):
    """Hide `hidden` seeds (and, with `blank`, give them all one name and description, as a maze has), match
    again, and count how the hidden rooms came out. `rewire` is the share of the hidden rooms that get one exit
    pointed at another hidden room up to 2 hops away: a world that changed. Returns {tier: [right, wrong]} and
    the hidden count."""
    if rewire:
        rng, mm = random.Random(seed), dict(mm)
        for a in rng.sample(sorted(hidden), int(len(hidden) * rewire)):
            near = {b for d in mm[a]['exs'] for b in mm[a]['exs'][d]}
            near |= {c for b in list(near) if b in mm for d in mm[b]['exs'] for c in mm[b]['exs'][d]}
            ways = sorted(d for d, t in mm[a]['exs'].items() if len(t) == 1)
            choice = sorted(b for b in near if b in hidden and b != a)
            if ways and choice:
                d = rng.choice(ways)
                choice = [b for b in choice if b != mm[a]['exs'][d][0]] or choice
                mm[a] = dict(mm[a], exs=dict(mm[a]['exs'], **{d: [rng.choice(choice)]}))
    M = Side(mm, blank=hidden if blank else ())
    P = Side(pd, blank={truth[m] for m in hidden} if blank else ())
    match = Matcher(M, P, hide=hidden).run()
    out = {'high': [0, 0], 'medium': [0, 0], 'low': [0, 0]}
    for m in hidden:
        if m in match.pd and (scope is None or m in scope):
            out[match.conf[m]][match.pd[m] != truth[m]] += 1
    return out, sum(1 for m in hidden if scope is None or m in scope)


def holdout_sets(M, truth, share=0.2, seed=1, radius=3):
    """A random fifth of the seeds, and whole neighbourhoods (every seed within `radius` hops) up to a fifth."""
    rng = random.Random(seed)
    ids = sorted(truth)
    scattered = set(rng.sample(ids, int(len(ids) * share)))
    blocks = set()
    for centre in rng.sample(ids, len(ids)):
        if len(blocks) >= len(ids) * share:
            break
        blocks |= {b for b in M.within(centre, radius) | {centre} if b in truth}
    return scattered, blocks


def holdout_lines(name, tally, hidden):
    used = [tally['high'][0] + tally['medium'][0], tally['high'][1] + tally['medium'][1]]
    n = sum(used)
    precision = used[0] / n if n else 1.0
    line = '%s: %d hidden, %d matched again at high or medium, %d wrong: precision %.4f (99%% Wilson lower bound %.4f), recall %.3f' % (
        name, hidden, n, used[1], precision, wilson(used[0], n), n / hidden if hidden else 0)
    line += '; high %d/%d wrong, medium %d/%d wrong, low %d/%d wrong' % (
        tally['high'][1], sum(tally['high']), tally['medium'][1], sum(tally['medium']), tally['low'][1], sum(tally['low']))
    return precision, line


# --- The self-test: a made-up pair of maps -----------------------------------------------------------------

def synthetic():
    """A 7 x 6 town on both maps, with a cellar MMapper draws far away, a road MMapper split, a road MMapper
    merged, a room that moved, an edited room, a river of twins, a renamed dead end and a zone Pandora lacks."""
    mm, pd = {}, {}
    words = 'stone ash birch crow dusk elm fern gorse heath iron jade kelp lark moss'.split()

    def text(tag):
        rng = random.Random(tag)
        return ' '.join(rng.choice(words) for _ in range(40)) + ' ' + tag

    def add(side, i, name, desc, x, y, z=0, area='Town', server=True):
        if side is mm:
            mm[i] = dict(name=name, desc=desc + '\n', area=area, server=str(1000 + i) if server else '', terrain='CITY',
                         x=x, y=y, z=z, ex={}, exs={}, xf={})
        else:
            pd[i] = dict(name=name, desc=desc.replace(' ', '|', 1), region='x', terrain='CITY', x=x, y=y, z=z, ex={})

    def join(side, a, d, b, both=True):
        opposite = {'n': 's', 's': 'n', 'e': 'w', 'w': 'e', 'u': 'd', 'd': 'u'}
        for s, way, t in ((a, d, b),) + (((b, opposite[d], a),) if both else ()):
            if side is mm:
                mm[s]['ex'][way], mm[s]['exs'][way], mm[s]['xf'][way] = t, [t], set()
            else:
                pd[s]['ex'][way] = t

    grid = lambda x, y: 100 + x * 10 + y
    for x in range(7):
        for y in range(6):
            name, desc = 'Street %d %d' % (x, y), text('street %d %d' % (x, y))
            add(mm, grid(x, y), name, desc, x, y)
            if (x, y) == (3, 3):  # the moved room: Pandora has another room here, and this text far away
                add(pd, grid(x, y), 'Old Yard', text('old yard'), 2 * x + 10, 2 * y + 20, -2)
            else:
                add(pd, grid(x, y), name, desc, 2 * x + 10, 2 * y + 20, -2)
    for x in range(7):
        for y in range(6):
            for side in (mm, pd):
                if x < 6:
                    join(side, grid(x, y), 'e', grid(x + 1, y))
                if y < 5:
                    join(side, grid(x, y), 'n', grid(x, y + 1))
    add(pd, 900, 'Street 3 3', text('street 3 3'), 300, 300, -2)
    join(pd, grid(6, 5), 'u', 900)
    # The cellar: under the town in Pandora, a sheet far to the east in MMapper. 204 is edited, 207 renamed.
    for n in range(8):
        name, desc = 'Cellar %d' % n, text('cellar %d' % n)
        add(mm, 200 + n, 'Cold Store' if n == 7 else name, desc + (' and a rat' if n == 4 else ''), 60 + n % 4, 40 + n // 4, 0, 'Cellar', server=n % 2 == 0)
        add(pd, 200 + n, name, text('other') if n == 7 else desc, 2 * (n % 4) + 10, 2 * (n // 4) + 20, -26)
    for side in (mm, pd):
        join(side, grid(0, 0), 'd', 200)
        for n in range(3):
            join(side, 200 + n, 'e', 201 + n)
        join(side, 200, 'n', 204)
        join(side, 201, 'n', 205)
        join(side, 205, 'e', 206)
        join(side, 206, 'e', 207)
    # The split: one road room in Pandora, two in MMapper. The merge: two in Pandora, one in MMapper.
    for i, x in ((300, 7), (301, 8), (302, 9)):
        add(mm, i, 'Far Gate' if i == 302 else 'A Long Road', text('far gate' if i == 302 else 'long road'), x, 2)
    add(pd, 300, 'A Long Road', text('long road'), 24, 24, -2)
    add(pd, 302, 'Far Gate', text('far gate'), 26, 24, -2)
    join(mm, grid(6, 2), 'e', 300), join(mm, 300, 'e', 301), join(mm, 301, 'e', 302)
    join(pd, grid(6, 2), 'e', 300), join(pd, 300, 'e', 302)
    add(mm, 400, 'A Narrow Lane', text('narrow lane'), 2, 6)
    add(mm, 402, 'North Gate', text('north gate'), 2, 7)
    for i, y in ((400, 32), (401, 34)):
        add(pd, i, 'A Narrow Lane', text('narrow lane'), 14, y, -2)
    add(pd, 402, 'North Gate', text('north gate'), 14, 36, -2)
    join(mm, grid(2, 5), 'n', 400), join(mm, 400, 'n', 402)
    join(pd, grid(2, 5), 'n', 400), join(pd, 400, 'n', 401), join(pd, 401, 'n', 402)
    # A river of four twins between two streets, the same length on both maps.
    for n in range(4):
        add(mm, 500 + n, 'The River', text('river'), -1 - n, 0)
        add(pd, 500 + n, 'The River', text('river'), 8 - 2 * n, 20, -3)
    for side in (mm, pd):
        join(side, grid(0, 0), 'w', 500)
        for n in range(3):
            join(side, 500 + n, 'w', 501 + n)
        join(side, 503, 'n', grid(0, 1), both=False)
        join(side, grid(0, 1), 'w', 503, both=False)
    # A zone MMapper has and Pandora lacks.
    for n in range(5):
        add(mm, 600 + n, 'New Hall %d' % n, text('new hall %d' % n), 20 + n, 20, 0, 'Newtown')
        if n:
            join(mm, 599 + n, 'e', 600 + n)
    join(mm, grid(6, 0), 'd', 600)
    config = [
        {'name': 'cellar', 'kind': 'local_space',
         'anchors': [{'id': 'A1', 'from': 'mume:1100', 'exit': 'd', 'room': 'mume:1200', 'pd': 200, 'pd_from': 100}],
         'checks': [{'id': 'C1', 'from': 'map:201', 'exit': 'n', 'room': 'map:205', 'pd': 205}],
         'stop': {'areas': ['Cellar']}},
        {'name': 'newtown', 'anchors': [{'id': 'N1', 'from': 'mume:1160', 'exit': 'd', 'room': 'mume:1600'}],
         'stop': {'areas': ['Newtown']}},
        {'name': 'river', 'kind': 'surface', 'rooms': ['mume:1500', 'mume:1501', 'mume:1502', 'mume:1503'], 'draft': True},
        {'name': 'east', 'anchors': [{'id': 'X1', 'from': 'mume:1162', 'exit': 'e', 'room': 'mume:1300'}],
         'stop': {'max_rooms': 2}},
    ]
    return mm, pd, config


def selftest():
    mm, pd, config = synthetic()
    M, P = Side(mm), Side(pd)
    keys = overlay_keys(mm)
    match = Matcher(M, P).run()
    areas = Areas(mm, M, keys)
    data = build(match, areas, config, keys, {'schema': 1, 'source': 'selftest', 'sha1': '', 'map': {'file': 'selftest', 'sha1': ''}})
    failures = []

    def check(ok, what):
        print('%s %s' % ('ok  ' if ok else 'FAIL', what))
        if not ok:
            failures.append(what)

    grid = lambda x, y: 100 + x * 10 + y
    check(all(match.pd.get(grid(x, y)) == grid(x, y) and match.conf[grid(x, y)] == 'high'
              for x in range(7) for y in range(6) if (x, y) != (3, 3)), 'the 41 unchanged streets are seeds at high')
    check(grid(3, 3) not in match.pd and any(m == grid(3, 3) and p == 900 and why == 'offset' for m, p, why, _ in match.rejected),
          'the moved room: its seed is rejected by its offset and it takes no Pandora room')
    check(900 not in match.back and grid(3, 3) not in match.back, 'the moved room: both Pandora rooms are left over')
    check(match.pd.get(300) == 300 and match.pd.get(301) == 300 and sorted(match.method[m] for m in (300, 301)) == ['split', 'vote'],
          'the split: both MMapper road rooms share the one Pandora room, one as a split')
    check(match.pd.get(400) in (400, 401) and match.conf[400] == 'medium' and 400 in match.tie
          and len({400, 401} - set(match.back)) == 1, 'the merge: one to one, a tie at medium, the other Pandora room left over')
    check(all(match.pd.get(200 + n) == 200 + n and match.conf[200 + n] == 'high' for n in range(7) if n != 4),
          'the cellar MMapper draws elsewhere: its seeds hold by their exits, whatever the offset')
    check(match.pd.get(204) == 204 and match.method[204] == 'text' and match.conf[204] == 'high',
          'the edited room: high by one high voter and its nearly unchanged, unique text')
    check(207 not in match.pd, 'the renamed and rewritten dead end is not matched')
    check(all(match.pd.get(500 + n) == 500 + n and match.conf[500 + n] == 'medium' and match.method[500 + n] == 'vote' for n in range(4)),
          'the river of twins: matched from both ends, medium (no room of it has two high voters)')
    check(not any(600 + n in match.pd for n in range(5)), 'the zone Pandora lacks is not matched')
    cellar, newtown, east = data['areas']['cellar'], data['areas']['newtown'], data['areas']['east']
    check(cellar['rooms'] == 8 and cellar['ok'] and cellar['rate'] == 0.875 and cellar['anchors_ok']
          and cellar['anchors'][0]['pd_step'] == [0, 0, -24], 'the cellar area: 8 rooms by traversal, 7 matched, anchor and check at high')
    check(not newtown['ok'] and newtown['message'].startswith('refused') and not newtown['anchors_ok'],
          'the new zone is refused with a message, its anchor not ok')
    check(east['mask'] == ['mume:1300', 'mume:1301'], 'a traversal stops at max_rooms')
    way = {'id': 'R1', 'from': 'mume:1100', 'exit': 'w', 'room': 'mume:1500', 'pd': 500}
    plain, taken = areas.check(way, match, P), areas.check(dict(way, accept='medium', accept_why='twins'), match, P)
    check(not plain['ok'] and 'medium' in plain['why'] and taken['ok'] and taken['accepted'] == 'medium' and taken['accept_why'] == 'twins'
          and not areas.check(dict(way, accept='medium'), match, P)['ok']
          and not areas.check(dict(way, accept='low', accept_why='twins'), match, P)['ok']
          and not areas.check(dict(way, accept='medium', accept_why='twins', pd=501), match, P)['ok']
          and not areas.check(dict(way, accept='medium', accept_why='twins'), match, P, True)['ok'],
          'a check at medium fails; with accept and its reason it passes; no reason, another Pandora room or an anchor: it fails')
    check(data['areas']['river']['mask'] == ['mume:1500', 'mume:1501', 'mume:1502', 'mume:1503'] and data['areas']['river']['draft'],
          'a hand list is a mask')
    check(keys[200] == 'mume:1200' and keys[201] == 'mm:201' and len(set(keys.values())) == len(keys),
          'rooms are keyed as the overlay keys them (FIX.915: a map id, never the room\'s content)')
    check(fingerprint_text(mm, 201).endswith('CITY\nE,N,W\nCellar 2\nCellar 5\nCellar 0'), 'the fingerprint is the catalogue\'s text')
    check(set(data['rooms']) >= set(cellar['mask']) - set(cellar['unmatched']) and 'mume:1100' in data['rooms']
          and data['rooms']['mume:1200'] == {'pd': 200, 'conf': 'high', 'method': 'seed', 'score': 9.0, 'votes': 3, 'agree': 'neu',
                                             'offset': [-110, -60], 'pd_at': [10, 20, -26]}, 'the output holds the areas\' rooms and their border')
    check(sorted(set(data['unmatched_pd']) & {207, 401, 400}) in ([207, 401], [207, 400]) or 207 in data['unmatched_pd'],
          'the Pandora rooms left over are listed')
    truth = dict(match.seeds)
    scattered, blocks = holdout_sets(M, truth, share=0.2, seed=3, radius=1)
    for name, hidden, blank in (('scattered', scattered, False), ('blocks, blanked', blocks, True)):
        tally, n = holdout(mm, pd, truth, hidden, blank)
        wrong = tally['high'][1] + tally['medium'][1]
        check(wrong == 0 and tally['high'][0] + tally['medium'][0] > 0, 'hold-out (%s): %d hidden, %d matched again, none wrong' % (
            name, n, tally['high'][0] + tally['medium'][0]))
    print('selftest: %s' % ('%d FAILED' % len(failures) if failures else 'passed'))
    return failures


# --- Command line ------------------------------------------------------------------------------------------

def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    ap.add_argument('--map', default=store_paths.map_path())
    ap.add_argument('--pandora', default=store_paths.pandora())
    ap.add_argument('--areas', default=os.path.join(ROOT, 'data/world/pandora_areas.json'))
    ap.add_argument('--out')
    ap.add_argument('--area')
    ap.add_argument('--all', action='store_true')
    ap.add_argument('--report', action='store_true')
    ap.add_argument('--holdout', action='store_true')
    ap.add_argument('--selftest', action='store_true')
    ap.add_argument('--dry', action='store_true')
    ap.add_argument('--dump')
    a = ap.parse_args(argv)
    if a.selftest:
        return 1 if selftest() else 0
    if not a.area and not a.all:
        ap.error('name an area with --area=<name>, or --all')
    if not a.out and not a.dry:
        ap.error('--out=<file> (the bake makes it as step 1m: python3 -m bake.step_folders try 1m)')
    for path in (a.map, a.pandora):
        if not os.path.exists(path):
            print('missing %s (the Pandora file: see the head of this script)' % path, file=sys.stderr)
            return 2
    with open(a.areas, encoding='utf-8') as handle:
        configs = json.load(handle)['areas']
    names = [cfg['name'] for cfg in configs]
    if a.area:
        configs = [cfg for cfg in configs if cfg['name'] == a.area]
        if not configs:
            print('no area %r in %s' % (a.area, a.areas), file=sys.stderr)
            return 2
    mm, pd = load_mmapper(a.map), load_pandora(a.pandora)
    M, P = Side(mm), Side(pd)
    keys = overlay_keys(mm)
    match = Matcher(M, P).run()
    areas = Areas(mm, M, keys)
    head = {'schema': 1, 'source': 'pandoramapper210_530/mume.xml', 'sha1': file_hash(a.pandora, 'sha1'),
            'map': {'file': map_seed.file_name(a.map), 'sha1': file_hash(a.map, 'sha1')}}
    previous = None
    if a.area and a.out and os.path.exists(a.out):
        with open(a.out, encoding='utf-8') as handle:
            previous = json.load(handle)
    data = build(match, areas, configs, keys, head, previous, names)
    if not a.dry:
        dump(data, a.out)
    if a.dump:
        with open(a.dump, 'w', encoding='utf-8') as handle:
            json.dump({keys[m]: match.entry(m) for m in sorted(match.pd)}, handle, indent=0, sort_keys=True)
    if a.report:
        report(data, match, areas)
    failed = False
    for cfg in configs:
        area = data['areas'][cfg['name']]
        bad = [] if area['ok'] else [area['message']]
        bad += ['%s: %s' % (row['id'], row['why']) for row in area['anchors'] + area['checks'] if not row['ok']]
        print('%s%s: %d rooms, %.1f%% at high or medium%s' % (
            cfg['name'], ' [draft]' if area['draft'] else '', area['rooms'], 100 * area['rate'],
            ''.join('\n  ' + line for line in bad) if bad else ', anchors ok'))
        failed = failed or (bool(bad) and not area['draft'])
    if a.holdout:
        truth = dict(match.seeds)
        scattered, blocks = holdout_sets(M, truth)
        tally, n = holdout(mm, pd, truth, scattered)
        precision, line = holdout_lines('hold-out, a random 20% of the seeds', tally, n)
        print(line)
        failed = failed or precision < 0.99
        wrong_high = tally['high'][1]
        for name, hidden, blank, rewire in (('hold-out, whole neighbourhoods (3 hops)', blocks, False, 0.0),
                                            ('hold-out, whole neighbourhoods with their text blanked', blocks, True, 0.0),
                                            ('hold-out, the same with 5% of their rooms given a false exit', blocks, True, 0.05)):
            tally, n = holdout(mm, pd, truth, hidden, blank, rewire=rewire)
            wrong_high += tally['high'][1]
            print(holdout_lines(name, tally, n)[1])
        if wrong_high:
            print('hold-out: %d rooms came out high and wrong' % wrong_high)
            failed = True
        for cfg in configs:
            inside = set(areas.mask(cfg)[0])
            hidden = {m for m in truth if m in inside}
            for blank in (False, True):
                print(holdout_lines('hold-out, every seed of %s hidden%s' % (cfg['name'], ' and blanked' if blank else ''),
                                    *holdout(mm, pd, truth, hidden, blank))[1])
    return 1 if failed else 0


if __name__ == '__main__':
    sys.exit(main())
