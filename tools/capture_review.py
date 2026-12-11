#!/usr/bin/env python3
"""Reads what capture mode wrote and says what to make of it (docs/current/session-and-protocol.md, "Capture mode and the wishlist").

Capture mode (src/runtime/hud/live_capture.gd, Settings > Data and logs > Capture) writes one JSON object per line to
user://captures/live/<date>.jsonl: the wishlist entry's id, the time, the room, the character, the command
that triggered it, the lines before and the lines after; or, for a GMCP entry, the package and its payload.

This tool groups those records by entry and, for each:
  - lists the distinct lines that followed the trigger, most frequent first, without prompts and blank lines;
  - proposes a pattern for each: the line anchored and escaped, numbers as \\d+, a name in the room as a group;
  - for a GMCP entry, lists the keys seen with their value types and a few values;
and prints, against the shipped wishlist, which entries would go from "wanted" to "captured".

It changes nothing unless --write is given, which sets those statuses in the wishlist file. Turning a
pattern into an MMapper package, and the status "confirmed", are a session's work, not this tool's.

    tools/capture_review.py [--captures DIR] [--wishlist data/ui/capture_wishlist.json] [--entry ID] [--write]

DIR defaults to the game's own: ~/.local/share/godot/app_userdata/<the project's name>/captures/live.

The all-log (live/all-<date>-<time>.log: every line of MUME's, every command and every package of a run, each
with its time and a mark: `<` a line, `~` the line with its colours, `?` a prompt, `>` a command sent, `gmcp` a
package, `#` a note) is summarised with --all:

    tools/capture_review.py --all FILE-OR-DIR [--out FILE.md] [--top N]

  - the lines by which of the repository's patterns matched them first: the wishlist's, the action rules' `mume`
    lines, the affects' names, the mob database's room lines, the combat patterns and help messages of data/combat;
  - the lines nothing matched, grouped by shape (numbers N, quoted text "…", names NAME, directions DIR), with
    counts and two examples each, most frequent first;
  - the login: what MUME printed before the game began and the answers as captured (never a pass phrase: the
    capture writes `> [not recorded]`);
  - the game's prompts by shape; the replies to a look or a step by their lines' kinds;
  - the GMCP packages with counts and an example, and those src/runtime/session/protocol.gd does not name.
"""
import argparse
import collections
import csv
import glob
import json
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.shared import paths as store_paths  # noqa: E402

PROMPT = re.compile(r"^[!*o=.\[#+~%:WSCR ]{0,6}(\[|<)?[A-Za-z :,\-]{0,40}>\s*$|^\S{0,8}>$")
NUMBER = re.compile(r"\d+")
SPINNER = re.compile(r"^[-\\|/]+")


def user_folder():
    """The game's user folder (user://) for a run from this checkout: Godot's app_userdata folder for the project's
    name. A release uses ~/.local/share/indemma instead (ADR 0183)."""
    name = "indemma"
    project = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "project.godot")
    try:
        with open(project, encoding="utf-8") as settings:
            for line in settings:
                if line.startswith("config/name="):
                    name = line.split("=", 1)[1].strip().strip('"')
                    break
    except OSError:
        pass
    return os.path.expanduser(os.path.join("~/.local/share/godot/app_userdata", name))


def default_captures():
    return os.path.join(user_folder(), "captures", "live")


def read_records(directory):
    records = []
    for path in sorted(glob.glob(os.path.join(directory, "*.jsonl"))):
        with open(path, encoding="utf-8") as captured:
            for number, line in enumerate(captured, 1):
                line = line.strip()
                if not line:
                    continue
                try:
                    record = json.loads(line)
                except ValueError:
                    print("%s:%d: not JSON, skipped" % (path, number), file=sys.stderr)
                    continue
                record["_file"] = os.path.basename(path)
                records.append(record)
    return records


def clean(line):
    """A captured line without the spinner MUME draws while a delayed command runs."""
    return SPINNER.sub("", line).rstrip()


def is_noise(line):
    return not line.strip() or PROMPT.match(line) is not None


