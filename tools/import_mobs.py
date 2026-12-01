#!/usr/bin/env python3
"""Builds data/mobs/mobs.json from what MUME's players have written down about its mobs.

Two sources, both kept by players and both a little out of date:

- mobs.yml from github.com/jpetazzo/mume: nearly eight hundred of the lines MUME prints when a
  mob is in the room, each with what someone noted about it -- a level, a warning, the short
  name a trophy list shows, keywords to target it by, and flags such as shop, guild or rent.
- the MUME wiki at mume.yllemo.com: tables of mobs by family with their level, what they are,
  how well they attack, dodge and parry, alignment and damage types; the best corpses for raise
  dead; notes on charming; and a page for each of the super mobs.

Nothing is merged away. Each mob is filed under its short name, the one Room.Chars gives, and
keeps what each source said about it separately under that source's name, so that the client
can say where a fact came from and a later import can tell the sources apart. The sources and
when they were read are recorded at the top of the file.

The file is shared with the Indemma client, which is the other writer: it keeps what it saw of a
mob under the sources "seen" and "examined", and a body chosen by hand under "model". An import
rewrites everything else and keeps those three exactly as it finds them, so running it again
never loses what was learned in play. At the end of a build tools/mob_sides.py adds each mob's
side, race, aggro_group and do_not_anger (from data/mobs/sides_hand.json, the wiki and the flags). A line with no name is filed as "line:<the line>" until the
client has seen the creature that shows up with it; the next import then files it under that
creature's name.

    python3 tools/import_mobs.py                  # fetch, and write data/mobs/mobs.json
    python3 tools/import_mobs.py --cache DIR      # keep what was fetched in DIR and reuse it
    python3 tools/import_mobs.py --offline --cache DIR   # build from the cache alone

The standard library does the work except for reading the YAML, which needs PyYAML.
"""
from __future__ import annotations

import argparse
import datetime
import html
import json
import os
import re
import sys
import time
import urllib.request

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import merge_mumedb  # noqa: E402
import mob_sides  # noqa: E402

YAML_URL = "https://raw.githubusercontent.com/jpetazzo/mume/master/data/mobs.yml"
YAML_PAGE = "https://github.com/jpetazzo/mume/blob/master/data/mobs.yml"
WIKI = "https://mume.yllemo.com/doku.php?id="
WIKI_INDEX = "mobs:start"
WIKI_SUPER = "mobs:smob"
OUTPUT = os.path.join(os.path.dirname(__file__), "..", "data", "mobs", "mobs.json")

# What the wiki's two-letter ratings for attack, dodge and parry stand for, worst to best. The
# wiki keeps them as written and says nowhere what they mean; these readings are ours. SP and NO
# were first inferred from where they turn up -- NO on the dodge of things that cannot dodge --
# and MumeDB's divinations, which write the words out ("a superb offensive bonus", "no dodging
# bonus"), bear both out. Written into the file beside the codes, which are left as the wiki has them.
RATINGS = {
    "NO": "none", "AW": "awful", "VB": "very bad", "BA": "bad", "PO": "poor",
    "AV": "average", "FA": "fair", "GO": "good", "VG": "very good", "SP": "superb",
}
# The headings a super mob's page gives its parts. A line that merely has a colon in it -- "But
# watch out: ..." -- belongs to the part before it, and the page's footer ends the page.
SUPER_PARTS = {
    "location", "level", "loads", "loot", "strategy", "mobs unique to the zone", "note", "notes",
    "other information", "wanted status", "exits/emulated", "portable rooms", "for charmies",
    "for mage", "for thief", "for warriors", "a few general notes", "alignment of trees",
}
SUPER_FOOTER = ("last modified",)
# What the wiki's codes after a level say a mob is.
KINDS = {
    "HUM": "humanoid", "PLA": "plant", "SPI": "spirit", "ANI": "animal", "UND": "undead",
    "MULT": "animal", "TRO": "troll", "ORC": "orc", "DRA": "dragon", "GIA": "giant",
}
ARTICLES = ("a ", "an ", "the ", "some ")


