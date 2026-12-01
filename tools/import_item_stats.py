#!/usr/bin/env python3
"""Builds data/items/item_stats.json: the numbers MUME's players have written down about its gear.

Two sources, read side by side and never merged away:

- Faine's MUME site (faine.epizy.com): the plain text files weapons.txt, armours.txt, shields.txt and
  misc.txt. The site sits behind a browser check that blocks scripts, so nothing here fetches it: the
  user saved the files by hand and they are kept, as saved, in data/items/faine/ (--faine=DIR reads
  another folder). The reader fits those four files as they are (see "Faine's files" below) and hands
  back every line it could not use, which main() prints: no row is dropped silently.
- The official MUME wiki, https://docs.mume.org/wiki/pages/Armour and .../Weapon: static tables. Each
  table's section heading is kept as the item's slot (armour, shields) or type (weapons). The wiki's
  tables are an older copy of Faine's lists (the same words above the weapons, weights from before
  Faine's 2022 identifying), so the two are on one basis and a difference is a later correction.

MumeDB's archive (data/imports/mumedb) is merged last by tools/merge_mumedb.py, and its identify comes first
wherever it gives a number (the user, 2026-10-04); see that tool.

Items are filed under the repository's key rule (MobDatabase.key_of: lower case, no leading article),
with a parenthetical in the name, such as "(ElfHewer)", moved into "aliases". Where both sources have
an item Faine's values win (the user: "Fain3 first, compare with mume wiki") and the wiki's differing
values are kept beside them under "other": {"wiki": {...}}, row by row where a name is listed twice
(a sword among the two-handed and among the slashing weapons: "variants").

A weapon carries "basis": both lists say "If weapon is neither Magic nor non-enchantable - list
contains stats of MAXENCHANTED weapon (+10 OB, +2 damage)", so such a weapon is "max_enchanted" and
the others "as_found"; the two staves Faine lists twice say "(not enchanted)" and "(enchanted)" and
are "as_found" and "enchanted". The numbers are kept as written; nothing is subtracted.

    python3 tools/import_item_stats.py --wiki --compare          # Faine's files from data/items/faine
    python3 tools/import_item_stats.py --wiki --no-faine         # the wiki alone
    python3 tools/import_item_stats.py --wiki --compare --out=-  # print, do not write

The wiki's pages are fetched once and kept in --cache (default ~/.cache/indemma-item-stats, outside the
repository); --refresh fetches them again and --offline never touches the network. Standard library only.
"""
from __future__ import annotations

import argparse
import datetime
import difflib
import html
import json
import os
import re
import sys
import urllib.request

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import merge_mumedb  # noqa: E402
from html.parser import HTMLParser

WIKI_PAGES = [
    ("Armour", "https://docs.mume.org/wiki/pages/Armour"),
    ("Weapon", "https://docs.mume.org/wiki/pages/Weapon"),
]
FAINE_URL = "http://faine.epizy.com/"
FAINE_FILES = [("weapons.txt", "weapon"), ("armours.txt", "armour"), ("shields.txt", "shield"), ("misc.txt", "misc")]
FAINE_DIR = os.path.join(os.path.dirname(__file__), "..", "data", "items", "faine")
FAINE_SAVED = "2026-10-01"   # the day the user saved the files in FAINE_DIR
USER_AGENT = "Indemma item-stats importer (personal hobby client; lachupe@gmail.com)"
OUTPUT = os.path.join(os.path.dirname(__file__), "..", "data", "items", "item_stats.json")
DEFAULT_CACHE = os.path.join(os.environ.get("XDG_CACHE_HOME", os.path.expanduser("~/.cache")), "indemma-item-stats")
ARTICLES = ("a ", "an ", "the ", "some ")

# Column names, lower case with punctuation removed, to our field names. "name" is the item.
COLUMNS = {
    "name": "name", "object": "name", "item": "name", "items": "name", "weapon": "name", "shield": "name",
    "armour": "name", "armor": "name", "description": "name",
    "weight": "weight", "wt": "weight", "wgt": "weight",
    "ob": "ob", "db": "db", "pb": "pb", "parry": "pb",
    "abs": "abs", "absorb": "abs", "absorption": "abs", "abs%": "abs",
    "to": "max_abs", "max": "max_abs", "maxabs": "max_abs", "maxabsorb": "max_abs", "cap": "max_abs",
    "damage": "damage", "dam": "damage", "dmg": "damage",
    "delay": "delay_pct", "delay%": "delay_pct", "speed": "delay_pct",
    "reldamage": "rel_damage", "reldam": "rel_damage", "rel": "rel_damage", "relativedamage": "rel_damage",
    "other": "flags", "flags": "flags", "notes": "flags", "affects": "flags", "comments": "flags",
}
NUMERIC = ("weight", "ob", "db", "pb", "abs", "max_abs", "damage", "delay_pct", "rel_damage")