def propose(line):
    """A pattern for a line: anchored, escaped, its numbers generalised."""
    escaped = re.escape(line)
    escaped = NUMBER.sub(r"\\d+", escaped)
    return "^" + escaped.replace("\\ ", " ") + "$"


def review_text(records, known):
    """The distinct lines after the trigger, with how often and in how many captures they came."""
    counts = collections.Counter()
    first_position = {}
    for record in records:
        seen = set()
        for position, raw in enumerate(record.get("lines", [])):
            line = clean(raw)
            if is_noise(line) or any(k.search(line) for k in known):
                continue
            if line not in seen:
                counts[line] += 1
                seen.add(line)
                first_position.setdefault(line, position)
    ordered = sorted(counts, key=lambda line: (-counts[line], first_position[line]))
    return [(line, counts[line], propose(line)) for line in ordered]


def review_gmcp(records):
    """The keys seen, per package: a record holds one payload, or the payloads of its window."""
    keys = collections.OrderedDict()
    for record in records:
        found = [(record.get("package", ""), record.get("payload"))] if "payload" in record else []
        found += [(item.get("package", ""), item.get("payload")) for item in record.get("payloads", [])]
        for package, payload in found:
            if not isinstance(payload, dict):
                continue
            for key, value in payload.items():
                entry = keys.setdefault("%s %s" % (package, key), {"types": set(), "values": []})
                entry["types"].add(type(value).__name__)
                if value not in entry["values"] and len(entry["values"]) < 4:
                    entry["values"].append(value)
    return keys


# -- The all-log: everything MUME sent in a run ---------------------------------------------------------------

REPO = store_paths.ROOT
ALL_LINE = re.compile(r"^(\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d\.\d{3}) (<|~|\?|>|gmcp|#)(?: (.*))?$")
NOT_RECORDED = "[not recorded]"
# A prompt of the game's, not of the login: it ends in `>`, holds no question, and is not a menu's (`Account>`).
GAME_PROMPT = re.compile(r"^(?![A-Z][a-z]+>\s*$)[^?]{0,90}>\s*$")
DIRECTION = re.compile(r"\b(north|east|south|west|up|down|above|below)(wards?)?\b")
QUOTED = re.compile(r"\"[^\"]*\"|(?<![A-Za-z])'.+'(?![A-Za-z])")
# Words that begin a sentence without being a name.
STARTERS = {"You", "Your", "The", "A", "An", "It", "There", "This", "That", "They", "Some", "What", "Who", "Ok", "Alas",
            "Exits", "In", "On", "As", "With", "Suddenly", "Nobody", "Someone", "Something", "Affected", "No", "Yes", "Sorry",
            "He", "She", "His", "Her", "Their", "To", "From", "At", "By", "If", "When", "And", "But", "Welcome", "Please"}
NAME_START = re.compile(r"^[A-Z][a-z]+(?='s\b| [a-z])")
NAME_INSIDE = re.compile(r"(?<=[a-z,;:] )(?:[A-Z][a-z'-]+)(?: (?:of |the )?[A-Z][a-z'-]+)*")
# What a creature named by "A ..." or "The ..." is said to do: the words between are its name.
VERBS = ("arrives|leaves|has arrived|is|are|was|hits|misses|tries|stands|sits|rests|sleeps|wakes|flees|panics|dies|says|"
         "looks|enters|begins|starts|stops|falls|seems|appears|gets|drops|opens|closes|picks|utters|attacks|approaches|"
         "barely|lightly|strongly|bashes|kicks|shoots|pierces|slashes|crushes|cleaves|smites|stabs|whips|bites|claws|"
         "swiftly|quickly|narrates|yells|tells|whispers|screams|growls|snarls|howls|has|can|cannot|turns|staggers|sends")
ARTICLE_NAME = re.compile(r"^(?:An?|The|Some) (?:[a-z'-]+ ){0,4}?[a-z'-]+(?= (?:%s)\b)" % VERBS)
TALK = re.compile(r"^.{1,60}? (tells? you|narrates?|says?|yells?|prays?|whispers? to you|tells? the group|sings?|shouts?|asks?) '")
LOOK_COMMAND = re.compile(r"^(l|lo|loo|look|n|e|s|w|u|d|north|east|south|west|up|down)$")
EXITS = re.compile(r"^(Exits?|Obvious exits)\b.*:")
ROOM_BLOCK = "room block (after a look or a step; Room.Info carries the room)"