def fetch(url: str, cache: str | None, offline: bool) -> str:
    """The text at `url`, from the cache when it holds it, and politely otherwise."""
    name = re.sub(r"[^A-Za-z0-9._-]+", "_", url)[-120:]
    path = os.path.join(cache, name) if cache else None
    if path and os.path.exists(path):
        with open(path, encoding="utf-8") as handle:
            return handle.read()
    if offline:
        raise SystemExit("not in the cache, and --offline: " + url)
    request = urllib.request.Request(url, headers={"User-Agent": "indemma-import/1 (map explorer)"})
    with urllib.request.urlopen(request, timeout=60) as response:
        text = response.read().decode("utf-8", "replace")
    time.sleep(0.5)
    if path:
        os.makedirs(cache, exist_ok=True)
        with open(path, "w", encoding="utf-8") as handle:
            handle.write(text)
    return text


def key_of(name: str) -> str:
    """The name a mob is filed under: lower case, without its article or trailing stop, one space
    between words. Room.Chars names and trophy names reduce to the same key."""
    text = re.sub(r"\s+", " ", name.strip().strip("*").strip()).lower().rstrip(".!")
    for article in ARTICLES:
        if text.startswith(article):
            text = text[len(article):]
            break
    return text


def room_line_key(line: str) -> str:
    """An in-room line reduced for matching: lower case, one space, no trailing stop."""
    return re.sub(r"\s+", " ", line.replace("|", "").strip()).lower().rstrip(".!")


def guess_short(line: str) -> str | None:
    """The short name at the head of an in-room line that does not mark it: "A sturdy pack horse
    is standing here." is a sturdy pack horse. A guess, and recorded as one. A comma after a
    name ("Barliman Butterbur, the innkeeper, ...") ends it; a comma after an article's
    adjectives ("A small, loyal beagle ...") does not, and such a line is not guessed at all:
    MUME's short name for it is "a beagle", which the line does not hold ("small" once filed a
    beagle, an earth troll and a man under one key)."""
    match = re.match(r"^(.+?)(,| is | are | stands| sits| lies| waits| wanders| walks| looks| flies| swims| hangs| grazes| rests)", line)
    if not match:
        return None
    short = match.group(1).strip()
    if match.group(2) == "," and re.match(r"^(a|an|the) ", short, re.I):
        return None
    return short if 1 <= len(short.split()) <= 6 else None


def parse_yaml(text: str) -> list[dict]:
    """mobs.yml as one record per in-room line: the line, its short name and where that came
    from, and whatever the file says about it."""
    import yaml  # PyYAML; the only thing here outside the standard library.

    loaded = yaml.safe_load(text) or {}
    records = []
    for line, fields in loaded.items():
        fields = fields or {}
        line = str(line)
        record: dict = {"room": line.replace("|", "").strip()}
        if "|" in line:
            record["name"] = line.split("|", 1)[0].strip()
            record["name_from"] = "the line's own mark"
        elif fields.get("trophy"):
            record["name"] = str(fields["trophy"]).strip()
            record["name_from"] = "trophy"
        else:
            guess = guess_short(line)
            if guess:
                record["name"] = guess
                record["name_from"] = "guessed from the line"
        facts: dict = {}
        if "level" in fields and fields["level"] is not None:
            facts["level"] = str(fields["level"])
        if fields.get("trophy"):
            facts["trophy"] = str(fields["trophy"]).strip()
        if fields.get("keywords"):
            facts["keywords"] = str(fields["keywords"]).split()
        flags = str(fields.get("flags") or fields.get("flag") or "").split()
        if flags:
            facts["flags"] = flags
        if fields.get("warning"):
            facts["warning"] = str(fields["warning"]).strip()
        record["facts"] = facts
        records.append(record)
    return records


def clean(fragment: str) -> str:
    return re.sub(r"\s+", " ", html.unescape(re.sub(r"<[^>]+>", " ", fragment))).strip()


def wiki_body(page: str) -> str:
    start, stop = page.find("<!-- wikipage start -->"), page.find("<!-- wikipage stop -->")
    body = page[start:stop] if start >= 0 and stop > start else page
    return re.sub(r"(?is)<script.*?</script>|<style.*?</style>", "", body)


