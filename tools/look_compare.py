#!/usr/bin/env python3
"""Compares who fights whom in MUME's room lines ("X is here, fighting Y.") with Room.Chars, over the client's all-logs.

Reads only, prints only counts (no name, no line). FEAT.759's first step.
    python3 -I tools/look_compare.py FOLDER_OR_FILE...
"""
import collections
import datetime
import glob
import json
import os
import re
import sys

FIGHT = re.compile(r"^(.+?) (?:is|are) (?:[^,]*), (?:[^,]*, )?fighting (.+?)[.!]*$")
WORDS = re.compile(r"\((?:[^)]*)\)|\[(?:[^\]]*)\]")


def plain(name):
    name = WORDS.sub("", str(name)).strip().strip("*").strip().lower()
    return re.sub(r"^(the|a|an) ", "", name)


def same(one, other):
    return one == other or one.startswith(other + " ") or other.startswith(one + " ")


def when(stamp):
    return datetime.datetime.fromisoformat(stamp).timestamp()


def pairs(state):
    found = []
    for mob in state.values():
        foe = mob.get("fighting")
        if foe in (None, "", False):
            continue
        if isinstance(foe, (int, float)):
            foe = state.get(int(foe), {}).get("name", "?%d" % foe)
        found.append((plain(mob.get("name", "")), plain(foe)))
    return found


def judge(said, state):
    left = pairs(state)
    names = [plain(mob.get("name", "")) for mob in state.values()]
    result = collections.Counter()
    for who, foe in said:
        hit = next((p for p in left if same(p[0], who) and same(p[1], foe)), None)
        if hit:
            left.remove(hit)
            result["same"] += 1
        elif not any(same(name, who) for name in names):
            result["figure not listed under that name"] += 1
        elif any(same(p[0], who) for p in left):
            result["other opponent"] += 1
        else:
            result["no opponent"] += 1
    return result


def apply(state, package, payload):
    if package.endswith(".Set"):
        state.clear()
        for mob in payload:
            state[int(mob["id"])] = dict(mob)
    elif package.endswith(".Remove"):
        state.pop(int(payload if not isinstance(payload, dict) else payload.get("id", -1)), None)
    else:
        state.setdefault(int(payload["id"]), {}).update(payload)


def read(path, total):
    events = []
    with open(path, encoding="utf-8", errors="replace") as log:
        for row in log:
            parts = row.rstrip("\n").split(" ", 2)
            if len(parts) < 3 or not re.match(r"\d{4}-", parts[0]):
                continue
            try:
                events.append((when(parts[0]), parts[1], parts[2]))
            except ValueError:
                total["unreadable rows"] += 1
    state, window, checks = {}, None, []
    for at, mark, text in events:
        while checks and at >= checks[0][0]:
            _, label, said = checks.pop(0)
            for key, count in judge(said, state).items():
                total["%s: %s" % (label, key)] += count
        if window and at - window["last"] > 0.5:
            window = None
        if mark == "gmcp":
            package, _, payload = text.partition(" ")
            if package.startswith("Room.Chars."):
                try:
                    apply(state, package, json.loads(payload))
                except (ValueError, KeyError, TypeError):
                    total["unreadable packages"] += 1
        elif mark == ">" and text.strip().lower() in ("l", "look"):
            total["looks sent"] += 1
        elif mark == "<":
            found = FIGHT.match(text.strip())
            if not found:
                continue
            if window is None:
                window = {"last": at, "said": []}
                total["groups of fight lines"] += 1
                for wait, label in ((0.0, "at the lines"), (0.3, "0.3 s later"), (1.0, "1 s later")):
                    checks.append((at + wait if wait else at + 0.05, label, window["said"]))
                checks.sort(key=lambda one: one[0])
            window["last"] = at
            window["said"].append((plain(found.group(1)), plain(found.group(2))))
            total["fight lines"] += 1
    for _, label, said in checks:
        for key, count in judge(said, state).items():
            total["%s: %s" % (label, key)] += count


def main():
    files = []
    for given in sys.argv[1:]:
        files += sorted(glob.glob(os.path.join(given, "all-*.log"))) if os.path.isdir(given) else [given]
    total = collections.Counter(files=len(files))
    for path in files:
        read(path, total)
    for key in sorted(total):
        print("%-55s %d" % (key, total[key]))


main()
