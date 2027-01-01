from __future__ import annotations

import collections
import itertools
import re

from bake.shared import lexicon
from bake.shared.common import WATERY

WAYS = "north|south|east|west|northeast|northwest|southeast|southwest"
VERB = (r"(?:flow\w*|run\w*|turn\w*|travel\w*|head\w*|wind\w*|meander\w*|mov\w*|continu\w*|cours\w*|drift\w*|rush\w*|pour\w*|tumbl\w*"
        r"|cascad\w*|wend\w*|snak\w*|bend\w*|curv\w*|swe\w*p\w*)")
MOTION = r"(?:flow\w*|run\w*|travel\w*|head\w*|cours\w*)"
WATER_WORD = re.compile(r"\b(?:waters?|rivers?|streams?|brooks?|currents?|flows?|rivulets?|channel|it|anduin|bruinen|glanduin|sirannon"
                        r"|gladden|celebrant|silverlode|loudwater|hoarwell|greyflood|brandywine)\b")
DRY_SUBJECT = re.compile(r"\b" + lexicon.dry_nouns() + r"\b(?:\s+\w+){0,6}?\s+" + VERB + r"\b")
FROM_TO = re.compile(r"from (?:the )?(%s)\b(?:\s+\w+){0,3}?\s+to(?:wards)? (?:the )?(%s)\b" % (WAYS, WAYS))
OUT_WARD = re.compile(r"\b%s\b(?:\s+\w+){0,2}?\s+(?:in (?:a |an )?)?(?:to (?:the )?|due )?(%s)(?:wards?|erly)\b" % (VERB, WAYS))
OUT_BARE = re.compile(r"\b%s\b(?: \w+ly)? (?:to the |due )?(%s)\b(?! (?:of|bank|side))" % (MOTION, WAYS))
IN_FROM = re.compile(r"(?:flow\w*|com\w*|arriv\w*) (?:in )?from (?:the )?(%s)\b" % WAYS)
UPSTREAM = re.compile(r"upstream,? (?:to(?:wards)? )?(?:the )?(%s)\b" % WAYS)
DOWNSTREAM = re.compile(r"downstream,? (?:to(?:wards)? )?(?:the )?(%s)\b" % WAYS)
JOIN_ROOMS = 2
CARRIES = ("FLOW", "FALL")


def words(desc):
    into, out = set(), set()
    for sentence in re.split(r"(?<=[.!?;])\s+", " ".join((desc or "").split()).lower()):
        if not WATER_WORD.search(sentence):
            continue
        for match in FROM_TO.finditer(sentence):
            if re.search(VERB, sentence):
                into.add(match[1])
                out.add(match[2])
        into.update(IN_FROM.findall(sentence))
        into.update(UPSTREAM.findall(sentence))
        out.update(DOWNSTREAM.findall(sentence))
        if not DRY_SUBJECT.search(sentence):
            out.update(OUT_WARD.findall(sentence))
            out.update(OUT_BARE.findall(sentence))
    return into - out, out - into


class Course:
    def __init__(self, near):
        self.near = near
        self.down = collections.defaultdict(set)
        self.up = collections.defaultdict(set)
        self.why = {}

    def known(self, a, b):
        return b in self.down[a] or b in self.up[a]

    def reaches(self, start, end):
        seen, todo = {start}, [start]
        while todo:
            for j in self.down[todo.pop()]:
                if j == end:
                    return True
                if j not in seen:
                    seen.add(j)
                    todo.append(j)
        return False

    def add(self, path, why):
        steps = list(itertools.pairwise(path))
        if len(set(path)) < len(path) or any(self.known(a, b) for a, b in steps) or self.reaches(path[-1], path[0]):
            return False
        for a, b in steps:
            self.down[a].add(b)
            self.up[b].add(a)
            self.why[(a, b)] = why
        return True

    def pairs(self):
        return set(self.why)


