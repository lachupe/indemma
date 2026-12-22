from __future__ import annotations

import html
import json
import re

PROMPT = re.compile(r"<prompt>[^<]*</prompt>")
TAG = re.compile(r"<[^<>]*>")
COLOUR = re.compile(r"\x1b\[[0-9;]*[A-Za-z]")
BLANKS = re.compile(r"\n\s*\n+")
NAMED = re.compile(r'"name":\s*"((?:[^"\\]|\\.)*)"')
SHORT = 60
LABELS = {"mume": "MUME", "sent": "sent", "game": "game", "dropped": "dropped", "blocked": "BLOCKED", "test": "test", "passed": "passed",
          "failed": "FAILED", "session": "session", "note": "note"}


def spoken(text):
    text = COLOUR.sub("", text)
    text = PROMPT.sub(lambda m: m[0] if re.search(r"[A-Za-z]{2}", html.unescape(TAG.sub("", m[0]))) else "", text)
    words = html.unescape(TAG.sub("", text)).replace("\r", "")
    words = "".join(c if c.isprintable() or c == "\n" else " " for c in words)
    return BLANKS.sub("\n", "\n".join(line.rstrip() for line in words.split("\n"))).strip("\n")


def value(one):
    if one is None or one == "":
        return "none"
    if isinstance(one, bool):
        return "yes" if one else "no"
    if isinstance(one, float) and one.is_integer():
        return str(int(one))
    if isinstance(one, str) and one[:1] in "{[":
        names = [html.unescape(n) for n in NAMED.findall(one)]
        if names:
            return ", ".join(names[:6]) + (" and %d more" % (len(names) - 6) if len(names) > 6 else "")
        return "none" if one in ("{}", "[]") else one[:SHORT]
    return str(one)[:SHORT]


def simpler(changed):
    left = {path: pair for path, pair in changed.items() if path != "clock.hour" and value(pair[0]) != value(pair[1])}
    for path in [p for p in left if "." in p]:
        section, _, key = path.partition(".")
        most = left.get("%s.max%s" % (section, key))
        if most and most[0] is None and left[path][0] is None:
            left[path] = [None, "%s/%s" % (value(left[path][1]), value(most[1]))]
            del left["%s.max%s" % (section, key)]
    return left


def changes(changed):
    changed = simpler(changed)
    sections = {}
    counts = {}
    for path, (_, now) in changed.items():
        counts.setdefault(path.partition(".")[0], []).append(value(now) == "none")
    cleared = {section for section, gone in counts.items() if len(gone) > 1 and all(gone) and section not in ("people", "group")}
    for path, (was, now) in changed.items():
        section, _, key = path.partition(".")
        before, after = value(was), value(now)
        if section in cleared:
            sections[section] = ["cleared"]
            continue
        if section in ("people", "group") and "." not in key and (was is None or now is None):
            words = "%s %s" % ("+" if was is None else "-", after if was is None else before)
        elif section in ("people", "group"):
            words = "%s: %s" % (key.partition(".")[2] or "someone", after)
        elif not key:
            words = after
        else:
            words = "%s %s" % (key, after if before == "none" else "%s → %s" % (before, after))
        sections.setdefault(section, []).append(words)
    room = changed.get("room.name")
    if room and "room" in sections and "room" not in cleared:
        sections["room"] = [value(room[1])] + (["(%s)" % value(changed["room.id"][1])] if "room.id" in changed else [])
    return "\n".join("%s: %s" % (section, (" " if section == "room" else ", ").join(words)) for section, words in sections.items())


def story(entry):
    who = entry.get("from")
    if who == "mume" and "text" in entry:
        words = spoken(entry["text"])
        return ("mume", words) if words.strip() else None
    if who in ("client", "server") and "text" in entry:
        return "sent", entry["text"].strip() or "(an empty line)"
    if who in ("core", "engine"):
        if entry.get("kept") is False:
            return "dropped", "%s: %s" % (entry.get("package") or "a package", entry.get("why", ""))
        words = changes(entry.get("changed") or {})
        return ("game", words) if words else None
    if who == "guard":
        if "refused" in entry:
            return "blocked", "%s: %s" % (entry["refused"], entry.get("why", ""))
        return "session", str(entry.get("closed") or entry.get("held") or entry.get("why") or "")
    if who == "test":
        kind, _, words = str(entry.get("test", "")).partition(" ")
        name, _, words = words.partition(" | ")
        if kind in ("ok", "failed"):
            return "passed" if kind == "ok" else "failed", spoken(words)
        return "test", "%s %s: %s" % (name, kind, words)
    if who == "note":
        return "note", str(entry.get("note", ""))
    if who == "reaction":
        return "note", "reaction %s: %s" % (entry.get("reaction"), entry.get("command") if entry.get("ok") else entry.get("error"))
    if who == "server":
        if "ready" in entry:
            ready = entry["ready"]
            return "session", ready.get("problem") or "the client is ready after %s s" % value(ready.get("seconds"))
        if "client" in entry:
            return "session", "the client %s" % entry["client"]
        if "kept" in entry or "left" in entry:
            return "session", str(entry.get("kept") or entry.get("left"))
        return "session", ", ".join("%s: %s" % (k, value(v)) for k, v in entry.items() if k not in ("n", "t", "from"))
    return None


def told(entry):
    try:
        found = story(entry)
    except (ValueError, TypeError, AttributeError, KeyError):
        found = ("session", json.dumps(entry, ensure_ascii=False)[:200])
    return {"kind": found[0], "label": LABELS[found[0]], "text": found[1]} if found else None