def read_all_log(path):
    """The events of an all-log (or of every all-*.log in a folder): (time, mark, text, file), in the files' order."""
    paths = [path]
    if os.path.isdir(path):
        def order(name):
            found = re.match(r"all-(\d{4}-\d\d-\d\d-\d{6})(?:-(\d+))?\.log$", os.path.basename(name))
            return (found.group(1), int(found.group(2) or 1)) if found else (os.path.basename(name), 0)
        paths = sorted(glob.glob(os.path.join(path, "all-*.log")), key=order)
    events, skipped = [], 0
    for one in paths:
        with open(one, encoding="utf-8", errors="replace") as log:
            for line in log:
                found = ALL_LINE.match(line.rstrip("\n"))
                if found is None:
                    skipped += 1
                    continue
                events.append((found.group(1), found.group(2), found.group(3) or "", os.path.basename(one)))
    return events, paths, skipped


def star_pattern(line):
    """A line of the rules' or the help's, `*` or `*a Man*` standing for a name, as a pattern."""
    pieces = re.split(r"\*[^*]+\*|\*", line.strip())
    return re.compile("^" + ".+?".join(re.escape(piece) for piece in pieces) + "$")


def telling(patterns):
    """The patterns that tell something: one that takes any sentence at all, or has fewer than six letters of
    its own between its wildcards (`^A .*? .+?`), is left out."""
    kept = []
    for made in patterns:
        own = re.sub(r"\\[SsDdWwBb]|\\x[0-9a-fA-F]{2}", "", made.pattern)
        if len(re.findall(r"[A-Za-z]", own)) >= 6 and not made.search("") and not made.search("Zzq zzq zzq."):
            kept.append(made)
    return kept


def collect(value, key, found):
    """Every string in a list under `key`, wherever in the data it is."""
    if isinstance(value, dict):
        for name, inner in value.items():
            if name == key and isinstance(inner, list):
                found.extend(text for text in inner if isinstance(text, str) and text.strip())
            else:
                collect(inner, key, found)
    elif isinstance(value, list):
        for inner in value:
            collect(inner, key, found)
    return found


def load_json(path):
    """The JSON file at `path`, None where there is none; a corrupt file raises (store_paths.read_json)."""
    return store_paths.read_json(path, missing_ok=True)


def read_tsv(path):
    try:
        with open(path, encoding="utf-8", newline="") as data:
            return list(csv.DictReader(data, delimiter="\t", quoting=csv.QUOTE_NONE))
    except OSError:
        return []


