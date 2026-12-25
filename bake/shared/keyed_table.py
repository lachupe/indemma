"""Table files read in parts (BAKE.117, BAKE.105): a JSON file is a document of sections, read through load() and summed by what each
computation read of it, never by the whole file.

    doc = keyed_table.load(keyed_table.path_of(keyed_table.RULES))       a Document: a read-only Mapping {section: its value}
    table = doc["kinds"]                                                 a Table: a read-only Mapping {row key: Row}, a Row a Mapping {field: value}
    doc.get("limits", {})                                                a section TABLES does not declare: its value, read whole
    keyed_table.holding(table, "white_tower", "entrance", "looks")       the row keys whose list at entrance.looks holds the value
    keyed_table.having(table, "materials")                               the row keys that hold an object at materials
    keyed_table.column(table, "gem")                                     {row key: its gem} of the rows that have one
    keyed_table.column(rooms, "side_kinds", keyed_table.EACH, "kind")    {row key: {side: its kind}}: EACH stands for every key of its level
    keyed_table.columns(rooms, "land", ("how", "floor"))                 {row key: {"land": its land, "how": {"floor": it}}}, one read a column
    keyed_table.value(table, piece, "entrance", "storeys", default=1)
    keyed_table.whole(table)                                             {row key: row} of the whole section, one read

TABLES names the files read so (a copy elsewhere, a test's, by its file name) and the sections of each that are rows: ROWS an object {row key: row},
LISTED a list of rows that each carry an `id`, read by it. A declared section the file does not hold is a Table without rows.

Every read names a part of the file, `<file>#<selector>`, and hands it with its sum to every recording running (bake/shared/reads.py kind "v"
and the code_ran data channel: a step's tables, a memo's fill, a call cache's entry), so a record keys exactly the parts its computation read.
A selector names its section first:
    *                         the names of the sections
    s                         section s whole
    s/*                       the row keys, a LISTED section's in the list's order
    s/*.f.g                   the value at f.g of every row that has one ({row key: value})
    s/*.f.g:v                 the row keys whose list at f.g holds v
    s/*.f.g?                  the row keys that hold an object at f.g, whatever is in it
    s/k?                      whether row k is there and holds anything
    s/k  s/k.f  s/k.f.g       row k whole, or the value at f.g of row k
A field `*` is EACH. Each section, row key, field and held value is escaped (escape()): `%`, the marks above and the marks a record's formats join
by (`#`, `,`, `=`, `|`) and control characters stand as `%XX`, an empty one as `%`, so a key holding a mark names its own row. A key that is no
string is in no JSON object: its absence is constant and no read. A sum holds the order of the keys as well, which a reader going through them sees.

Notes are no data: a key that begins with `_comment` is left out at every level of the document, so no reader sees one and no sum holds one.
A file that is no JSON object, or holds a key twice in one object, a declared section of another shape, or a LISTED row without an id or with
one that stands twice, stops the read (load()), and every part of it sums to its state. The helpers above take plain dicts of rows as well (a
test's, a caller's), and then read them as they are. A read of the file outside load() is a whole-file read, as any open() is.
"""
from __future__ import annotations

import collections
import collections.abc
import hashlib
import json
import os
import re
import sys
import urllib.parse

from bake.shared import code_ran
from bake.shared.data_sums import PART, parted

ROWS = "rows"
LISTED = "listed"
PIECES = "data/props/imported_pieces.json"
RULES = "data/props/rules.json"
WALL_ART = "data/props/murals.json"
TABLES = {PIECES: {"pieces": ROWS}, RULES: {"kinds": ROWS, "rules": LISTED}, WALL_ART: {"walls": ROWS}}
TABLES.update({"data/overlays/%s.json" % layer: dict.fromkeys(("terrain", "regions", "areas", "rooms", "spaces"), ROWS)
               for layer in ("regions", "pandora_seed", "relief_climbs", "relief_scale", "readings_sides", "readings_water", "readings_skies",
                             "readings_places", "readings_light", "readings_mist", "readings_ground", "readings_place", "place_culture",
                             "readings_materials", "readings_ceilings", "places_envelopes", "readings_climbs", "readings", "house_census",
                             "layout_hand", "readings_places_over")})
RECORDERS = {PIECES: "src/shared/map/imported_pieces.gd", RULES: "src/shared/map/prop_names.gd"}
PARTS_ENV = "MUME_TABLE_PARTS"
PARTS_FILE = "parts_"
NAMES = "*"
EVERY = "*."
INSIDE = "/"
HOLDING = ":"
PRESENT = "?"
EMPTY = "%"
NOTE = "_comment"
EACH = object()
MISSING = "missing"
NO_PART = "no part"
_ABSENT = object()
_LOADED = {}
_MARKS = frozenset("%.?:*#,=|/")
_NAME = r"(?:%|(?:[^%.?:*#,=|/\x00-\x1f]|%[0-9A-F]{2})+)"
_FIELD = rf"(?:\.(?:\*|{_NAME}))"
_SELECTOR = re.compile(rf"\*|{_NAME}(?:/(?:\*|{_NAME}\?|{_NAME}{_FIELD}*|\*{_FIELD}+(?::{_NAME}|\?)?))?")


