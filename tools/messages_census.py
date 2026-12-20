#!/usr/bin/env python3
"""FEAT.419 census (a): every effect message the project knows of, joined from its sources, and what is read or not.

Sources, read as text (nothing is run):
  - the line table, g_affectLines[] in indemma-libs mumetext/src/mumetext/CombatLines.cpp: what MMapper reads (up,
    down, refresh, condition, wound; an AFTER_LINE ends one effect and starts its after-effect) and turns into
    MMapper.Char.Affects;
  - the log rules, indemma-libs mumeproto/resources/log/rules.json: whether a line reaches the Log, and at which
    priority;
  - data/ui/affects.json: the effects the client can show;
  - data/ui/effect_timings.json: the community table (lines and timings, ADR 0184);
  - data/combat/combat-powwow-patterns.tsv: the user's powwow patterns (group "spells & affects");
  - data/ui/message_places.json: each effect's class, and where it is shown.

    python3 tools/messages_census.py [--libs DIR] [--out FILE]

--libs defaults to the indemma-libs checkout the native library is built from (tools/native_libs.py libs-dir).

Writes a Markdown report (stdout by default): a summary per class, then one row per effect: the lines MMapper reads
per phase, the community lines MMapper lacks, the timing, whether the client shows it and whether its lines reach the
Log. The report is remade by this command, so it belongs in storage/, not in the repository.
"""
import argparse
import json
import os
import re
import subprocess
import sys

ROOT = os.path.normpath(os.path.join(os.path.dirname(__file__), ".."))

# MMapper's detail words that the affects package publishes under another name (src/parser/CharAffects.cpp, the
# condition table at its top).
MMAPPER_NAMES = {"poisoned": "poison", "blind": "blindness"}
MACRO = re.compile(r'\b(AFFECT_LINE|AFTER_LINE|CONDITION_LINE|WOUND_LINE)\s*\(\s*R"\((.*?)\)"\s*,\s*([^)]*?)\)\s*,', re.S)


def default_libs():
    sys.path.insert(0, os.path.join(ROOT, "tools"))
    import native_libs
    return native_libs.core_dir()


def mmapper_lines(libs):
    """[(regex, phase, effect)] from g_affectLines[]."""
    text = open(os.path.join(libs, "mumetext/src/mumetext/CombatLines.cpp"), encoding="utf-8").read()
    table = text.split("const AffectLine g_affectLines[] = {", 1)[1].split("\n};", 1)[0]
    found = []
    for macro, pattern, rest in MACRO.findall(table):
        args = [a.strip().strip('"') for a in rest.split(",")]
        if macro == "AFFECT_LINE":
            phase, detail = args[0].lower(), args[1]
        elif macro == "AFTER_LINE":
            found.append((pattern, "down", MMAPPER_NAMES.get(args[0], args[0])))
            phase, detail = "up", args[1]
        elif macro == "CONDITION_LINE":
            phase, detail = "up", args[0]
        else:
            phase, detail = "continuing", "wound"
        found.append((pattern, phase, MMAPPER_NAMES.get(detail, detail)))
    return found


def plain_regex(line):
    """A community line (%* = any text) as a regex for a whole line."""
    return "^" + ".*".join(re.escape(part) for part in line.split("%*")) + "$"


def sample(line):
    """A community line as one concrete line: %* becomes a word."""
    return line.replace("%*", " something.")


def rule_regex(rule):
    if "regex" in rule:
        return rule["regex"]
    if "text" in rule:
        return "^" + re.escape(rule["text"]).replace(re.escape("<N>"), ".+?") + "$"
    return None


def log_priority(rules, line):
    """The highest priority of a rules.json rule matching `line`, or None."""
    best = None
    for rule, pattern in rules:
        try:
            if re.search(pattern, line):
                best = max(best or 0, rule.get("priority", 0))
        except re.error:
            continue
    return best


def matches(pattern, line):
    try:
        return re.search(pattern.replace("(?<", "(?P<"), line) is not None
    except re.error:
        return False