def load_parsers(repo, wishlist_path):
    """What the repository knows of MUME's lines, in the order a line is tried: [(name, patterns)], patterns a
    list of patterns, a set of whole lines, or ("shapes", a set of shapes). The mobs' names come back too."""
    parsers = []
    names = set()
    patterns = []
    for entry in (load_json(wishlist_path) or {}).get("entries", []):
        trigger = entry.get("trigger") if isinstance(entry.get("trigger"), dict) else {}
        for text in [trigger.get("line", "")] + list(entry.get("known", [])):
            if text:
                try:
                    patterns.append(re.compile(text))
                except re.error:
                    pass
    parsers.append(("capture wishlist (data/ui/capture_wishlist.json)", patterns))
    rules = load_json(os.path.join(repo, "data", "ui", "action_rules.json"))
    parsers.append(("action rules (data/ui/action_rules.json, `mume`)", telling(star_pattern(line) for line in collect(rules, "mume", []))))
    affects = (load_json(os.path.join(repo, "data", "ui", "affects.json")) or {}).get("affects", {})
    affect_lines = [re.compile(r"^Affected by:")]
    if affects:
        affect_lines.append(re.compile(r"^\s*- (%s)\b" % "|".join(sorted((re.escape(key) for key in affects), key=len, reverse=True)), re.I))
    parsers.append(("affects (data/ui/affects.json, the names `stat` lists)", affect_lines))
    mobs = (load_json(os.path.join(repo, "data", "mobs", "mobs.json")) or {}).get("mobs", {})
    rooms = set()
    for mob in mobs.values() if isinstance(mobs, dict) else []:
        rooms.update(line.strip() for line in mob.get("room", []) if isinstance(line, str))
        names.update(name.strip() for name in mob.get("names", []) if isinstance(name, str) and len(name.strip()) > 2)
    parsers.append(("mob database (data/mobs/mobs.json, the room lines)", rooms))
    # The powwow patterns, a parser for each of their groups (fight skills, spells & affects, doors, ...).
    groups = collections.OrderedDict()
    for row in read_tsv(os.path.join(repo, "data", "combat", "combat-powwow-patterns.tsv")):
        try:
            groups.setdefault(row.get("group") or "other", []).append(re.compile(row.get("python_regex") or "(?!)"))
        except re.error:
            continue
    for group, found in groups.items():
        parsers.append(("powwow patterns, %s (data/combat-powwow-patterns.tsv)" % group, telling(found)))
    helped = telling(star_pattern(row["message"]) for row in read_tsv(os.path.join(repo, "data", "combat", "combat-help-matrix-variants.tsv")) if row.get("message"))
    parsers.append(("combat help (data/combat-help-matrix-variants.tsv)", helped))
    ordered = sorted(names, key=len, reverse=True)
    examples = {shape_of(row["message_example"], ordered) for row in read_tsv(os.path.join(repo, "data", "combat", "combat-help-matrix.tsv")) if row.get("message_example")}
    parsers.append(("combat help, by shape (data/combat-help-matrix.tsv)", ("shapes", examples)))
    parsers.append(("talk (Comm.Channel.Text carries it)", [TALK]))
    return parsers, names


def shape_of(line, names=()):
    """A line with what varies taken out: numbers as N, quoted text as "…", names as NAME, directions as DIR.
    `names` are names known beforehand (the mob database's, the packages'), the longest first."""
    shape = QUOTED.sub("\"…\"", line.strip())
    for name in names:
        if name in shape:
            shape = shape.replace(name, "NAME")
        lowered = name[:1].lower() + name[1:]
        if lowered != name and lowered in shape:
            shape = shape.replace(lowered, "NAME")
    shape = ARTICLE_NAME.sub("NAME", shape)
    start = NAME_START.match(shape)
    if start is not None and start.group(0) not in STARTERS:
        shape = "NAME" + shape[start.end():]
    shape = NAME_INSIDE.sub(lambda found: found.group(0) if found.group(0) in ("I", "NAME") else "NAME", shape)
    shape = DIRECTION.sub("DIR", shape)
    return NUMBER.sub("N", shape)


def prompt_shape(prompt):
    """A game prompt with its values taken out, and the marks before its fields: `!#~ HP:Fine Mana:Burning>` is
    (`<flags> HP:* Mana:*>`, `!#~`)."""
    body = prompt.strip()
    flags = re.match(r"^[^A-Za-z0-9>]*", body).group(0)
    rest = body[len(flags):]
    # Letters standing alone before the fields (a mount, a light) are marks too.
    lead = re.match(r"^(?:[A-Za-z]{1,2} )+", rest)
    if lead is not None:
        flags += lead.group(0)
        rest = rest[len(lead.group(0)):]
    rest = re.sub(r"([A-Za-z][A-Za-z '-]*):[A-Za-z-]+",
                  lambda found: ("%s:*" % found.group(1)) if found.group(1) in ("HP", "Mana", "Move", "Mount", "XP", "TP") else "NAME:*", rest)
    return ("<flags> " if flags.strip() else "") + NUMBER.sub("N", rest), flags.strip()


def match_parser(line, parsers, names, cache):
    """The first of the parsers that takes the line, or "no parser"."""
    if line in cache:
        return cache[line]
    found = "no parser"
    for name, patterns in parsers:
        if isinstance(patterns, tuple):
            hit = shape_of(line, names) in patterns[1]
        elif isinstance(patterns, set):
            hit = line.strip() in patterns
        else:
            hit = any(pattern.search(line) for pattern in patterns)
        if hit:
            found = name
            break
    cache[line] = found
    return found