def parse_level(cell: str) -> tuple[str, str]:
    """ "10 HUM" is level 10, a humanoid; the level is kept as written, since some are ranges."""
    parts = cell.split()
    level = (parts[0].lstrip("0") or "0") if parts else ""
    code = parts[1] if len(parts) > 1 else ""
    return level, code


def parse_wiki_tables(page: str) -> list[dict]:
    """The index's stat tables, each row a record under the family its heading names. The first
    table stands under the page's own title.

    The "Alignment" column holds the wiki's own words, one cell each, and they are not a fault of
    reading: Balanced, Evil, Well-meaning, Corrupted, Slightly good, Balanced+ and the odder Beauty,
    Sent, Believer and Firm are in the page's cells as written (checked against the table HTML of
    2026-10-01: 246 values, the column the same width in every row, none shifted by a colspan or an
    empty cell). They are the words MUME's alignment scale gives, as the wiki editors recorded
    them; the wiki does not say what the scale is. They do not tell a mob's side: 'Beauty' stands
    by a bandit leader and a stone giant, 'Sent' by the elves, 'Believer' by a Bounder and an
    elven huntsman, 'Firm' by two Forlond guildmasters. They are kept as written under
    facts["alignment"]. The side of a mob comes from tools/mob_sides.py, not from this column."""
    body = wiki_body(page)
    title = clean(re.search(r"(?is)<title>(.*?)</title>", page).group(1)).replace("[MUME]", "").strip()
    family = title or "Humanoids"
    records = []
    for match in re.finditer(r"(?is)<h([1-4])[^>]*>(.*?)</h\1>|<table.*?</table>", body):
        if match.group(1):
            family = clean(match.group(2))
            continue
        rows = re.findall(r"(?is)<tr.*?</tr>", match.group(0))
        header: list[str] = []
        for row in rows:
            cells = [clean(c) for c in re.findall(r"(?is)<t[hd][^>]*>(.*?)</t[hd]>", row)]
            if cells and cells[0] == "Name":
                header = cells
                continue
            if not header or len(cells) < 2 or not cells[0]:
                continue
            row_data = dict(zip(header, cells))
            level, code = parse_level(row_data.get("Level", ""))
            facts: dict = {"family": family}
            if level:
                facts["level"] = level
            if code:
                facts["kind_code"] = code
                if code in KINDS:
                    facts["kind"] = KINDS[code]
            for column, key in (("OB", "ob"), ("DB", "db"), ("PB", "pb")):
                if row_data.get(column):
                    facts[key] = row_data[column]
            for column, key in (("Alignment", "alignment"), ("Defenses", "defenses"), ("Attacks", "attacks"), ("Comments", "comments")):
                if row_data.get(column):
                    facts[key] = row_data[column]
            records.append({"name": cells[0], "section": "raise dead" if "raise dead" in family.lower() else "stats", "facts": facts})
    return records


def parse_charmies(page: str) -> list[dict]:
    """The notes on charming: "mountain troll (20) - rescue, good hps, ..." a line each."""
    body = wiki_body(page)
    start = body.find(">Charmies<")
    if start < 0:
        return []
    end = body.find("<h", start + 10)
    section = body[start:end if end > 0 else len(body)]
    records = []
    pieces = re.split(r"(?i)<li[^>]*>|<br\s*/?>|</p>|\n", section)
    for item in pieces:
        text = clean(item)
        match = re.match(r"^(.+?)\s*\(([^)]*)\)\s*-\s*(.+)$", text)
        if match:
            records.append({"name": match.group(1).strip(), "facts": {"level": match.group(2).strip(), "notes": match.group(3).strip()}})
    return records


def parse_super_index(page: str) -> list[dict]:
    body = wiki_body(page)
    table = re.findall(r"(?is)<table.*?</table>", body)
    if not table:
        return []
    records = []
    for row in re.findall(r"(?is)<tr.*?</tr>", table[0]):
        cells = re.findall(r"(?is)<t[hd][^>]*>(.*?)</t[hd]>", row)
        links = re.findall(r'href="/doku\.php\?id=(mobs:[^"&]+)"', row)
        if len(cells) < 2 or not links:
            continue
        tags = [t.strip() for t in clean(cells[1]).split(",") if t.strip()]
        records.append({"name": clean(cells[0]), "page": links[0], "tags": tags})
    return records