def main():
    parser = argparse.ArgumentParser(description=__doc__.split("\n", 1)[0])
    parser.add_argument("--libs", default=default_libs())
    parser.add_argument("--out")
    args = parser.parse_args()

    def data(rel):
        return json.load(open(os.path.join(ROOT, rel), encoding="utf-8"))

    shown = data("data/ui/affects.json")["affects"]
    community = data("data/ui/effect_timings.json")["effects"]
    places = data("data/ui/message_places.json")
    table = places["effects"]
    by_community = {(v.get("community") or k): k for k, v in table.items()}
    rules = [(r, rule_regex(r)) for r in data_rules(args.libs) if rule_regex(r)]
    read = mmapper_lines(args.libs)
    powwow = powwow_rows()

    names = set(table) | set(shown) | {by_community.get(n.lower(), n.lower()) for n in community} | {d for _, _, d in read}
    report = ["# Game messages census (FEAT.419)", "",
              "Made by `tools/messages_census.py`; sources: MMapper `g_affectLines[]` (%d lines), `rules.json` (%d rules), "
              "`data/ui/affects.json` (%d effects), `data/ui/effect_timings.json` (%d effects), powwow patterns (%d spell "
              "and affect rows)." % (len(read), len(rules), len(shown), len(community), len(powwow)), ""]
    rows, gaps, totals = [], [], {}
    for name in sorted(names):
        cls = table.get(name, {}).get("class", "UNCLASSED")
        mine = [(p, ph) for p, ph, d in read if d == name]
        phases = {ph: sum(1 for _, x in mine if x == ph) for ph in ("up", "refresh", "down", "continuing")}
        entry = next((v for k, v in community.items() if by_community.get(k.lower(), k.lower()) == name), None)
        missing, logged = [], []
        for kind in ("starts", "ends"):
            for line in (entry or {}).get(kind, []):
                concrete = sample(line)
                if not any(matches(p, concrete) for p, _ in mine):
                    missing.append("%s: %s" % ("start" if kind == "starts" else "end", line))
                logged.append(log_priority(rules, concrete))
        seconds = (entry or {}).get("seconds")
        logged_known = [p for p in logged if p is not None]
        row = {"name": name, "class": cls, "shown": name in shown, "up": phases["up"], "refresh": phases["refresh"],
               "down": phases["down"], "continuing": phases["continuing"], "seconds": seconds,
               "log": "%d of %d" % (len(logged_known), len(logged)) if logged else "-", "missing": missing}
        rows.append(row)
        totals.setdefault(cls, {"effects": 0, "read": 0, "shown": 0, "timed": 0, "missing": 0})
        t = totals[cls]
        t["effects"] += 1
        t["read"] += 1 if mine else 0
        t["shown"] += 1 if row["shown"] else 0
        t["timed"] += 1 if seconds else 0
        t["missing"] += len(missing)
        if missing:
            gaps.extend("- %s, %s" % (name, m) for m in missing)
    report += ["## Per class", "", "| Class | Effects | MMapper reads a line | Client shows | Timed (community) | Community lines MMapper lacks |",
               "|---|---|---|---|---|---|"]
    for cls in sorted(totals):
        t = totals[cls]
        report.append("| %s | %d | %d | %d | %d | %d |" % (cls, t["effects"], t["read"], t["shown"], t["timed"], t["missing"]))
    report += ["", "## Per effect", "",
               "up / refresh / down / continuing: how many of MMapper's lines read that phase. Log: how many of the community lines a "
               "rules.json rule ranks (they reach the Log).", "",
               "| Effect | Class | Shown | up | refresh | down | continuing | Seconds | Log |", "|---|---|---|---|---|---|---|---|---|"]
    for r in rows:
        report.append("| %s | %s | %s | %d | %d | %d | %d | %s | %s |" % (
            r["name"], r["class"], "yes" if r["shown"] else "NO", r["up"], r["refresh"], r["down"], r["continuing"],
            r["seconds"] if r["seconds"] else "-", r["log"]))
    report += ["", "## Community lines MMapper does not read (%d)" % len(gaps), ""] + gaps
    unclassed = [r["name"] for r in rows if r["class"] == "UNCLASSED"]
    report += ["", "## Not in the place table (%d)" % len(unclassed), ""] + ["- " + n for n in unclassed]
    text = "\n".join(report) + "\n"
    if args.out:
        with open(args.out, "w", encoding="utf-8") as handle:
            handle.write(text)
    else:
        sys.stdout.write(text)
    return 1 if unclassed else 0


def data_rules(libs):
    return json.load(open(os.path.join(libs, "mumeproto/resources/log/rules.json"), encoding="utf-8"))["rules"]


def powwow_rows():
    path = os.path.join(ROOT, "data/combat/combat-powwow-patterns.tsv")
    with open(path, encoding="utf-8") as handle:
        header = handle.readline().rstrip("\n").split("\t")
        return [dict(zip(header, line.rstrip("\n").split("\t"))) for line in handle
                if line.startswith("spells & affects\t")]


if __name__ == "__main__":
    sys.exit(main())