def water_near(ids, rooms):
    near = {i: set() for i in ids}
    by_way = collections.defaultdict(set)
    flagged = set()
    for i in ids:
        for way, targets, flags in rooms[i]["exits"]:
            for j in map(str, targets):
                if j in near and j != i:
                    near[i].add(j)
                    near[j].add(i)
                    by_way[(i, way)].add(j)
                    if any(f in flags for f in CARRIES):
                        flagged.add((i, j))
    return near, by_way, flagged


def word_pairs(ids, rooms, by_way):
    votes = collections.Counter()
    for i in ids:
        into, out = words(rooms[i].get("desc"))
        for way in into:
            votes.update((j, i) for j in by_way.get((i, way), ()))
        for way in out:
            votes.update((i, j) for j in by_way.get((i, way), ()))
    return sorted((pair for pair, n in votes.items() if n > votes.get(pair[::-1], 0)), key=_order)


def _order(pair):
    return tuple(int(i) for i in pair)


def _chains(course):
    seen = set()
    for a in sorted(course.near, key=int):
        for b in sorted(course.near[a], key=int):
            if course.known(a, b) or frozenset((a, b)) in seen or _inside(course, a):
                continue
            path = [a, b]
            seen.add(frozenset((a, b)))
            while _inside(course, path[-1]):
                further = [j for j in course.near[path[-1]] if j != path[-2]]
                seen.add(frozenset((path[-1], further[0])))
                path.append(further[0])
            yield path


def _inside(course, i):
    return len(course.near[i]) == 2 and not any(course.known(i, j) for j in course.near[i])


def _end_says(course, end, along):
    others = [j for j in course.near[end] if j != along]
    undirected = [j for j in others if not course.known(end, j)]
    into, out = course.up[end], course.down[end]
    if undirected:
        return None
    if into and not out:
        return "leaves"
    if out and not into:
        return "enters"
    return None


def _join_gaps(course, rooms):
    heads = {i for i in course.near if course.down[i] and not course.up[i]}
    tails = sorted((i for i in course.near if course.up[i] and not course.down[i]), key=int)
    found = []
    for tail in tails:
        paths, frontier, hits = {tail: [tail]}, [tail], []
        for depth in range(JOIN_ROOMS + 1):
            further = []
            for i in frontier:
                for j in sorted(course.near[i], key=int):
                    if j in paths or course.known(i, j):
                        continue
                    if j in heads:
                        hits.append(paths[i] + [j])
                    elif not course.up[j] and not course.down[j] and depth < JOIN_ROOMS and rooms[j]["terrain"] in WATERY:
                        paths[j] = paths[i] + [j]
                        further.append(j)
            if hits:
                break
            frontier = further
        if len(hits) == 1:
            found.append(hits[0])
    claimed = collections.Counter(path[-1] for path in found)
    return sum(course.add(path, "gap") for path in found if claimed[path[-1]] == 1)


def map_course(rooms):
    return water_course(sorted((i for i in rooms if rooms[i].get("terrain") in WATERY), key=int), rooms)


def water_course(ids, rooms):
    near, by_way, flagged = water_near(sorted(ids, key=int), rooms)
    course = Course(near)
    for a, b in sorted(flagged, key=_order):
        if not course.known(a, b) and not course.reaches(b, a):
            course.down[a].add(b)
            course.up[b].add(a)
            course.why[(a, b)] = "flag"
    said = [pair for pair in word_pairs(sorted(near, key=int), rooms, by_way) if not course.known(*pair)]
    loose = Course(near)
    loose.down.update({i: set(course.down[i]) for i in near})
    for a, b in said:
        loose.down[a].add(b)
    for a, b in said:
        if not loose.reaches(b, a):
            course.add([a, b], "word")
    refused = []
    while True:
        made = _join_gaps(course, rooms)
        refused = []
        for path in list(_chains(course)):
            first, last = _end_says(course, path[0], path[1]), _end_says(course, path[-1], path[-2])
            forward = (first == "leaves") + (last == "enters")
            backward = (first == "enters") + (last == "leaves")
            if forward and backward:
                refused.append(path)
            elif forward:
                made += course.add(path, "line")
            elif backward:
                made += course.add(path[::-1], "line")
        if not made:
            return course.pairs(), refused, course.why