def key_of(name: str) -> str:
    """MobDatabase.key_of: spaces collapsed, lower case, trailing . and ! dropped, one leading article dropped."""
    text = " ".join(name.replace("*", " ").split()).lower()
    while text.endswith(".") or text.endswith("!"):
        text = text[:-1]
    for article in ARTICLES:
        if text.startswith(article):
            text = text[len(article):]
            break
    return text.strip()


def split_alias(name: str) -> tuple[str, list[str]]:
    """'Great Black Scimitar (ElfHewer)' -> ('Great Black Scimitar', ['ElfHewer'])."""
    aliases = [a.strip() for a in re.findall(r"\(([^()]*)\)", name) if a.strip()]
    plain = " ".join(re.sub(r"\([^()]*\)", " ", name).split())
    return (plain or name.strip()), aliases


def number(text: str):
    """'92%' -> 92, '14.7' -> 14.7, '-10' -> -10, '' or anything else -> None."""
    t = text.strip().replace("%", "").lstrip("+")
    if re.fullmatch(r"-?\d+", t):
        return int(t)
    if re.fullmatch(r"-?\d*\.\d+", t):
        return float(t)
    return None


def split_flags(text: str, sep: str = ",") -> list[str]:
    """Flags parted by `sep`, not splitting inside parentheses."""
    parts, depth, cur = [], 0, ""
    for ch in text:
        if ch == "(":
            depth += 1
        elif ch == ")":
            depth = max(0, depth - 1)
        if ch == sep and depth == 0:
            parts.append(cur)
            cur = ""
        else:
            cur += ch
    parts.append(cur)
    return [p.strip() for p in parts if p.strip()]


def column_field(header: str) -> str | None:
    h = re.sub(r"[^a-z%]", "", header.lower())
    return COLUMNS.get(h)


def weapon_basis(item: dict) -> str:
    """What a weapon's numbers are the numbers of. Both lists: "If weapon is neither Magic nor non-enchantable
    - list contains stats of MAXENCHANTED weapon (+10 OB, +2 damage)"; a row that says "(not enchanted)" or
    "(enchanted)" itself is taken at its word."""
    if item.get("state"):
        return "as_found" if item["state"] == "not enchanted" else "enchanted"
    flags = [f.lower() for f in item.get("flags", [])]
    return "as_found" if "magic" in flags or "non-enchantable" in flags else "max_enchanted"


def make_item(cells: dict[str, str], kind: str, heading: str, extra: dict[str, str]) -> dict | None:
    """One record from {field: raw text}. kind is "weapon"/"armour"/"shield"/"misc"."""
    raw_name = cells.get("name", "").strip()
    if not raw_name:
        return None
    name, aliases = split_alias(raw_name)
    if not key_of(name):
        return None
    item: dict = {"name": name}
    if aliases:
        item["aliases"] = aliases
    if heading:
        item["type" if kind == "weapon" else "slot"] = heading
    for field in NUMERIC:
        if field in cells:
            n = number(cells[field])
            if n is not None:
                item[field] = n
            elif field == "rel_damage" and cells[field].strip().startswith("dmg*"):
                item["missile_damage"] = " ".join(cells[field].split())   # a bow: "dmg*2.0 +2"
            elif cells[field].strip():
                extra[field] = cells[field].strip()
    other = cells.get("flags", "")
    state = _STATE.search(other)   # the wiki's "Eff vs spirit (not enchanted)", "Nosell (unchanted)"
    if state:
        item["state"] = "enchanted" if state.group(1) == "enchanted" else "not enchanted"
        other = other[:state.start()].rstrip(", ")
    flags = split_flags(other)
    if flags:
        item["flags"] = flags
    if extra:
        item["extra"] = extra
    if kind == "weapon":
        item["basis"] = weapon_basis(item)
    return item


# ---------------------------------------------------------------------------------------------
# The wiki

class _Tables(HTMLParser):
    """Collects the <table>s of a page with the last heading seen before each: [(heading, rows)]."""

    def __init__(self) -> None:
        super().__init__(convert_charrefs=True)
        self.tables: list[tuple[str, list[list[str]]]] = []
        self.heading = ""
        self._in_heading = False
        self._buf = ""
        self._rows: list[list[str]] | None = None
        self._row: list[str] | None = None
        self._cell: str | None = None
        self._depth = 0

    def handle_starttag(self, tag, attrs):
        if re.fullmatch(r"h[1-6]", tag):
            self._in_heading, self._buf = True, ""
        elif tag == "table":
            self._depth += 1
            if self._depth == 1:
                self._rows = []
                self._table_heading = self.heading
        elif self._rows is not None and tag == "tr":
            self._row = []
        elif self._row is not None and tag in ("td", "th"):
            self._cell = ""

    def handle_endtag(self, tag):
        if re.fullmatch(r"h[1-6]", tag) and self._in_heading:
            self._in_heading = False
            self.heading = clean(self._buf)
        elif tag in ("td", "th") and self._cell is not None and self._row is not None:
            self._row.append(clean(self._cell))
            self._cell = None
        elif tag == "tr" and self._row is not None and self._rows is not None:
            self._rows.append(self._row)
            self._row = None
        elif tag == "table" and self._depth:
            self._depth -= 1
            if self._depth == 0 and self._rows is not None:
                self.tables.append((self._table_heading, self._rows))
                self._rows = None

    def handle_data(self, data):
        if self._in_heading:
            self._buf += data
        if self._cell is not None:
            self._cell += data


