"""A keyed table read in parts (PERF.146): a JSON file whose rows sit under one key of the document ({row key: {field: value}}), read
through load() and summed by what each computation read of it, never by the whole file.

    table = keyed_table.load(keyed_table.path_of(keyed_table.PIECES))   a Table: a read-only Mapping {row key: Row}, a Row a Mapping {field: value}
    keyed_table.holding(table, "white_tower", "entrance", "looks")   the row keys whose list at entrance.looks holds the value
    keyed_table.column(table, "gem")                                  {row key: its gem} of the rows that have one
    keyed_table.value(table, piece, "entrance", "storeys", default=1)

Every read names a part of the file, `<file>#<selector>`, and hands it with its sum to every recording running (bake/shared/reads.py kind "v"
and the code_ran data channel: a step's tables, a memo's fill, a call cache's entry), so a record keys exactly the parts its computation read.
A selector is one of:
    *                   the row keys
    *.f.g               the value at f.g of every row that has one ({row key: value})
    *.f.g:v             the row keys whose list at f.g holds v
    k?                  whether row k is there and holds anything
    k  k.f  k.f.g       row k whole, or the value at f.g of row k
Each row key, field and held value in a selector is escaped (escape()): `%`, the marks above and the marks a record's formats join by
(`#`, `,`, `=`, `|`, `/`) and control characters stand as `%XX`, so a key holding one names its own row. A key that is no string is in no
JSON object: its absence is constant and no read.
The helpers above take a plain dict of rows as well (a test's, a caller's), and then read it as it is. A read of the file outside load() is a
whole-file read, as any open() is. TABLES names the tables read so, each with the key its rows sit under (a copy elsewhere, a test's, by
its file name).
"""
from __future__ import annotations

import collections.abc
import hashlib
import json
import os
import sys
import urllib.parse

from bake.shared import code_ran
from bake.shared.data_sums import PART, file_sha, parted

PIECES = "data/props/imported_pieces.json"
TABLES = {PIECES: "pieces"}
RECORDERS = {PIECES: "src/shared/map/imported_pieces.gd"}
PARTS_ENV = "MUME_TABLE_PARTS"
PARTS_FILE = "parts_"
NAMES = "*"
EVERY = "*."
HOLDING = ":"
PRESENT = "?"
MISSING = "missing"
_ABSENT = object()
_LOADED = {}
_MARKS = frozenset("%.?:*#,=|/")


def escape(text):
    return "".join("%%%02X" % ord(c) if c in _MARKS or ord(c) < 32 else c for c in text)


def selector_of(key, fields=()):
    return ".".join(escape(part) for part in (key,) + tuple(fields))


def _fields(text):
    return [urllib.parse.unquote(part) for part in text.split(".")]


def path_of(rel):
    return os.path.join(code_ran.PROJECT, rel)


def _rows_key(path):
    return next(key for rel, key in TABLES.items() if os.path.basename(rel) == os.path.basename(path))


def _stamp(path):
    try:
        st = os.stat(path)
    except OSError:
        return None
    return (st.st_size, st.st_mtime_ns, st.st_ino)


def _read(path):
    """(state, rows) of the table at `path`: state "" and its rows, MISSING, or "invalid:<sha256 of its bytes>" with no rows; read as the
    machinery reads, so the open itself is no read of the computation's."""
    code_ran._MAKING.append(True)
    try:
        stamp = _stamp(path)
        held = _LOADED.get(path)
        if held is not None and held[0] == stamp:
            return held[1], held[2]
        if stamp is None:
            state, rows = MISSING, {}
        else:
            with open(path, "rb") as handle:
                data = handle.read()
            try:
                doc = json.loads(data)
                rows = doc.get(_rows_key(path)) if isinstance(doc, dict) else None
                state, rows = ("", rows) if isinstance(rows, dict) else ("", {})
            except ValueError:
                state, rows = "invalid:" + hashlib.sha256(data).hexdigest(), {}
        _LOADED[path] = (stamp, state, rows, Table(path, rows, state))
        return state, rows
    finally:
        code_ran._MAKING.pop()


def _at(value, fields):
    for field in fields:
        if not isinstance(value, dict) or field not in value:
            return _ABSENT
        value = value[field]
    return value


def _part(rows, selector):
    """What selector `selector` reads of `rows` (module text)."""
    if selector == NAMES:
        return sorted(rows)
    if selector.startswith(EVERY):
        fields, holds, held = selector[len(EVERY):].partition(HOLDING)
        path, held = _fields(fields), urllib.parse.unquote(held)
        if holds:
            return sorted(key for key, row in rows.items() if isinstance(_at(row, path), list) and held in _at(row, path))
        return {key: found for key, row in rows.items() if (found := _at(row, path)) is not _ABSENT}
    if selector.endswith(PRESENT):
        key = urllib.parse.unquote(selector[:-len(PRESENT)])
        return None if key not in rows else bool(rows[key])
    key, *fields = _fields(selector)
    found = _at(rows.get(key, _ABSENT), fields) if key in rows else _ABSENT
    return [] if found is _ABSENT else [found]


def _digest(value):
    return hashlib.sha256(json.dumps(value, sort_keys=True, separators=(",", ":"), ensure_ascii=False).encode("utf-8")).hexdigest()


def sum_of(name):
    """The sum of part `name` (`<file>#<selector>`) as the file holds it now."""
    path, selector = parted(name)
    state, rows = _read(path)
    return state or _digest(_part(rows, selector))