def parse_super_page(page: str) -> dict:
    """A super mob's page as its labelled parts -- Location, Strategy, Gear and whatever else it
    heads a paragraph with -- each as the text that follows."""
    body = wiki_body(page)
    body = re.sub(r"(?is)<div[^>]*(?:toc|sidebar|dw__toc)[^>]*>.*?</div>", "", body)
    text = html.unescape(re.sub(r"<[^>]+>", " ", re.sub(r"(?i)<(br|p|li|tr|h[1-6]|div)[^>]*>", "\n", body)))
    lines = [re.sub(r"[ \t]+", " ", line).strip() for line in text.split("\n")]
    parts: dict = {}
    label = None
    for line in lines:
        if not line:
            continue
        match = re.match(r"^([A-Z][A-Za-z /]{2,24}):\s*(.*)$", line)
        heading = match.group(1).strip().lower() if match else ""
        if heading in SUPER_FOOTER:
            break
        if heading in SUPER_PARTS:
            label = heading
            parts[label] = (parts.get(label, "") + " " + match.group(2).strip()).strip()
        elif label:
            parts[label] = (parts[label] + " " + line).strip()
    return {key: value for key, value in parts.items() if value}


# The sources the Indemma client writes into the same file, and never this tool.
CLIENT_SOURCES = ("seen", "examined")


def client_parts(existing: dict) -> dict:
    """What the client wrote into an earlier file, by mob: its own sources and a hand-chosen body."""
    kept: dict = {}
    for key, entry in existing.get("mobs", {}).items():
        if not isinstance(entry, dict):
            continue
        sources = entry.get("sources") if isinstance(entry.get("sources"), dict) else {}
        part = {source: sources[source] for source in CLIENT_SOURCES if source in sources}
        if "model" in entry:
            part["model"] = entry["model"]
        if part:
            kept[key] = part
    return kept


def merge(data: dict, kept: dict) -> dict:
    """Puts the client's parts back into a fresh import, and files each unnamed line under the
    creature the client has since seen showing up with it."""
    mobs = data["mobs"]
    for key, part in kept.items():
        entry = mobs.setdefault(key, {"names": [], "room": [], "sources": {}})
        for source in CLIENT_SOURCES:
            if source in part:
                entry["sources"][source] = part[source]
        if "model" in part:
            entry["model"] = part["model"]
    by_line: dict = {}
    for key, entry in mobs.items():
        if key.startswith("line:"):
            continue
        for seen in entry["sources"].get("seen", []):
            for line in seen.get("room", []) if isinstance(seen, dict) else []:
                by_line.setdefault(room_line_key(line), key)
    for key in [name for name in mobs if name.startswith("line:")]:
        owner = by_line.get(key[len("line:"):])
        if owner is None:
            continue
        unnamed = mobs.pop(key)
        target = mobs[owner]
        for line in unnamed["room"]:
            if line not in target["room"]:
                target["room"].append(line)
        for source, facts in unnamed["sources"].items():
            target["sources"].setdefault(source, []).extend(facts)
    data["mobs"] = dict(sorted(mobs.items()))
    return data


def read_existing(path: str) -> dict:
    """The file as it stands, so that what the client keeps in it survives the import. A file that
    is there but cannot be read is not written over."""
    if not os.path.exists(path):
        return {}
    try:
        with open(path, encoding="utf-8") as handle:
            return json.load(handle)
    except (OSError, ValueError) as problem:
        raise SystemExit("%s cannot be read (%s); not writing over what Indemma keeps in it" % (path, problem))