def clean(text: str) -> str:
    return " ".join(html.unescape(text).replace("​", " ").replace("\xa0", " ").split())


def parse_wiki(page: str, text: str) -> dict[str, dict]:
    """Items of one wiki page (Armour or Weapon), keyed by key_of. A table without a Weight column
    (the page's small "Items" and "Skills" tables) is not gear and is skipped."""
    parser = _Tables()
    parser.feed(text)
    items: dict[str, dict] = {}
    for heading, rows in parser.tables:
        if not rows:
            continue
        fields = [column_field(h) for h in rows[0]]
        if "name" not in fields or "weight" not in fields:
            continue
        kind = "weapon" if page == "Weapon" else ("shield" if "pb" in fields and "ob" not in fields and "db" not in fields else "armour")
        for row in rows[1:]:
            cells: dict[str, str] = {}
            extra: dict[str, str] = {}
            for i, value in enumerate(row[: len(fields)]):
                if fields[i]:
                    cells[fields[i]] = value
                elif value and rows[0][i]:
                    extra[rows[0][i]] = value
            item = make_item(cells, kind, heading, extra)
            if item:
                add_item(items, item)
    return items


def add_item(items: dict[str, dict], item: dict) -> None:
    """The first record of a name stays; a later one with other numbers is kept in its "variants"."""
    key = key_of(item["name"])
    if key not in items:
        items[key] = item
    elif {k: v for k, v in items[key].items() if k != "variants"} != item:
        items[key].setdefault("variants", []).append(item)


# ---------------------------------------------------------------------------------------------
# Faine's files
#
# Four plain text files (CRLF in three, tabs here and there), each a title, a few words, the line
# naming the columns, then the rows, and a legend under a line of dashes. A row starts in the first
# column with "*" (identified again in 2022: "* before are new ID's(2022), apparently item weights are
# changed") or with one space (not identified again); its name runs up to the weight, sometimes right
# up against it ("*Very large knotted branch523"). What follows a row and belongs to it is indented: a
# name players use, in brackets ("   (ElfHewer)"), the rest of a name too long for its column
# ("   Morningstar", "   shortsword (Sting)"), or more words about the item far to the right.
#
# - weapons.txt: name, weight, OB, PB, damage, delay, relative damage, other; a bow has weight, OB,
#   delay and "dmg*2.0 +2"; a missile weight, OB and damage. Headings are centred lines after a blank.
#   The file calls bows and missiles both "Missiles"; the bows are filed as "Missile Weapons", the
#   wiki's name for them.
# - armours.txt: OB and DB may each be blank, so a number is the OB or the DB by the column it ends in.
# - shields.txt: weight, PB, other; the bucklers follow a blank line and are filed as "Bucklers".
# - misc.txt: weight and other. "Other" starts with what the thing is where it says ("Container;",
#   "Food", "Treasure;~35g;"), which becomes its type; "~35g" is its value; a long piece or a sentence
#   is a note, the rest are flags. Names too long for the column go on at the left of the next line.

FAINE_YEAR = 2022
# A row that names several items at once: the name it is filed under, and the others as aliases.
FAINE_NAMES = {
    "Ivory/Clear ivory/Ebony/Deep ebony": ("Ivory scroll", ["Clear ivory scroll", "Ebony scroll", "Deep ebony scroll"]),
    "White/grey wolf fur": ("White/grey wolf fur", ["White wolf fur", "Grey wolf fur"]),
}
FAINE_ALIASES = {"Biter Orcrist": "Biter, Orcrist"}
# What a misc row's "Other" starts with when it says what the thing is.
MISC_KINDS = ("Container for mounts", "Drink container", "Cooking container", "Container", "Food", "Spice", "Treasure",
              "Book", "Instrument", "Light", "Sheath", "Boat")
NOTE_LENGTH = 48   # a piece of a misc row's "Other" longer than this is a sentence about the item, not a flag