def escape(text):
    return "".join("%%%02X" % ord(c) if c in _MARKS or ord(c) < 32 else c for c in text) or EMPTY


def _plain(text):
    return "" if text == EMPTY else urllib.parse.unquote(text)


def _path(fields):
    return ".".join(NAMES if field is EACH else escape(field) for field in fields)


def _fields(text):
    return [EACH if part == NAMES else _plain(part) for part in text.split(".")]


def selector_of(section, key, fields=()):
    return escape(section) + INSIDE + _path((key,) + tuple(fields))


def path_of(rel):
    return os.path.join(code_ran.PROJECT, rel)


def _sections(path):
    return next((sections for rel, sections in TABLES.items() if os.path.basename(rel) == os.path.basename(path)), None)


def is_part(name):
    """Whether `name` is `<file>#<selector>` of a file of TABLES, with rows only of a section declared there."""
    path, selector = parted(name) or ("", "")
    sections = _sections(path)
    section, inside, _rest = selector.partition(INSIDE)
    return sections is not None and _SELECTOR.fullmatch(selector) is not None and (not inside or _plain(section) in sections)


def _stamp(path):
    try:
        st = os.stat(path)
    except OSError:
        return None
    return (st.st_size, st.st_mtime_ns, st.st_ino)


def _object(pairs):
    found = dict(pairs)
    if len(found) != len(pairs):
        raise ValueError("the key %r stands twice in one object" % collections.Counter(key for key, _value in pairs).most_common(1)[0][0])
    for note in [key for key in found if key.startswith(NOTE)]:
        del found[note]
    return found


def _rows_of(doc, section, shape):
    held = doc.get(section, {} if shape == ROWS else [])
    if not isinstance(held, dict if shape == ROWS else list):
        raise ValueError("section %s is no %s" % (section, "object of rows" if shape == ROWS else "list of rows"))
    if shape == ROWS:
        return held
    rows = {}
    for at, row in enumerate(held):
        key = row.get("id") if isinstance(row, dict) else None
        if not isinstance(key, str) or not key:
            raise ValueError("row %d of section %s has no id" % (at, section))
        if key in rows:
            raise ValueError("the id %s stands twice in section %s" % (key, section))
        rows[key] = row
    return rows


def document(path, data):
    """The Document of `data`, the bytes of the table file at `path`: one the read stops at holds its state, "invalid:<sha256 of its bytes>",
    and why (module text)."""
    sections = _sections(path)
    if sections is None:
        raise LookupError("%s is no file of keyed_table.TABLES" % path)
    try:
        doc = json.loads(data, object_pairs_hook=_object)
        if not isinstance(doc, dict):
            raise ValueError("it is no JSON object")
        return Document(path, doc, {section: _rows_of(doc, section, shape) for section, shape in sections.items()})
    except ValueError as error:
        return Document(path, {}, {section: {} for section in sections}, "invalid:" + hashlib.sha256(data).hexdigest(), str(error))


def _held(path):
    """The Document of the file at `path` now, one a version of the file; read as the machinery reads, so the open is no read of the computation's."""
    code_ran._MAKING.append(True)
    try:
        stamp = _stamp(path)
        held = _LOADED.get(path)
        if held is None or held[0] != stamp:
            if stamp is None:
                made = Document(path, {}, {section: {} for section in _sections(path) or ()}, MISSING, "there is no such file")
            else:
                with open(path, "rb") as handle:
                    made = document(path, handle.read())
            held = _LOADED[path] = (stamp, made)
        return held[1]
    finally:
        code_ran._MAKING.pop()


def _at(value, fields):
    for at, field in enumerate(fields):
        if not isinstance(value, dict):
            return _ABSENT
        if field is EACH:
            found = {key: held for key, item in value.items() if (held := _at(item, fields[at + 1:])) is not _ABSENT}
            return found or _ABSENT
        if field not in value:
            return _ABSENT
        value = value[field]
    return value


def _digest(value):
    return hashlib.sha256(json.dumps(value, separators=(",", ":"), ensure_ascii=False).encode("utf-8")).hexdigest()


def sum_of(name):
    """The sum of part `name` (`<file>#<selector>`) as the file holds it now; NO_PART, which no record holds, where it names none (is_part())."""
    path, selector = parted(name)
    return _held(path).sum_of(selector) if is_part(name) else NO_PART


