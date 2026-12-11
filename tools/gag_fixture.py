#!/usr/bin/env python3
"""Writes the Gag engines' shared fixture (FEAT.34, tests/gag_engine_smoke.gd): a captured session's lines and 5000
rules in gags.txt's syntax, drawn from them with a fixed seed, so the run is the same every time.

    python3 tools/gag_fixture.py [--logs=<keep>/mume-logs/elvenrunes] [--out=tests/fixtures/gags]

The session is the first LINES lines (blank ones out) of the logs named in SESSION; the rules are drawn from the lines
of every log under --logs (sorted, seeded), so some match the session and most do not, as a real Gag list would.
"""
import argparse
import os
import random
import re

import sys
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # the project, for the package bake
from bake.shared import paths as store_paths

SESSION = ["2013-09-16_Tunnelvision_Beebop.txt", "2013-09-27_Session-fights_Lysithea.txt",
           "2017-05-07_In-The-Belly-Of-The-Beast_Durrin.txt"]
LINES = 3000
RULES = 5000
SEED = 15
SPECIAL = re.compile(r"[\\*%{}]")


def quote(text: str) -> str:
    return SPECIAL.sub(lambda m: "\\" + m.group(0), text)


def lines_of(path: str) -> list[str]:
    with open(path, encoding="utf-8", errors="replace") as handle:
        return [line.rstrip("\r\n").strip() for line in handle]


def rule_from(line: str, rng: random.Random) -> str:
    words = line.split(" ")
    kind = rng.random()
    if kind < 0.30 or len(words) < 3:
        return quote(line)
    if kind < 0.55:
        keep = rng.randint(1, min(3, len(words) - 1))
        return quote(" ".join(words[:keep])) + " *"
    if kind < 0.70:
        return "%w " + quote(" ".join(words[1:]))
    if kind < 0.78:
        out = [("%d" if w.isdigit() else quote(w)) for w in words]
        if out == [quote(w) for w in words]:
            out[-1] = "*"
        return " ".join(out)
    if kind < 0.85:
        at = rng.randrange(1, len(words))
        return " ".join(quote(w) for w in words[:at]) + " {" + quote(words[at]) + "|nothing} *"
    if kind < 0.95:
        first = words[0]
        cut = max(1, len(first) // 2)
        return quote(first[:cut]) + "*" + quote(" ".join(words[1:]))
    return "re:" + re.escape(words[0]) + r" \S+ " + re.escape(words[2]) + ".*"


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--logs", default=os.path.join(store_paths.keep(), "mume-logs", "elvenrunes"))
    parser.add_argument("--out", default="tests/fixtures/gags")
    args = parser.parse_args()
    session: list[str] = []
    for name in SESSION:
        session.extend(line for line in lines_of(os.path.join(args.logs, name)) if line)
    session = session[:LINES]
    pool: list[str] = []
    for name in sorted(os.listdir(args.logs)):
        if name.endswith(".txt") and not name.endswith(".comments.txt"):
            pool.extend(line for line in lines_of(os.path.join(args.logs, name)) if len(line) > 3 and not line.endswith(">"))
    rng = random.Random(SEED)
    rules: list[str] = []
    seen: set[str] = set()
    while len(rules) < RULES:
        # A third from the session itself, so a good share of its lines are gagged.
        line = rng.choice(session if rng.random() < 0.33 else pool)
        if line.endswith(">") or line.startswith("#") or (line.startswith("[") and line.endswith("]")):
            continue
        rule = rule_from(line, rng)
        if rule not in seen and " @ " not in rule:
            seen.add(rule)
            rules.append(rule)
    os.makedirs(args.out, exist_ok=True)
    with open(os.path.join(args.out, "session_lines.txt"), "w", encoding="utf-8") as handle:
        handle.write("\n".join(session) + "\n")
    with open(os.path.join(args.out, "rules_5000.txt"), "w", encoding="utf-8") as handle:
        handle.write("# Drawn by tools/gag_fixture.py (seed %d) from the elvenrunes logs.\n" % SEED)
        groups = ["combat", "movement", "spam", "chatter", "misc"]
        per = RULES // len(groups)
        for index, group in enumerate(groups):
            handle.write("[%s]\n" % group)
            handle.write("\n".join(rules[index * per:(index + 1) * per]) + "\n")


if __name__ == "__main__":
    main()