_NUM = r"-?\d+(?:\.\d+)?"
_MELEE = re.compile(r"(?P<name>\S.*?)\s*(?P<weight>\d+)\s+(?P<ob>-?\d+)\s+(?P<pb>-?\d+)\s+(?P<damage>%s)\s+(?P<delay_pct>\d+)\s+(?P<rel_damage>\d+\.\d+)(?:\s+(?P<other>\S.*))?$" % _NUM)
_LAUNCHER = re.compile(r"(?P<name>\S.*?)\s*(?P<weight>\d+)\s+(?P<ob>-?\d+)\s+(?P<delay_pct>\d+)\s+(?P<missile_damage>dmg\*\d+(?:\.\d+)?(?:\s+\+\d+)?)(?:\s+(?P<other>\S.*))?$")
_AMMO = re.compile(r"(?P<name>\S.*?)\s*(?P<weight>\d+)\s+(?P<ob>-?\d+)\s+(?P<damage>\d+)(?:\s+(?P<other>[^\d\s].*))?$")
_SHIELD = re.compile(r"(?P<name>\S.*?)\s*(?P<weight>\d+)\s+(?P<pb>-?\d+)(?:\s+(?P<other>[^\d\s].*))?$")
_WEIGHED = re.compile(r"(?P<name>\S.*?)\s*(?P<weight>\d+|xx)(?=\s|$)")
_CELL = re.compile(r"\s*(-?\d+%?)(?=\s|$)")
_STATE = re.compile(r"\s*\((not enchanted|unchanted|enchanted)\)$")
_VALUE = re.compile(r"~\s*\d+\s*[gsc]?|\d+\s*[gsc]")


def _is_row(line: str) -> bool:
    return len(line) > 1 and line[0] in "* " and not line[1].isspace()


def _record(line: str, m: re.Match, heading: str) -> dict:
    rec: dict = {"star": line[0] == "*", "heading": heading, "notes": [], "aliases": []}
    rec.update({f: v for f, v in m.groupdict().items() if v is not None})
    rec["other"] = (rec.get("other") or "").strip()
    return rec


def _armour_row(line: str) -> dict | None:
    """An armour row's cells: the weight ends under "Weight", a number ending under "OB" is the OB and one
    ending under "DB" the DB (either may be blank), the number with % is Abs. and the one after it "to"."""
    m = _WEIGHED.match(line, 1)
    if not m or not 33 <= m.end("weight") <= 38:
        return None
    cells: dict = {"name": m.group("name"), "weight": m.group("weight")}
    pos = m.end()
    while True:
        t = _CELL.match(line, pos)
        if not t:
            break
        token, end = t.group(1), t.end(1)
        if token.endswith("%") and "abs" not in cells:
            cells["abs"] = token
        elif "abs" in cells and "max_abs" not in cells:
            cells["max_abs"] = token
        elif "abs" not in cells and 39 <= end <= 41 and "ob" not in cells and "db" not in cells:
            cells["ob"] = token
        elif "abs" not in cells and 43 <= end <= 45 and "db" not in cells:
            cells["db"] = token
        else:
            return None
        pos = t.end()
    cells["other"] = line[pos:].strip()
    return cells


def _misc_pieces(other: str) -> list[str]:
    """A misc row's "Other" in pieces: cut at ; and , outside brackets, a piece that starts in lower case
    joined back to a piece of several words before it ("Level 20 heal, strength and smother")."""
    pieces: list[str] = []
    for part in split_flags(other, ";"):
        own: list[str] = []
        for piece in split_flags(part):
            if own and piece[0].islower() and (" " in own[-1] or own[-1][0].islower()):
                own[-1] += ", " + piece
            else:
                own.append(piece)
        pieces.extend(own)
    return [" ".join(p.split()) for p in pieces]


def _finish(rec: dict, kind: str) -> dict | None:
    """The item of one row's record."""
    raw = " ".join(rec["name"].split())
    aliases = list(rec["aliases"])
    if raw in FAINE_NAMES:
        name, more = FAINE_NAMES[raw]
        aliases = more + aliases
    else:
        name, bracketed = split_alias(raw)
        aliases = bracketed + aliases
    aliases = [FAINE_ALIASES.get(a, a) for a in aliases]
    if not key_of(name):
        return None
    item: dict = {"name": name}
    if aliases:
        item["aliases"] = aliases
    if rec["heading"]:
        item["type" if kind == "weapon" else "slot"] = rec["heading"]
    for f in NUMERIC:
        if f in rec:
            n = number(rec[f])
            if n is not None:
                item[f] = n
            else:
                item.setdefault("extra", {})[f] = rec[f]
    if "missile_damage" in rec:
        item["missile_damage"] = " ".join(rec["missile_damage"].split())
    other = rec["other"]
    notes: list[str] = []
    state = _STATE.search(other)
    if state:
        item["state"] = state.group(1)
        other = other[:state.start()]
    after = re.search(r"\s*/\s*(after\b.*)$", other)   # "Eff vs spirit /after Gergargg's ritual: Magic, ..."
    if after:
        notes.append(after.group(1)[0].upper() + after.group(1)[1:])
        other = other[:after.start()]
    flags: list[str] = []
    if kind == "misc":
        pieces = _misc_pieces(other)
        if pieces and pieces[0] in MISC_KINDS:
            item["type"] = pieces.pop(0)
        for piece in pieces:
            if _VALUE.fullmatch(piece) and "value" not in item:
                item["value"] = piece.replace(" ", "")
            elif len(piece) > NOTE_LENGTH or piece.endswith((".", ":")):
                notes.append(piece)
            else:
                flags.append(piece)
    else:
        flags = [" ".join(f.split()) for f in split_flags(other)]
    if flags:
        item["flags"] = flags
    for note in rec["notes"]:   # a line that goes on from the one before it is one note with it
        if notes and notes[-1].endswith((";", ",", ":")):
            notes[-1] += " " + note
        else:
            notes.append(note)
    if notes:
        item["notes"] = notes
    if rec["star"]:
        item["reidentified"] = FAINE_YEAR
    if kind == "weapon":
        item["basis"] = weapon_basis(item)
    return item