def _recording():
    reads = sys.modules.get("bake.shared.reads")
    return bool(code_ran._STACK) or bool(reads is not None and reads._ACTIVE) or code_ran._import_running()


def _copy(value):
    if isinstance(value, dict):
        return {key: _copy(item) for key, item in value.items()}
    if isinstance(value, list):
        return [_copy(item) for item in value]
    return value


class Document(collections.abc.Mapping):
    """One version of a table file as one computation reads it: each access hands the part it read (module text)."""

    def __init__(self, path, doc, rows, state="", why=""):
        self.path, self.state, self.why = path, state, why
        self._doc, self._rows, self._sums = doc, rows, {}
        self._tables = {section: Table(self, section, held) for section, held in rows.items()}

    def part(self, selector):
        """What `selector` reads of the document (module text)."""
        if selector == NAMES:
            return list(self._doc)
        section, inside, rest = selector.partition(INSIDE)
        section = _plain(section)
        if not inside:
            return [self._doc[section]] if section in self._doc else []
        rows = self._rows[section]
        if rest == NAMES:
            return list(rows)
        if rest.startswith(EVERY) and rest.endswith(PRESENT):
            return _having(rows, _fields(rest[len(EVERY):-len(PRESENT)]))
        if rest.startswith(EVERY):
            fields, holds, held = rest[len(EVERY):].partition(HOLDING)
            return _holding(rows, _plain(held), _fields(fields)) if holds else _column(rows, _fields(fields))
        if rest.endswith(PRESENT):
            key = _plain(rest[:-len(PRESENT)])
            return None if key not in rows else bool(rows[key])
        key, *fields = _fields(rest)
        found = _at(rows[key], fields) if key in rows else _ABSENT
        return [] if found is _ABSENT else [found]

    def sum_of(self, selector):
        if selector not in self._sums:
            self._sums[selector] = self.state or _digest(self.part(selector))
        return self._sums[selector]

    def read(self, selector):
        if not _recording():
            return
        name = self.path + PART + selector
        reads = sys.modules.get("bake.shared.reads")
        if reads is not None:
            reads.viewed(name)
        code_ran._handed({name: self.sum_of(selector)})

    def __getitem__(self, section):
        if section in self._tables:
            return self._tables[section]
        if not isinstance(section, str):
            raise KeyError(section)
        self.read(escape(section))
        return _copy(self._doc[section])

    def __contains__(self, section):
        self.read(NAMES)
        return section in self._doc

    def __iter__(self):
        self.read(NAMES)
        return iter(list(self._doc))

    def __len__(self):
        self.read(NAMES)
        return len(self._doc)


def _column(rows, fields):
    return {key: found for key, row in rows.items() if (found := _at(row, fields)) is not _ABSENT}


def _holding(rows, held, fields):
    return sorted(key for key, row in rows.items() if isinstance(found := _at(row, fields), list) and held in found)


def _having(rows, fields):
    return sorted(key for key, row in rows.items() if isinstance(_at(row, fields), dict))


class Table(collections.abc.Mapping):
    """The rows of one section of a Document."""

    def __init__(self, document, section, rows):
        self._document, self._section, self._rows = document, section, rows

    def read(self, selector):
        self._document.read(escape(self._section) + INSIDE + selector)

    def __getitem__(self, key):
        if not isinstance(key, str):
            raise KeyError(key)
        self.read(escape(key) + PRESENT)
        if key not in self._rows:
            raise KeyError(key)
        return Row(self, key)

    def __contains__(self, key):
        if not isinstance(key, str):
            return False
        self.read(escape(key) + PRESENT)
        return key in self._rows

    def __iter__(self):
        self.read(NAMES)
        return iter(list(self._rows))

    def __len__(self):
        self.read(NAMES)
        return len(self._rows)

    def column(self, fields):
        self.read(EVERY + _path(fields))
        return _copy(_column(self._rows, fields))

    def holding(self, held, fields):
        self.read(EVERY + _path(fields) + HOLDING + escape(held))
        return _holding(self._rows, held, fields)

    def having(self, fields):
        self.read(EVERY + _path(fields) + PRESENT)
        return _having(self._rows, fields)

    def value(self, key, fields, default):
        if not isinstance(key, str):
            return default
        self.read(_path((key,) + tuple(fields)))
        found = _at(self._rows[key], fields) if key in self._rows else _ABSENT
        return default if found is _ABSENT else _copy(found)

    def whole(self):
        self._document.read(escape(self._section))
        return _copy(self._rows)