def _recording():
    reads = sys.modules.get("bake.shared.reads")
    return bool(code_ran._STACK) or bool(reads is not None and reads._ACTIVE) or code_ran._import_running()


def _copy(value):
    if isinstance(value, dict):
        return {key: _copy(item) for key, item in value.items()}
    if isinstance(value, list):
        return [_copy(item) for item in value]
    return value


class Table(collections.abc.Mapping):
    """The rows of one keyed table as one computation reads them: each access hands the part it read (module text)."""

    def __init__(self, path, rows, state=""):
        self.path = path
        self._rows = rows
        self._state = state
        self._sums = {}

    def read(self, selector):
        if not _recording():
            return
        name = self.path + PART + selector
        if selector not in self._sums:
            self._sums[selector] = self._state or _digest(_part(self._rows, selector))
        reads = sys.modules.get("bake.shared.reads")
        if reads is not None:
            reads.viewed(name)
        code_ran._handed({name: self._sums[selector]})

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
        self.read(EVERY + ".".join(escape(field) for field in fields))
        return {key: _copy(found) for key, row in self._rows.items() if (found := _at(row, fields)) is not _ABSENT}

    def holding(self, held, fields):
        self.read(EVERY + ".".join(escape(field) for field in fields) + HOLDING + escape(held))
        return sorted(key for key, row in self._rows.items() if isinstance(_at(row, fields), list) and held in _at(row, fields))

    def value(self, key, fields, default):
        self.read(selector_of(key, fields))
        found = _at(self._rows.get(key, _ABSENT), fields) if key in self._rows else _ABSENT
        return default if found is _ABSENT else _copy(found)


class Row(collections.abc.Mapping):
    """One row of a Table: a field read hands `key.field`, the row's keys or length its whole."""

    def __init__(self, table, key):
        self._table, self._key = table, key
        self._row = table._rows[key] if isinstance(table._rows[key], dict) else {}

    def __getitem__(self, field):
        if not isinstance(field, str):
            raise KeyError(field)
        self._table.read(selector_of(self._key, (field,)))
        return _copy(self._row[field])

    def get(self, field, default=None):
        if not isinstance(field, str):
            return default
        self._table.read(selector_of(self._key, (field,)))
        return _copy(self._row[field]) if field in self._row else default

    def __contains__(self, field):
        if not isinstance(field, str):
            return False
        self._table.read(selector_of(self._key, (field,)))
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


def bytes_sum(path):
    """The sha256 of the table's bytes ("missing" where there is no file) for the bake's record of its inputs (bake/bake_inputs.py
    input_sums()), read as the machinery reads: a step that writes that record is keyed by the parts it read, never by the whole file."""
    return file_sha(path)


def load(path):
    """The Table of the keyed table at `path` (one object a version of the file); an OSError where there is no file and a ValueError where
    it is no JSON, either after its row keys were read (so a reader that falls back on none still keys the file's state)."""
    path = os.path.abspath(path)
    state, _rows = _read(path)
    table = _LOADED[path][3]
    if state:
        table.read(NAMES)
        if state == MISSING:
            raise FileNotFoundError(path)
        raise ValueError("%s is no JSON: %s" % (path, state))
    return table


def column(rows, *fields):
    """{row key: value at `fields`} of the rows that have one."""
    if isinstance(rows, Table):
        return rows.column(fields)
    return {key: found for key, row in rows.items() if (found := _at(row, fields)) is not _ABSENT}


def holding(rows, held, *fields):
    """The row keys, sorted, whose list at `fields` holds `held`."""
    if isinstance(rows, Table):
        return rows.holding(held, fields)
    return sorted(key for key, row in rows.items() if isinstance(_at(row, fields), list) and held in _at(row, fields))


def value(rows, key, *fields, default=None):
    """The value at `fields` of row `key`, `default` where there is none."""
    if isinstance(rows, Table):
        return rows.value(key, fields, default)
    found = _at(rows.get(key, _ABSENT), fields) if key in rows else _ABSENT
    return default if found is _ABSENT else found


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
    """The part names (`<table>#<selector>`, the table by its repo path) the `runs` Godot processes given godot_env(`folder`) wrote, sorted.
    Each bake step writes one file, empty when it read none, so fewer files than `runs` is PartsLost, never "read nothing"; a name of no
    table of TABLES is a ValueError."""
    files = [name for name in sorted(os.listdir(folder)) if name.startswith(PARTS_FILE) and name.endswith(".txt")] if os.path.isdir(folder) else []
    if len(files) < runs:
        raise PartsLost("%d Godot run(s) wrote %d table parts file(s) in %s: the parts a run read are lost" % (runs, len(files), folder))
    found = set()
    for name in files:
        with open(os.path.join(folder, name), encoding="utf-8") as handle:
            found.update(line for line in handle.read().splitlines() if line)
    for name in found:
        if (parted(name) or ("",))[0] not in TABLES:
            raise ValueError("%s names no keyed table (%s)" % (name, ", ".join(sorted(TABLES))))
    return sorted(found)


def hand(names):
    """Reads each part of `names` (godot_parts()) through load(), so every recording running keys it as its own read; a table gone or no
    JSON is keyed by its state (load())."""
    for name in names:
        rel, selector = parted(name)
        try:
            table = load(path_of(rel))
        except (OSError, ValueError):
            continue
        table.read(selector)