def _as_found_first(item: dict) -> None:
    """A staff Faine lists enchanted and not enchanted: the entry is the one as found, wherever it stood."""
    variants = item.get("variants", [])
    if item.get("state") != "enchanted":
        return
    for i, row in enumerate(variants):
        if row.get("state") == "not enchanted" and row.get("type") == item.get("type"):
            first = {k: v for k, v in item.items() if k != "variants"}
            variants[i] = first
            item.clear()
            item.update(row, variants=variants)
            return


def parse_faine_text(text: str, kind: str) -> tuple[dict[str, dict], list[str]]:
    """Items of one of Faine's files, and the lines it could not use, each "line number: text".
    kind is "weapon", "armour", "shield" or "misc"."""
    records: list[dict] = []
    unused: list[str] = []
    heading = "Shields" if kind == "shield" else ""
    note_indent = 20 if kind == "weapon" else 30
    started = False            # the line naming the columns has been read
    blank = True               # the line before was blank
    rec: dict | None = None    # the row the next indented line belongs to
    pending: list[str] = []    # misc: "#### ... ####" lines, said of the row that follows them
    runes: dict | None = None  # misc: the row the 'Rune "E"  Heal' lines are about
    for no, line in enumerate((l.expandtabs(8).rstrip() for l in text.splitlines()), 1):
        stripped = line.strip()
        if not started:
            started = "Weight" in line and "Other" in line
            continue
        if re.fullmatch(r"-{5,}", stripped):
            break   # the legend
        if not stripped:
            blank, rec = True, None
            continue
        was_blank, blank = blank, False
        if kind == "weapon" and re.match(r"\s*(\(%\)|Rel\.) - ", line):
            continue   # the two lines under the header that explain its columns
        if kind == "misc" and stripped.startswith("####"):
            pending.append(stripped.strip("# "))
            continue
        if kind == "misc" and runes is not None and re.fullmatch(r'Rune "."\s+\S.*', stripped):
            runes["notes"].append(re.sub(r'"\s+', '": ', stripped, count=1))
            continue
        new: dict | None = None
        if _is_row(line):
            if kind == "weapon":
                for pattern in (_MELEE, _LAUNCHER, _AMMO):
                    m = pattern.match(line, 1)
                    if m and (pattern is not _AMMO or heading == "Missiles"):
                        new = _record(line, m, "Missile Weapons" if pattern is _LAUNCHER else heading)
                        break
            elif kind == "shield":
                m = _SHIELD.match(line, 1)
                if m:
                    if was_blank and records:
                        heading = "Bucklers"   # the file parts the two with a blank line only
                    new = _record(line, m, heading)
            elif kind == "armour":
                cells = _armour_row(line)
                if cells:
                    new = {"star": line[0] == "*", "heading": heading, "notes": [], "aliases": [], **cells}
            else:
                m = _WEIGHED.match(line, 1)
                if m and 27 <= m.end("weight") <= 33:
                    new = _record(line, m, "")
                    new["other"] = line[m.end():].strip()
        if new:
            if pending:
                new["notes"].extend(pending)
                runes, pending = new, []
            records.append(new)
            rec = new
            continue
        indent = len(line) - len(line.lstrip())
        if rec is not None and indent >= note_indent:
            rec["notes"].append(" ".join(stripped.split()))
        elif rec is not None and (indent >= 2 or kind == "misc") and not re.search(r"\d", line):
            if re.fullmatch(r"\([^()]*\),?", stripped):
                rec["aliases"].append(stripped.rstrip(",")[1:-1].strip())
            else:
                rec["name"] += ("" if rec["name"].endswith("/") else " ") + stripped
        elif was_blank and indent >= 20 and not re.search(r"\d", line) and kind in ("weapon", "armour"):
            heading = stripped
        else:
            unused.append("%d: %s" % (no, line))
    items: dict[str, dict] = {}
    for r in records:
        item = _finish(r, kind)
        if item:
            add_item(items, item)
        else:
            unused.append("a row without a name: %r" % r)
    for item in items.values():
        _as_found_first(item)
    return items, unused


def parse_faine_dir(folder: str) -> tuple[dict[str, dict], list[str], list[str]]:
    """The four files' items, the files found, and the lines not used ("file:line number: text")."""
    items: dict[str, dict] = {}
    used: list[str] = []
    unused: list[str] = []
    for filename, kind in FAINE_FILES:
        path = os.path.join(folder, filename)
        if not os.path.isfile(path):
            continue
        with open(path, encoding="utf-8", errors="replace", newline="") as f:
            part, odd = parse_faine_text(f.read(), kind)
        used.append(filename)
        unused.extend("%s:%s" % (filename, line) for line in odd)
        for key, item in part.items():
            if key in items:
                items[key].setdefault("variants", []).append(item)
            else:
                items[key] = item
    return items, used, unused