class Row(collections.abc.Mapping):
    """One row of a Table: a field read hands `key.field`, the row's keys or length its whole."""

    def __init__(self, table, key):
        self._table, self._key = table, key
        self._row = table._rows[key] if isinstance(table._rows[key], dict) else {}

    def __getitem__(self, field):
        if not isinstance(field, str):
            raise KeyError(field)
        self._table.read(_path((self._key, field)))
        return _copy(self._row[field])

    def get(self, field, default=None):
        if not isinstance(field, str):
            return default
        self._table.read(_path((self._key, field)))
        return _copy(self._row[field]) if field in self._row else default

    def __contains__(self, field):
        if not isinstance(field, str):
            return False
        self._table.read(_path((self._key, field)))
        return field in self._row

    def __bool__(self):
        self._table.read(escape(self._key) + PRESENT)
        return bool(self._row)

    def __iter__(self):
        self._table.read(escape(self._key))
        return iter(list(self._row))

    def __len__(self):
        self._table.read(escape(self._key))
        return len(self._row)


def load(path):
    """The Document of the table file at `path` (one object a version of the file); a FileNotFoundError where there is no file and a ValueError
    where the read stops (module text), either after its section names were read, so a reader that falls back on none still keys the file's state."""
    held = _held(os.path.abspath(path))
    if held.state:
        held.read(NAMES)
        raise FileNotFoundError(held.path) if held.state == MISSING else ValueError("%s: %s" % (held.path, held.why))
    return held


def column(rows, *fields):
    """{row key: value at `fields`} of the rows that have one."""
    return rows.column(fields) if isinstance(rows, Table) else _column(rows, fields)


def columns(rows, *paths):
    """{row key: {field: value}} of the rows that have one of `paths`, each a field or a tuple of fields one inside the other: one read a column."""
    found = {}
    for path in paths:
        *outer, field = path if isinstance(path, tuple) else (path,)
        for key, held in column(rows, *outer, field).items():
            row = found.setdefault(key, {})
            for name in outer:
                row = row.setdefault(name, {})
            row[field] = held
    return found


def holding(rows, held, *fields):
    """The row keys, sorted, whose list at `fields` holds `held`."""
    return rows.holding(held, fields) if isinstance(rows, Table) else _holding(rows, held, fields)


def having(rows, *fields):
    """The row keys, sorted, that hold an object at `fields`, whatever it holds: the part wakes when a row gains or loses the object, not when what is in it changes."""
    return rows.having(fields) if isinstance(rows, Table) else _having(rows, fields)


def value(rows, key, *fields, default=None):
    """The value at `fields` of row `key`, `default` where there is none."""
    if isinstance(rows, Table):
        return rows.value(key, fields, default)
    found = _at(rows[key], fields) if key in rows else _ABSENT
    return default if found is _ABSENT else found


def whole(rows):
    """{row key: row} of the whole section, a LISTED one's in the list's order: one read."""
    return rows.whole() if isinstance(rows, Table) else rows


def godot_env(folder, env=None):
    """`env` (default os.environ) with PARTS_ENV naming `folder`, made: a Godot bake step run with it writes there the parts of the keyed
    tables it read through their recorder (RECORDERS; bake/steps/bake_step.gd write_table_parts()), one file a process; the parts files an
    earlier run left there are removed, so godot_parts() counts this run's alone."""
    os.makedirs(folder, exist_ok=True)
    for name in os.listdir(folder):
        if name.startswith(PARTS_FILE):
            os.remove(os.path.join(folder, name))
    return dict(os.environ if env is None else env, **{PARTS_ENV: folder})


class PartsLost(RuntimeError):
    """Fewer parts files than Godot runs: a run that wrote none read parts no one knows, so its step's output is not keyed."""


def godot_parts(folder, runs):
    """The part names (`<file>#<selector>`, the file by its repo path) the `runs` Godot processes given godot_env(`folder`) wrote, sorted.
    Each bake step writes one file, empty when it read none, so fewer files than `runs` is PartsLost, never "read nothing"; a name that is no
    part of a file of TABLES is a ValueError."""
    files = [name for name in sorted(os.listdir(folder)) if name.startswith(PARTS_FILE) and name.endswith(".txt")] if os.path.isdir(folder) else []
    if len(files) < runs:
        raise PartsLost("%d Godot run(s) wrote %d table parts file(s) in %s: the parts a run read are lost" % (runs, len(files), folder))
    found = set()
    for name in files:
        with open(os.path.join(folder, name), encoding="utf-8") as handle:
            found.update(line for line in handle.read().splitlines() if line)
    for name in found:
        if (parted(name) or ("",))[0] not in TABLES or not is_part(name):
            raise ValueError("%s names no part of a table file (%s)" % (name, ", ".join(sorted(TABLES))))
    return sorted(found)


def hand(names):
    """Reads each part of `names` (godot_parts()) through load(), so every recording running keys it as its own read; a file gone or one the
    read stops at is keyed by its state (load())."""
    for name in names:
        rel, selector = parted(name)
        try:
            held = load(path_of(rel))
        except (OSError, ValueError):
            continue
        held.read(selector)