def protocol_names(repo):
    """The packages src/runtime/session/protocol.gd names."""
    try:
        with open(os.path.join(repo, "src", "runtime", "session", "protocol.gd"), encoding="utf-8") as source:
            return set(re.findall(r"^const [A-Z_0-9]+: String = \"([A-Za-z.]+)\"", source.read(), re.M))
    except OSError:
        return set()


def short(text, most=160):
    return text if len(text) <= most else text[:most] + "…"


def block_shape(lines):
    """A room block as its lines' kinds: the first line a name, an `Exits:` line, the rest text."""
    kinds = []
    for index, line in enumerate(lines):
        kind = "exits" if EXITS.match(line) else "name" if index == 0 else "blank" if not line.strip() else "text"
        if kinds and kinds[-1][0] == kind:
            kinds[-1][1] += 1
        else:
            kinds.append([kind, 1])
    return ", ".join(kind if count == 1 else "%s x%d" % (kind, count) for kind, count in kinds)


def review_all(path, wishlist_path, repo=REPO, top=200):
    """The summary of an all-log, as lines of text."""
    events, paths, skipped = read_all_log(path)
    out = ["# All-log review", ""]
    if not events:
        return out + ["No all-log lines in %s." % path]
    marks = collections.Counter(mark for _, mark, _, _ in events)
    out.append("%d lines in %d file(s), %s to %s: %d of MUME's, %d prompts, %d commands (%d not recorded), %d packages.%s" % (
        len(events), len(paths), events[0][0], events[-1][0], marks["<"], marks["?"], marks[">"],
        sum(1 for _, mark, text, _ in events if mark == ">" and text == NOT_RECORDED), marks["gmcp"],
        " %d lines were not in the all-log's form and were skipped." % skipped if skipped else ""))

    # Where the game starts: the first prompt of the game's, or the first word that a character plays.
    start = len(events)
    for index, (_, mark, text, _) in enumerate(events):
        if (mark == "?" and GAME_PROMPT.match(text)) or (mark == "gmcp" and (text.startswith("Char.Vitals") or "\"game\":\"playing\"" in text)):
            start = index
            break

    parsers, names = load_parsers(repo, wishlist_path)
    names = set(names)
    for _, mark, text, _ in events:
        if mark == "gmcp" and text.startswith(("Room.Chars", "Group", "Char.Name")):
            names.update(re.findall(r"\"name\":\"([^\"]{3,60})\"", text))
    names = sorted(names, key=len, reverse=True)
    cache = {}

    # The room blocks: MUME's lines after a look or a step, up to the prompt.
    blocks, in_block, block = [], False, []
    block_lines = set()
    for index in range(start, len(events)):
        _, mark, text, _ = events[index]
        if mark == ">":
            in_block, block = LOOK_COMMAND.match(text.strip().lower()) is not None, []
        elif mark == "<" and in_block:
            if text.strip() or block:
                block.append((index, text))
        elif mark == "?" and in_block:
            while block and not block[-1][1].strip():
                block.pop()
            if block:
                blocks.append([line for _, line in block])
                block_lines.update(number for number, _ in block)
            in_block, block = False, []

    kinds = collections.Counter()
    distinct = collections.defaultdict(set)
    shapes = collections.Counter()
    examples = collections.defaultdict(list)
    for index in range(start, len(events)):
        _, mark, text, _ = events[index]
        if mark != "<":
            continue
        if not text.strip():
            kind = "blank"
        else:
            kind = match_parser(text, parsers, names, cache)
            if kind == "no parser" and index in block_lines:
                kind = ROOM_BLOCK
        kinds[kind] += 1
        distinct[kind].add(text)
        if kind == "no parser":
            shape = shape_of(text, names)
            shapes[shape] += 1
            if text not in examples[shape] and len(examples[shape]) < 2:
                examples[shape].append(text)

    out += ["", "## Lines by parser", "", "MUME's lines once the game began, by the first of the repository's patterns that matched.", "",
            "| Parser | Lines | Distinct |", "|---|---|---|"]
    for name in [name for name, _ in parsers] + [ROOM_BLOCK, "blank", "no parser"]:
        if kinds[name] or name == "no parser":
            out.append("| %s | %d | %d |" % (name, kinds[name], len(distinct[name])))

    out += ["", "## No parser: the lines by shape", "",
            "%d lines of %d shapes; N a number, \"…\" quoted text, NAME a name, DIR a direction.%s" % (
                kinds["no parser"], len(shapes), " The %d most frequent:" % top if len(shapes) > top else ""), "",
            "| Count | Shape | Examples |", "|---|---|---|"]
    for shape, count in sorted(shapes.items(), key=lambda pair: (-pair[1], pair[0]))[:top]:
        out.append("| %d | %s | %s |" % (count, short(shape).replace("|", "\\|"), " / ".join(short(example) for example in examples[shape]).replace("|", "\\|")))

    out += ["", "## The login", "", "What MUME printed before the game began, and the answers as the capture has them (a pass phrase is never recorded).", ""]
    login = [(mark, text) for _, mark, text, _ in events[:start] if mark in ("<", "?", ">") and text.strip()]
    if not login:
        out.append("Nothing before the game: the capture began with a character already playing.")
    for mark, text in login[:120]:
        out.append("    %s %s" % ({"<": " ", "?": "?", ">": ">"}[mark], short(text)))
    if len(login) > 120:
        out.append("    … %d more lines" % (len(login) - 120))
    wording = collections.Counter(text.strip() for mark, text in login if mark == "?")
    if wording:
        out += ["", "The prompts' wording:", ""] + ["- `%s` x%d" % pair for pair in wording.most_common()]

    prompts, flags = collections.Counter(), collections.Counter()
    prompt_examples = {}
    for _, mark, text, _ in events[start:]:
        if mark == "?":
            shape, flag = prompt_shape(text)
            prompts[shape] += 1
            prompt_examples.setdefault(shape, text)
            flags[flag or "(none)"] += 1
    out += ["", "## The game's prompts", "", "| Count | Shape | Example |", "|---|---|---|"]
    for shape, count in prompts.most_common(60):
        out.append("| %d | `%s` | `%s` |" % (count, shape, short(prompt_examples[shape])))
    out += ["", "The marks before the fields: " + (", ".join("`%s` x%d" % pair for pair in flags.most_common(40)) or "none") + "."]

    by_shape = collections.Counter(block_shape(block) for block in blocks)
    block_examples = {}
    for block in blocks:
        block_examples.setdefault(block_shape(block), block)
    out += ["", "## Room blocks", "", "%d replies to a look or a step (the lines up to the next prompt), by their lines' kinds." % len(blocks), ""]
    for shape, count in by_shape.most_common(12):
        out.append("- x%d: %s" % (count, shape))
        for line in block_examples[shape][:10]:
            out.append("      " + short(line))

    packages = collections.Counter()
    package_examples = {}
    for _, mark, text, _ in events:
        if mark == "gmcp":
            name, _, payload = text.partition(" ")
            packages[name] += 1
            package_examples.setdefault(name, payload)
    known = protocol_names(repo)
    out += ["", "## GMCP packages", "", "| Package | Count | In Protocol | Example |", "|---|---|---|---|"]
    for name, count in sorted(packages.items(), key=lambda pair: (-pair[1], pair[0])):
        out.append("| %s | %d | %s | `%s` |" % (name, count, "yes" if name in known else "no", short(package_examples[name], 200).replace("|", "\\|")))
    unknown = sorted(name for name in packages if name not in known)
    out += ["", "Not named in src/runtime/session/protocol.gd, so with no handler: %s." % (", ".join(unknown) or "none")]
    return out


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--all", default="", metavar="FILE-OR-DIR", help="summarise an all-log, or every all-*.log of a folder")
    parser.add_argument("--out", default="", metavar="FILE.md", help="with --all: write the summary there too")
    parser.add_argument("--top", type=int, default=200, help="with --all: how many shapes of unmatched lines to list")
    parser.add_argument("--captures", default=default_captures())
    parser.add_argument("--wishlist", default=os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))),
                                                             "data", "ui", "capture_wishlist.json"))
    parser.add_argument("--entry", default="", help="only this entry's captures")
    parser.add_argument("--write", action="store_true", help="set captured entries' status in the wishlist file")
    args = parser.parse_args(argv)

    if args.all:
        if not os.path.exists(args.all):
            print("%s: no such file or folder" % args.all, file=sys.stderr)
            return 1
        text = "\n".join(review_all(args.all, args.wishlist, top=args.top)) + "\n"
        sys.stdout.write(text)
        if args.out:
            with open(args.out, "w", encoding="utf-8") as out:
                out.write(text)
        return 0

    with open(args.wishlist, encoding="utf-8") as listed:
        wishlist = json.load(listed)
    entries = collections.OrderedDict((entry["id"], entry) for entry in wishlist.get("entries", []))
    records = read_records(args.captures)
    by_entry = collections.OrderedDict()
    for record in records:
        if args.entry and record.get("id") != args.entry:
            continue
        by_entry.setdefault(record.get("id", "?"), []).append(record)

    print("# Capture review")
    print()
    print("%d captures of %d entries, from %s" % (sum(len(v) for v in by_entry.values()), len(by_entry), args.captures))
    for entry_id, found in by_entry.items():
        entry = entries.get(entry_id, {})
        print()
        print("## %s (%d)" % (entry_id, len(found)))
        print()
        print("Need: %s" % entry.get("need", "not in the wishlist"))
        rooms = sorted({str(r.get("room", "")) for r in found if r.get("room")})
        print("Rooms: %s. Days: %s." % (", ".join(rooms) or "none named", ", ".join(sorted({r["_file"][:-6] for r in found}))))
        waits = entry.get("waits", [])
        if waits:
            print("Waits on it: %s" % "; ".join(waits))
        if entry.get("kind") == "gmcp" or any("payload" in r or "payloads" in r for r in found):
            empty = sum(1 for r in found if "payloads" in r and not r["payloads"])
            if empty:
                print("In %d of %d captures no package came while the window was open." % (empty, len(found)))
            print()
            print("| Package and key | Types | Values seen |")
            print("|---|---|---|")
            for key, what in review_gmcp(found).items():
                print("| %s | %s | %s |" % (key, ", ".join(sorted(what["types"])), ", ".join(json.dumps(v) for v in what["values"])))
            if not any(r.get("lines") for r in found):
                continue
        commands = collections.Counter(r.get("command", "") for r in found if r.get("command"))
        if commands:
            print("Commands: %s" % ", ".join("`%s` x%d" % pair for pair in commands.most_common(5)))
        known = [re.compile(p) for p in entry.get("known", [])]
        print()
        print("| Line | In captures | Proposed pattern |")
        print("|---|---|---|")
        for line, count, pattern in review_text(found, known):
            print("| %s | %d of %d | `%s` |" % (line.replace("|", "\\|"), count, len(found), pattern.replace("|", "\\|")))

    print()
    print("## The wishlist")
    print()
    changed = []
    for entry_id, entry in entries.items():
        if entry_id in by_entry and entry.get("status", "wanted") == "wanted":
            changed.append(entry_id)
            print("- %s: wanted -> captured (%d)" % (entry_id, len(by_entry[entry_id])))
    unknown = [entry_id for entry_id in by_entry if entry_id not in entries]
    for entry_id in unknown:
        print("- %s: captured, but not in the wishlist" % entry_id)
    still = [entry_id for entry_id, entry in entries.items() if entry.get("status", "wanted") == "wanted" and entry_id not in by_entry]
    print("- still wanted: %d of %d" % (len(still), len(entries)))
    if args.write and changed:
        for entry_id in changed:
            entries[entry_id]["status"] = "captured"
        with open(args.wishlist, "w", encoding="utf-8") as out:
            json.dump(wishlist, out, indent="\t", ensure_ascii=False)
            out.write("\n")
        print()
        print("Wrote %d statuses to %s" % (len(changed), args.wishlist))
    return 0


if __name__ == "__main__":
    sys.exit(main())