# ---------------------------------------------------------------------------------------------
# Merge and compare

COMPARED = ("weight", "ob", "db", "pb", "abs", "max_abs", "damage", "delay_pct", "rel_damage", "missile_damage")
# The wiki's name for an item -> Faine's, both as keys, where the names differ by more than match_key() sees
# and the item is certainly the same. Filled by hand from the near-misses compare_report() lists.
WIKI_NAMES: dict[str, str] = {
    # Both are "(Sting)" with the same numbers and flags.
    "elven shortsword with a runic incription": "polished elven shortsword",
    # The wiki's older names for the leather sets: the same slot and the same Abs. and "to" in the fine and
    # sturdy pieces (the plain reinforced helmet's differ: 55%/4 at 180 against 70%/4 at 127).
    "leather helmet": "soft leather helmet",
    "sturdy leather helmet": "sturdy, soft leather helmet",
    "fine leather helmet": "fine, soft leather helmet",
    "reinforced leather helmet": "rigid leather helmet",
    "sturdy reinforced leather helmet": "sturdy, rigid leather helmet",
    "fine reinforced leather helmet": "fine rigid leather helmet",
    "hard leather trousers": "rigid leather trousers",
    "sturdy hard leather trousers": "sturdy rigid leather trousers",
    "fine hard leather trousers": "fine rigid leather trousers",
    # The same DB and flags; Faine's row adds the mana it returns.
    "white robe": "pure white robe",
    # Faine's one row is "White/grey wolf fur".
    "white wolf fur": "white/grey wolf fur",
}


def match_key(name: str) -> str:
    """A name as the two sources are matched on it: the key, with punctuation, "pair of" and the difference
    between "chainmail" and "chain mail" out of the way."""
    text = key_of(name).replace("'", "").replace("’", "").replace("chainmail", "chain mail")
    words = [w for w in re.sub(r"[^a-z0-9]+", " ", text).split() if w not in ("a", "an", "the", "pair", "of")]
    return " ".join(words)


def pair_names(faine: dict[str, dict], wiki: dict[str, dict]) -> dict[str, str]:
    """{the wiki's key: Faine's key} for the items both have: the same key, the hand table, or the same
    match_key() where exactly one item on each side has it."""
    pairs = {k: k for k in wiki if k in faine}
    for wk, fk in WIKI_NAMES.items():
        if wk in wiki and fk in faine and wk not in pairs and fk not in pairs.values():
            pairs[wk] = fk
    taken = set(pairs.values())
    by_match: dict[str, list[str]] = {}
    for fk in faine:
        if fk not in taken:
            by_match.setdefault(match_key(fk), []).append(fk)
    loose: dict[str, list[str]] = {}
    for wk in wiki:
        if wk not in pairs:
            loose.setdefault(match_key(wk), []).append(wk)
    for mk, wks in loose.items():
        if len(wks) == 1 and len(by_match.get(mk, [])) == 1:
            pairs[wks[0]] = by_match[mk][0]
    return pairs


def rows_of(item: dict) -> list[dict]:
    """An item's records: its own and its variants."""
    return [item] + item.get("variants", [])


def _place(row: dict) -> str:
    return re.sub(r"[^a-z]", "", str(row.get("type") or row.get("slot") or "").lower())


def pair_rows(f: dict, w: dict) -> tuple[list[tuple[dict, dict]], list[dict]]:
    """Faine's records of an item with the wiki's record of the same table each (or the only one, where each
    side has one), and the wiki's records Faine has no row for."""
    fr, wr = rows_of(f), rows_of(w)
    if len(fr) == 1 and len(wr) == 1:
        return [(fr[0], wr[0])], []
    pairs: list[tuple[dict, dict]] = []
    left = list(wr)
    for row in fr:
        same = [x for x in left if _place(x) == _place(row)]
        if same:   # two rows of one table (a staff enchanted and not): the one that differs least
            best = min(same, key=lambda x: len(differences(row, x)))
            pairs.append((row, best))
            left.remove(best)
    return pairs, left


def differences(a: dict, b: dict) -> dict[str, tuple]:
    """{field: (a's value, b's value)} for the numbers and flags the two records disagree on."""
    out: dict[str, tuple] = {}
    for f in COMPARED:
        if a.get(f) != b.get(f) and not (isinstance(a.get(f), (int, float)) and isinstance(b.get(f), (int, float)) and abs(a[f] - b[f]) < 1e-9):
            out[f] = (a.get(f), b.get(f))
    fa = sorted({x.lower() for x in a.get("flags", [])})
    fb = sorted({x.lower() for x in b.get("flags", [])})
    if fa != fb:
        out["flags"] = (a.get("flags"), b.get("flags"))
    return out