def build(cache: str | None, offline: bool) -> dict:
    today = datetime.date.today().isoformat()
    mobs: dict = {}

    def entry(name: str) -> dict:
        key = key_of(name)
        found = mobs.setdefault(key, {"names": [], "room": [], "sources": {}})
        if name.strip() and name.strip() not in found["names"]:
            found["names"].append(name.strip())
        return found

    yaml_text = fetch(YAML_URL, cache, offline)
    unnamed = []
    for record in parse_yaml(yaml_text):
        if "name" not in record:
            unnamed.append(record)
            continue
        found = entry(record["name"])
        found["room"].append(record["room"])
        facts = dict(record["facts"])
        facts["name_from"] = record["name_from"]
        found["sources"].setdefault("mobs.yml", []).append(facts)
    index = fetch(WIKI + WIKI_INDEX, cache, offline)
    for record in parse_wiki_tables(index):
        section = "wiki:raise dead" if record["section"] == "raise dead" else "wiki"
        entry(record["name"])["sources"].setdefault(section, []).append(record["facts"])
    for record in parse_charmies(index):
        entry(record["name"])["sources"].setdefault("wiki:charmies", []).append(record["facts"])
    for record in parse_super_index(fetch(WIKI + WIKI_SUPER, cache, offline)):
        page = parse_super_page(fetch(WIKI + record["page"], cache, offline))
        facts = {"tags": record["tags"], "page": WIKI + record["page"]}
        facts.update(page)
        entry(record["name"])["sources"].setdefault("wiki:super mobs", []).append(facts)
    # A line with no name that can be told apart is still a line MUME prints, and matched on its own.
    for record in unnamed:
        found = mobs.setdefault("line:" + room_line_key(record["room"]), {"names": [], "room": [], "sources": {}})
        found["room"].append(record["room"])
        found["sources"].setdefault("mobs.yml", []).append(dict(record["facts"]))
    return {
        "schema": 2,
        "about": "MUME's mobs, filed by the short name Room.Chars gives (lower case, no article). Each fact stays "
                 "under the source that gave it: tools/import_mobs.py writes the imported sources, names and room "
                 "lines; Indemma writes sources.seen, sources.examined and model.",
        "sources": {
            "mobs.yml": {"url": YAML_PAGE, "read": today, "note": "player-kept list; last changed in 2022"},
            "wiki": {"url": WIKI + WIKI_INDEX, "read": today, "note": "stat tables by family"},
            "wiki:raise dead": {"url": WIKI + WIKI_INDEX, "read": today, "note": "the best corpses for raise dead"},
            "wiki:charmies": {"url": WIKI + WIKI_INDEX, "read": today, "note": "notes on charming"},
            "wiki:super mobs": {"url": WIKI + WIKI_SUPER, "read": today, "note": "a page per super mob"},
            "seen": {"note": "what the Indemma client saw in play: names, room lines, MUME's labels and flags, rooms; kept by the client"},
            "examined": {"note": "what examining a mob in play showed, and the command that showed it; kept by the client"},
        },
        "ratings": RATINGS,
        "mobs": dict(sorted(mobs.items())),
    }


def main(argv: list[str]) -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n", 1)[0])
    parser.add_argument("--cache", help="keep fetched pages here, and reuse them")
    parser.add_argument("--offline", action="store_true", help="build from the cache alone")
    parser.add_argument("--output", default=OUTPUT)
    args = parser.parse_args(argv)
    data = merge(build(args.cache, args.offline), client_parts(read_existing(args.output)))
    # MumeDB's divinations and gear come from the archive in data/imports/mumedb (tools/merge_mumedb.py), so a
    # re-import keeps them.
    merge_mumedb.apply_mobs(data)
    # side, race, aggro_group and do_not_anger are written by tools/mob_sides.py from data/mobs/sides_hand.json;
    # applying it here means a re-import keeps them.
    if os.path.exists(mob_sides.HAND):
        mob_sides.apply(data, mob_sides.load_hand())
    os.makedirs(os.path.dirname(os.path.abspath(args.output)), exist_ok=True)
    pending = args.output + ".tmp"
    with open(pending, "w", encoding="utf-8") as handle:
        json.dump(data, handle, indent=1, sort_keys=True, ensure_ascii=False)
        handle.write("\n")
    os.replace(pending, args.output)
    counts: dict = {}
    for mob in data["mobs"].values():
        for source in mob["sources"]:
            counts[source] = counts.get(source, 0) + 1
    print("%d mobs written to %s; by source: %s" % (len(data["mobs"]), args.output, ", ".join("%s %d" % item for item in sorted(counts.items()))))
    print("The zones' seed is made from this file: ./run.sh --headless --script tools/zone_models.gd -- --map=<adra.xml>")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