def merge(faine: dict[str, dict], wiki: dict[str, dict]) -> dict[str, dict]:
    """Every item of either source under Faine's key where he has it. Faine's records win; a wiki value that
    differs sits beside it under the record's "other"."""
    out: dict[str, dict] = {}
    pairs = pair_names(faine, wiki)
    theirs = {fk: wk for wk, fk in pairs.items()}
    for key in sorted(set(faine) | (set(wiki) - set(pairs))):
        f = faine.get(key)
        w = wiki.get(theirs.get(key, key)) if f else wiki[key]
        if f and w:
            item = json.loads(json.dumps(f))
            matched, left = pair_rows(item, w)
            for row, wrow in matched:
                diff = differences(row, wrow)
                if diff:
                    row["other"] = {"wiki": {k: wrow[k] for k in diff if k in wrow}}
                    if not row["other"]["wiki"]:
                        del row["other"]
            for wrow in left:
                item.setdefault("variants", []).append(dict({k: v for k, v in wrow.items() if k != "variants"}, source="wiki"))
            item["source"] = "faine"
            item["also_in"] = ["wiki"]
            aliases = list(dict.fromkeys(f.get("aliases", []) + w.get("aliases", [])
                                         + ([w["name"]] if match_key(w["name"]) != match_key(f["name"]) else [])))
            if aliases:
                item["aliases"] = aliases
            for k in ("type", "slot"):
                if k not in item and k in w:
                    item[k] = w[k]
        else:
            item = dict(f or w)
            item["source"] = "faine" if f else "wiki"
        out[key] = item
    return out


def near_misses(faine: dict[str, dict], wiki: dict[str, dict], pairs: dict[str, str]) -> list[tuple[str, str, str]]:
    """Names in one source only that may be an item of the other: (wiki's name, Faine's name, why)."""
    only_f = [k for k in faine if k not in pairs.values()]
    found = []
    for wk in sorted(k for k in wiki if k not in pairs):
        w = wiki[wk]
        best = None
        for fk in only_f:
            f = faine[fk]
            if _place(f) != _place(w) and not (_place(f).startswith("missile") and _place(w).startswith("missile")):
                continue
            numbers = [x for x in COMPARED if x != "weight" and (x in f or x in w)]
            same = len(numbers) >= 2 and all(f.get(x) == w.get(x) for x in numbers)
            ratio = difflib.SequenceMatcher(None, match_key(wk), match_key(fk)).ratio()
            score = ratio + (0.5 if same else 0.0)
            if (ratio >= 0.72 or (same and ratio >= 0.5)) and (best is None or score > best[0]):
                best = (score, f["name"], "the same numbers" if same else "the name")
        if best:
            found.append((w["name"], best[1], best[2]))
    return found


def compare_report(faine: dict[str, dict], wiki: dict[str, dict]) -> str:
    lines = []
    pairs = pair_names(faine, wiki)
    rows = []
    for wk in sorted(pairs, key=lambda k: pairs[k]):
        f, w = faine[pairs[wk]], wiki[wk]
        for row, wrow in pair_rows(f, w)[0]:
            where = " [%s]" % (row.get("type") or row.get("slot")) if len(rows_of(f)) > 1 else ""
            for field, (fv, wv) in differences(row, wrow).items():
                rows.append((f["name"] + where, field, "" if fv is None else str(fv), "" if wv is None else str(wv)))
    lines.append("In both sources: %d (%d of them under names spelled differently). Differing: %d values in %d items."
                 % (len(pairs), sum(1 for wk, fk in pairs.items() if wk != fk), len(rows), len({r[0] for r in rows})))
    by_field: dict[str, int] = {}
    for r in rows:
        by_field[r[1]] = by_field.get(r[1], 0) + 1
    lines.append("By field: " + ", ".join("%s %d" % kv for kv in sorted(by_field.items(), key=lambda kv: -kv[1])))
    if rows:
        w0 = max(len(r[0]) for r in rows)
        lines.append("%-*s  %-14s  %-24s  %s" % (w0, "item", "field", "faine", "wiki"))
        for r in rows:
            lines.append("%-*s  %-14s  %-24s  %s" % (w0, r[0], r[1], r[2][:24], r[3]))
    misses = near_misses(faine, wiki, pairs)
    lines.append("Near-misses, for a hand look (wiki's name ~ Faine's): %d" % len(misses))
    lines.extend("  %s ~ %s (%s)" % m for m in misses)
    only_f = sorted(k for k in faine if k not in pairs.values())
    only_w = sorted(k for k in wiki if k not in pairs)
    for label, keys, src in (("Only in Faine", only_f, faine), ("Only in the wiki", only_w, wiki)):
        lines.append("%s: %d" % (label, len(keys)))
        lines.extend("  " + src[k]["name"] for k in keys)
    return "\n".join(lines)


# ---------------------------------------------------------------------------------------------

def fetch_wiki(cache: str, refresh: bool, offline: bool) -> tuple[dict[str, dict], str]:
    os.makedirs(cache, exist_ok=True)
    items: dict[str, dict] = {}
    for page, url in WIKI_PAGES:
        path = os.path.join(cache, page + ".html")
        if refresh or not os.path.isfile(path):
            if offline:
                raise SystemExit("--offline and %s is not cached in %s" % (page, cache))
            req = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
            with urllib.request.urlopen(req, timeout=60) as r:
                data = r.read()
            with open(path, "wb") as f:
                f.write(data)
        with open(path, encoding="utf-8") as f:
            part = parse_wiki(page, f.read())
        for key, item in part.items():
            if key in items:
                items[key].setdefault("variants", []).append(item)
            else:
                items[key] = item
    fetched = datetime.date.fromtimestamp(min(os.path.getmtime(os.path.join(cache, p + ".html")) for p, _ in WIKI_PAGES)).isoformat()
    return items, fetched


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--wiki", action="store_true", help="read the MUME wiki's Armour and Weapon pages (fetched once, then cached)")
    ap.add_argument("--faine", metavar="DIR", default=FAINE_DIR, help="folder holding Faine's weapons.txt, armours.txt, shields.txt, misc.txt (default data/items/faine)")
    ap.add_argument("--no-faine", action="store_true", help="leave Faine's files out")
    ap.add_argument("--out", default=OUTPUT, help="file to write ('-' writes nothing)")
    ap.add_argument("--compare", action="store_true", help="print where the sources differ, the near-misses and what is in only one")
    ap.add_argument("--cache", default=DEFAULT_CACHE, help="where the wiki's HTML is kept (default %(default)s)")
    ap.add_argument("--refresh", action="store_true", help="fetch the wiki pages again")
    ap.add_argument("--offline", action="store_true", help="never use the network")
    ap.add_argument("--no-mumedb", action="store_true", help="leave MumeDB's archive (data/imports/mumedb) out")
    args = ap.parse_args()
    if not args.wiki and args.no_faine:
        ap.error("--no-faine without --wiki leaves nothing to read")
    sources: list[dict] = []
    wiki: dict[str, dict] = {}
    faine: dict[str, dict] = {}
    if args.wiki:
        wiki, fetched = fetch_wiki(args.cache, args.refresh, args.offline)
        sources.append({"name": "MUME wiki (Armour, Weapon)", "url": "https://docs.mume.org/wiki/pages/Armour and /Weapon", "fetched": fetched, "items": len(wiki)})
    if not args.no_faine:
        faine, used, unused = parse_faine_dir(args.faine)
        if not used:
            print("No weapons.txt, armours.txt, shields.txt or misc.txt in %s: Faine's side is empty." % args.faine, file=sys.stderr)
        else:
            saved = FAINE_SAVED if os.path.abspath(args.faine) == os.path.abspath(FAINE_DIR) else datetime.date.today().isoformat()
            sources.insert(0, {"name": "Faine's MUME site (" + ", ".join(used) + ")", "url": FAINE_URL, "fetched": saved, "items": len(faine)})
        print("Faine's files: %d lines not used%s" % (len(unused), ":" if unused else "."), file=sys.stderr)
        for line in unused:
            print("  " + line, file=sys.stderr)
    items = merge(faine, wiki)
    mumedb_doc = {"items": items, "sources": sources, "about": ""}
    # MumeDB's identifies, descriptions and pictures come from the archive in data/imports/mumedb
    # (tools/merge_mumedb.py), so a re-import keeps them.
    if not args.no_mumedb:
        merge_mumedb.apply_items(mumedb_doc)
    items, sources = mumedb_doc["items"], mumedb_doc["sources"]
    if args.compare:
        print(compare_report(faine, wiki))
    if args.out != "-":
        doc = {
            "about": "Gear stats players have written down, filed by item name (lower case, no article: MobDatabase.key_of). "
                     "Faine's values win over the wiki's where both have an item; the wiki's differing values sit under other.wiki, "
                     "in the entry and in each of its variants (the same name in another table). "
                     "Written by tools/import_item_stats.py from data/items/faine and the wiki. "
                     "weight is in Faine's units (10 g; 44 to the pound); abs and delay_pct are percents. "
                     "A weapon's basis says what its numbers are: max_enchanted (+10 OB, +2 damage on what is found; "
                     "the lists give only this for a weapon that is neither Magic nor Non-enchantable), as_found, or "
                     "enchanted (a staff listed in both states, see state). reidentified is the year Faine identified "
                     "the item again (his * mark). notes are his sentences about an item, value his price for it."
                     + ("" if args.no_mumedb else merge_mumedb.ABOUT_NOTE),
            "sources": sources,
            "items": items,
        }
        os.makedirs(os.path.dirname(os.path.abspath(args.out)), exist_ok=True)
        with open(args.out, "w", encoding="utf-8") as f:
            json.dump(doc, f, indent=1, ensure_ascii=False)
            f.write("\n")
        print("Wrote %d items to %s (%s)" % (len(items), os.path.relpath(args.out), ", ".join("%s %d" % (s["name"].split(" (")[0], s["items"]) for s in sources)), file=sys.stderr)
    return 0


if __name__ == "__main__":
    sys.exit(main())
