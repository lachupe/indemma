"""The bake's piece store (option A, ADR 0256; FABLE-per-room-bake.md B.2): one SQLite file of intermediate results, never committed,
never hashed, never compared as a file. Inputs stay text in git; the ingest (bake/inputs/ingest.py) turns them into pieces; transformers
(bake/inputs/transform.py) wake on changed pieces and put their outputs back; exporters write the files the bake reads.

    store = Store(path)
    with store.tx() as tx:              # BEGIN IMMEDIATE; one seq a transaction
        tx.put(kind, key, value, by)    # read-on-write: equal bytes do nothing, no seq moves
        tx.changed(kinds, since)        # [(kind, key)] whose seq is past `since` (a removal too)

Tables: `piece` (kind, key) -> hash, canonical value, seq, writer; `step` a transformer's code key and cursor; `journal` every real
change by hash (D9: hashes, not values; never pruned in this slice); `made` the outputs index (step, call) -> (kind, key); `meta`;
`held` and `held_key` a stopped run's finished pieces (bake/shared/dirty.py Dirty.checkpoint(): the next run extends them).
Commits are synchronous=NORMAL under WAL: a killed step loses nothing it committed (a step commits its finished results in batches,
bake/shared/dirty.py checkpoint(), and a stop commits the rest); a power cut may lose the last commits, never the file's consistency, and a
bake remakes them.
Where it lives: store_path() (bake/shared/paths.py bake_store(), D3), one store a checkout. `piece` is a rowid table (FEAT.517, Fable's slice 2 review): WITHOUT ROWID
with values up to a few hundred KB left 176 of 412 MB unused; a store made before keeps its table (both work the same).

The guard (FEAT.517, Fable's concept review section 3): a piece kind has ONE owner step (the `by` of its rows): a put or removal by
another step raises WrongOwner, so two steps can never mutate the same pieces one after another; the later one reads the earlier one's
pieces and writes its own kind. Inside one transaction a second put or removal of one (kind, key) with other bytes raises SecondWrite
(both writers named); with the same bytes it is counted in `Tx.twice` (waste, not a fault). The transaction then rolls back.
`put_bytes` stores raw bytes (a binary tile, a span of a file) under the same hash, seq and journal, without canon().
"""
from __future__ import annotations

import contextlib
import hashlib
import json
import os
import sqlite3
import urllib.parse

from bake.shared import write_claims
from bake.shared.paths import STORE_ENV, bake_store as store_path  # noqa: F401

SCHEMA = """
CREATE TABLE IF NOT EXISTS piece (kind TEXT NOT NULL, key TEXT NOT NULL, hash BLOB, value BLOB, seq INTEGER NOT NULL, by TEXT NOT NULL,
                                  PRIMARY KEY (kind, key));
CREATE INDEX IF NOT EXISTS piece_changed ON piece (kind, seq);
CREATE TABLE IF NOT EXISTS field_change (kind TEXT NOT NULL, key TEXT NOT NULL, since INTEGER NOT NULL, last INTEGER NOT NULL,
                                         fields TEXT NOT NULL, PRIMARY KEY (kind,key)) WITHOUT ROWID;
CREATE TABLE IF NOT EXISTS label (id INTEGER PRIMARY KEY, kind TEXT NOT NULL, name TEXT NOT NULL, UNIQUE(kind, name));
CREATE TABLE IF NOT EXISTS membership (reader INTEGER NOT NULL, source INTEGER NOT NULL, PRIMARY KEY (reader, source)) WITHOUT ROWID;
CREATE INDEX IF NOT EXISTS readers_by_source ON membership (source, reader);
CREATE TABLE IF NOT EXISTS step (name TEXT PRIMARY KEY, code TEXT NOT NULL, seen INTEGER NOT NULL);
CREATE TABLE IF NOT EXISTS journal (seq INTEGER NOT NULL, kind TEXT NOT NULL, key TEXT NOT NULL, by TEXT NOT NULL, old_hash BLOB, new_hash BLOB);
CREATE INDEX IF NOT EXISTS journal_since ON journal (seq, kind);
CREATE TABLE IF NOT EXISTS made (step TEXT NOT NULL, call TEXT NOT NULL, kind TEXT NOT NULL, key TEXT NOT NULL,
                                 PRIMARY KEY (step, call, kind, key)) WITHOUT ROWID;
CREATE INDEX IF NOT EXISTS made_by_output ON made (step, kind, key);
CREATE TABLE IF NOT EXISTS meta (name TEXT PRIMARY KEY, value);
CREATE TABLE IF NOT EXISTS held (name TEXT PRIMARY KEY, code TEXT NOT NULL, seen INTEGER NOT NULL, read INTEGER NOT NULL, whole INTEGER NOT NULL);
CREATE TABLE IF NOT EXISTS held_key (name TEXT NOT NULL, kind TEXT NOT NULL, key TEXT NOT NULL, PRIMARY KEY (name, kind, key)) WITHOUT ROWID;
"""
BUSY_MS = 120_000
ENV = STORE_ENV
LOOSE = "loose:"


def _plain(o):
    if isinstance(o, (set, frozenset)):
        return {"__set__": sorted(o, key=lambda v: json.dumps(v, sort_keys=True))}
    if isinstance(o, tuple):
        return {"__tuple__": list(o)}
    raise TypeError(type(o))


def _member(value):
    return tuple(_member(item) for item in value) if isinstance(value, (tuple, list)) else value


def _hook(d):
    if "__set__" in d and len(d) == 1:
        return {_member(v) for v in d["__set__"]}
    if "__tuple__" in d and len(d) == 1:
        return tuple(d["__tuple__"])
    return d


def _string_keys(value):
    todo = [value]
    while todo:
        v = todo.pop()
        t = type(v)
        if t is dict or isinstance(v, dict):
            for k, item in v.items():
                if type(k) is not str and not isinstance(k, str):
                    raise TypeError("a piece's key %r is a %s: JSON gives it back a string" % (k, type(k).__name__))
                it = type(item)
                if it is dict or it is list or it is tuple or it is set or it is frozenset or isinstance(item, (dict, list, tuple, set, frozenset)):
                    todo.append(item)
        elif t is list or t is tuple or t is set or t is frozenset or isinstance(v, (list, tuple, set, frozenset)):
            for item in v:
                it = type(item)
                if it is dict or it is list or it is tuple or it is set or it is frozenset or isinstance(item, (dict, list, tuple, set, frozenset)):
                    todo.append(item)


class Encoded:
    __slots__ = ("data",)

    def __init__(self, data: bytes):
        self.data = data


def canon(value):
    """A piece's canonical bytes: JSON, keys sorted, no spaces (the same value is the same bytes); a set as its sorted members. Infinity and
    NaN are refused."""
    _string_keys(value)
    return json.dumps(value, sort_keys=True, separators=(",", ":"), ensure_ascii=False, default=_plain, allow_nan=False).encode("utf-8")


MARKS = ('"__set__"', '"__tuple__"')
MARK_BYTES = tuple(mark.encode("utf-8") for mark in MARKS)


def load(data):
    marks = MARKS if isinstance(data, str) else MARK_BYTES
    return json.loads(data, object_hook=_hook if any(mark in data for mark in marks) else None)


def digest(data):
    return hashlib.sha256(data).digest()


class WrongOwner(RuntimeError):
    """A step put or removed a piece of a kind another step owns (one owner a kind)."""

    def __init__(self, kind, key, owner, by):
        super().__init__("piece (%s, %s) belongs to step %s; step %s may not write it (one owner a kind: write your own kind)"
                         % (kind, key, owner, by))
        self.kind, self.key, self.owner, self.by = kind, key, owner, by


class SecondWrite(RuntimeError):
    """One (kind, key) written twice in one transaction with different bytes."""

    def __init__(self, kind, key, first_by, second_by):
        super().__init__("piece (%s, %s) written twice in one transaction with different bytes: first by %s, then by %s"
                         % (kind, key, first_by, second_by))
        self.kind, self.key, self.first_by, self.second_by = kind, key, first_by, second_by


_RECORDING = []


class KindRecord:
    """The piece kinds one run read and wrote (Store.recording()): every Tx read or write notes its kind here, and a worker forked while it ran
    appends its kinds to the spool the process that began it reads at the end. What a step read of the store is its kinds, and a kind's state is its
    highest seq (Store.seqs()): a no-op put moves none."""

    def __init__(self):
        self.read, self.written, self.steps = set(), set(), set()
        self.owner = os.getpid()
        self.spool = None
        self._taken = 0

    def open_spool(self):
        if self.spool is None and os.getpid() == self.owner:
            import tempfile
            from bake.shared import paths
            handle, self.spool = tempfile.mkstemp(prefix="store-reads-", suffix=".spool", dir=paths.scratch())
            os.close(handle)

    def _target(self, how):
        return {"r": self.read, "s": self.steps}.get(how, self.written)

    def note(self, how, kind):
        target = self._target(how)
        if kind in target:
            return
        target.add(kind)
        if how == "w":
            write_claims.wrote_kind(kind)
        if os.getpid() != self.owner and self.spool is not None:
            handle = os.open(self.spool, os.O_WRONLY | os.O_APPEND)
            try:
                os.write(handle, ("%s\t%s\n" % (how, kind)).encode())
            finally:
                os.close(handle)

    def take(self):
        if self.spool is not None and os.getpid() == self.owner and os.path.exists(self.spool):
            with open(self.spool, "rb") as handle:
                handle.seek(self._taken)
                data = handle.read()
            end = data.rfind(b"\n") + 1
            self._taken += end
            for line in data[:end].decode().splitlines():
                how, _, kind = line.partition("\t")
                self._target(how).add(kind)
        return self

    def close(self):
        if self.spool is not None and os.getpid() == self.owner:
            try:
                os.remove(self.spool)
            except OSError:
                pass
            self.spool = None


def _note(how, kind):
    for collector in _RECORDING:
        collector.note(how, kind)


def _before_fork():
    for collector in _RECORDING:
        collector.open_spool()


if hasattr(os, "register_at_fork"):
    os.register_at_fork(before=_before_fork)


@contextlib.contextmanager
def recording():
    """A KindRecord of every piece kind read or written from now until the block ends (nested recordings each hold the inner ones too)."""
    collector = KindRecord()
    _RECORDING.append(collector)
    try:
        yield collector
    finally:
        _RECORDING.remove(collector)
        collector.take()
        collector.close()


def _open_reader(path):
    uri = "file:%s?mode=ro" % urllib.parse.quote(os.path.abspath(path))
    return sqlite3.connect(uri, uri=True, isolation_level=None, timeout=BUSY_MS / 1000)


def read_piece(path, kind, key):
    """A piece's bytes read on a fresh read-only connection (a forked worker never uses its parent's): None for none."""
    _note("r", kind)
    db = _open_reader(path)
    try:
        row = db.execute("SELECT value FROM piece WHERE kind=? AND key=? AND hash IS NOT NULL", (kind, key)).fetchone()
        return bytes(row[0]) if row is not None and row[0] is not None else None
    finally:
        db.close()


class Tx:
    """One transaction: every put, removal, outputs-index line and cursor of it carries the same seq, or none does."""

    def __init__(self, db, seq):
        self.db, self.seq = db, seq
        self.puts = {"changed": 0, "same": 0, "removed": 0}
        self.written = {}
        self.twice = 0
        self.owners = {}
        self._known_hashes = {}

    def _owner(self, kind):
        if kind not in self.owners:
            row = self.db.execute("SELECT by FROM piece WHERE kind=? LIMIT 1", (kind,)).fetchone()
            self.owners[kind] = row[0] if row is not None else None
        return self.owners[kind]

    def _guard(self, kind, key, new, by):
        """One owner a kind, one write a piece a transaction (module doc): raises, never repairs."""
        owner = self._owner(kind)
        if owner is not None and owner != by:
            raise WrongOwner(kind, key, owner, by)
        self.owners[kind] = by
        first = self.written.get((kind, key))
        if first is not None:
            if first[0] != new:
                raise SecondWrite(kind, key, first[1], by)
            self.twice += 1
        self.written[(kind, key)] = (new, by)

    def warm_hashes(self, pairs):
        by_kind = {}
        for kind, key in pairs:
            if (kind, key) not in self._known_hashes:
                by_kind.setdefault(kind, []).append(key)
        for kind, keys in by_kind.items():
            for i in range(0, len(keys), 500):
                chunk = keys[i:i + 500]
                for key in chunk:
                    self._known_hashes[(kind, key)] = None
                marks = ",".join("?" * len(chunk))
                for key, hashed in self.db.execute(
                    "SELECT key, hash FROM piece WHERE kind=? AND key IN (%s) AND hash IS NOT NULL" % marks,
                    (kind, *chunk),
                ):
                    self._known_hashes[(kind, key)] = hashed

    def _hash(self, kind, key):
        pair = (kind, key)
        if pair in self._known_hashes:
            return self._known_hashes[pair]
        row = self.db.execute("SELECT hash FROM piece WHERE kind=? AND key=?", (kind, key)).fetchone()
        return row[0] if row is not None else None

    def put(self, kind, key, value, by, *, fields=False):
        """Read-on-write: equal bytes do nothing (False); different bytes replace the value and move its seq to this one's (True)."""
        return self.put_bytes(kind, key, canon(value), by, fields=fields)

    def put_bytes(self, kind, key, data, by, *, fields=False):
        """put() of raw bytes (FEAT.517: a tile of a binary file, a span of a text file): no canon(), the same hash, seq and journal."""
        data = bytes(data)
        new = digest(data)
        _note("w", kind)
        self._guard(kind, key, new, by)
        old = self._hash(kind, key)
        if old == new:
            self.puts["same"] += 1
            return False
        if fields:
            self._field_change(kind, key, load(data))
        self.db.execute("INSERT OR REPLACE INTO piece VALUES (?,?,?,?,?,?)", (kind, key, new, data, self.seq, by))
        self.db.execute("INSERT INTO journal VALUES (?,?,?,?,?,?)", (self.seq, kind, key, by, old, new))
        if (kind, key) in self._known_hashes:
            self._known_hashes[(kind, key)] = new
        self.puts["changed"] += 1
        return True

    def remove(self, kind, key, by, *, fields=False):
        """A piece gone: its row stays with no hash, so changed() shows the removal. False where there was none."""
        _note("w", kind)
        self._guard(kind, key, None, by)
        old = self._hash(kind, key)
        if old is None:
            return False
        if fields:
            self._field_change(kind, key, {})
        self.db.execute("UPDATE piece SET hash=NULL, value=NULL, seq=?, by=? WHERE kind=? AND key=?", (self.seq, by, kind, key))
        self.db.execute("INSERT INTO journal VALUES (?,?,?,?,?,?)", (self.seq, kind, key, by, old, None))
        if (kind, key) in self._known_hashes:
            self._known_hashes[(kind, key)] = None
        self.puts["removed"] += 1
        return True

    def retire(self, kinds):
        """The live pieces of kinds no step writes any more, removed in their last writer's name. Returns how many."""
        return sum(self.remove(kind, key, self._owner(kind)) for kind in kinds for key in self.keys(kind))

    def _field_change(self, kind, key, value):
        """One bounded record per watched piece. Each field retains its last change across independent reader cursors."""
        previous = self.db.execute("SELECT seq,value FROM piece WHERE kind=? AND key=?", (kind, key)).fetchone()
        last, data = previous or (0, None)
        old = load(data) if data is not None else {}
        if not isinstance(old, dict) or not isinstance(value, dict):
            return
        held = self.db.execute("SELECT since,fields FROM field_change WHERE kind=? AND key=? AND last=?", (kind, key, last)).fetchone()
        since, fields = (held[0], json.loads(held[1])) if held else (last, {})
        for name in old.keys() | value.keys():
            if name not in old or name not in value or canon(old[name]) != canon(value[name]):
                fields[name] = self.seq
        self.db.execute("INSERT OR REPLACE INTO field_change VALUES (?,?,?,?,?)", (kind, key, since, self.seq, json.dumps(fields)))

    def changed_fields(self, kind, key, since):
        """None means the field history does not cover this reader's cursor."""
        _note("r", kind)
        row = self.db.execute("SELECT f.fields FROM field_change f JOIN piece p USING(kind,key) "
                              "WHERE f.kind=? AND f.key=? AND f.since<=? AND f.last=p.seq", (kind, key, since)).fetchone()
        if row is None:
            return None
        return {name for name, seq in json.loads(row[0]).items() if seq > since}

    def affects(self, kind, key, since, names):
        changed = self.changed_fields(kind, key, since)
        return changed is None or not changed.isdisjoint(names)

    def _drop_index(self, kind):
        self.db.execute("DELETE FROM membership WHERE reader IN (SELECT id FROM label WHERE kind=?)", (kind,))
        self.db.execute("DELETE FROM label WHERE kind=?", (kind,))
        self.db.execute("DELETE FROM meta WHERE name IN (?,?)", ("members:" + kind, "direct:" + kind))

    def refresh_index(self, kind, select, rebuild=False):
        """Apply changed memberships, including removals, inside the producer's transaction."""
        _note("r", kind)
        name = "members:" + kind
        row = self.db.execute("SELECT value FROM meta WHERE name=?", (name,)).fetchone()
        direct = select is iter
        version = getattr(select, "__dict__", {}).get("index_version", int(direct))
        old = self.db.execute("SELECT value FROM meta WHERE name=?", ("direct:" + kind,)).fetchone()
        since = row[0] if row and old and old[0] == version and (not rebuild or direct) else -1
        last = self.seqs((kind,))[kind]
        if last == since:
            return
        if row and since < 0:
            self._drop_index(kind)
        ids = {}

        def number(text):
            if text not in ids:
                old = self.db.execute("SELECT id FROM label WHERE kind=? AND name=?", (kind, text)).fetchone() if since >= 0 else None
                ids[text] = old[0] if old else self.db.execute("INSERT INTO label(kind,name) VALUES (?,?)", (kind, text)).lastrowid
            return ids[text]

        rows = self.db.execute("SELECT key, value FROM piece WHERE kind=? AND seq>?", (kind, since))
        pairs = []
        for key, data in rows:
            reader = number(key)
            if since >= 0:
                self.db.execute("DELETE FROM membership WHERE reader=?", (reader,))
            if data is not None:
                for token in select(load(data)):
                    pairs.append((reader, number(token)))
        if pairs:
            self.db.executemany("INSERT OR IGNORE INTO membership VALUES (?,?)", pairs)
        self.db.executemany("INSERT OR REPLACE INTO meta VALUES (?,?)", ((name, last), ("direct:" + kind, version)))

    def dependencies(self, kind, keys):
        """Return the last indexed tokens, including those of a reader removed since the last refresh."""
        _note("r", kind)
        query = ("SELECT s.name FROM label r JOIN membership m ON r.id=m.reader JOIN label s ON s.id=m.source "
                 "WHERE r.kind=? AND r.name=?")
        return {token for key in keys for token, in self.db.execute(query, (kind, key))}

    def readers(self, kind, tokens):
        _note("r", kind)
        query = ("SELECT r.name FROM label s JOIN membership m ON s.id=m.source JOIN label r ON r.id=m.reader "
                 "WHERE s.kind=? AND s.name=?")
        return {key for token in tokens for key, in self.db.execute(query, (kind, token))}

    def writers(self):
        held = {}
        row = self.db.execute("SELECT kind, by FROM piece ORDER BY kind LIMIT 1").fetchone()
        while row:
            held[row[0]] = row[1]
            row = self.db.execute("SELECT kind, by FROM piece WHERE kind>? ORDER BY kind LIMIT 1", (row[0],)).fetchone()
        row = self.db.execute("SELECT step, kind FROM made ORDER BY step, kind LIMIT 1").fetchone()
        while row:
            held.setdefault(row[1], row[0])
            row = self.db.execute("SELECT step, kind FROM made WHERE (step,kind)>(?,?) ORDER BY step,kind LIMIT 1", row).fetchone()
        return held

    def drop_orphan_kinds(self, owned):
        """Every piece and outputs index line of a kind whose writer owned(by) refuses (FIX.990); the journal keeps their history."""
        if not self.seq or not self.db.in_transaction:
            raise RuntimeError("orphan kinds are dropped only in a write transaction")
        orphans = sorted(kind for kind, by in self.writers().items() if not owned(by))
        self.db.executemany("DELETE FROM made WHERE kind=?", [(kind,) for kind in orphans])
        self.db.executemany("DELETE FROM piece WHERE kind=?", [(kind,) for kind in orphans])
        for kind in orphans:
            self._drop_index(kind)
        return orphans

    def get(self, kind, key):
        _note("r", kind)
        row = self.db.execute("SELECT value FROM piece WHERE kind=? AND key=?", (kind, key)).fetchone()
        return load(row[0]) if row is not None and row[0] is not None else None

    def get_bytes(self, kind, key):
        """The stored bytes of a piece (put_bytes' or canon()'s), None for none or a removed one."""
        _note("r", kind)
        row = self.db.execute("SELECT value FROM piece WHERE kind=? AND key=?", (kind, key)).fetchone()
        return bytes(row[0]) if row is not None and row[0] is not None else None

    def all_bytes(self, kind):
        """{key: bytes} of every live piece of a kind."""
        _note("r", kind)
        return {k: bytes(v) for k, v in self.db.execute("SELECT key, value FROM piece WHERE kind=? AND hash IS NOT NULL", (kind,))}

    def made_for(self, step, calls):
        out = set()
        items = list(calls)
        for i in range(0, len(items), 500):
            chunk = items[i:i + 500]
            marks = ",".join("?" * len(chunk))
            out.update(self.db.execute("SELECT kind, key FROM made WHERE step=? AND call IN (%s)" % marks, (step, *chunk)))
        return out

    def _prefix_range(self, prefix):
        return prefix, prefix[:-1] + chr(ord(prefix[-1]) + 1)

    def layer_keys(self, rel):
        _note("r", "entry")
        lo, hi = self._prefix_range(rel + "#")
        return [r[0] for r in self.db.execute("SELECT key FROM piece WHERE kind='entry' AND key>=? AND key<? AND hash IS NOT NULL", (lo, hi))]

    def keys(self, kind):
        _note("r", kind)
        return [r[0] for r in self.db.execute("SELECT key FROM piece WHERE kind=? AND hash IS NOT NULL ORDER BY key", (kind,))]

    def all(self, kind):
        _note("r", kind)
        return {k: load(v) for k, v in self.db.execute("SELECT key, value FROM piece WHERE kind=? AND hash IS NOT NULL ORDER BY key", (kind,))}

    def all_prefixed(self, kind, prefixes):
        _note("r", kind)
        out = {}
        for prefix in prefixes:
            lo, hi = self._prefix_range(prefix)
            for k, v in self.db.execute(
                "SELECT key, value FROM piece WHERE kind=? AND key>=? AND key<? AND hash IS NOT NULL ORDER BY key",
                (kind, lo, hi),
            ):
                out[k] = load(v)
        return out

    def field(self, kind, name):
        """{key: the field `name` of its value, None for none} of every live piece of a kind, without the rest of the values."""
        _note("r", kind)
        return dict(self.db.execute("SELECT key, json_extract(CAST(value AS TEXT), ?) FROM piece WHERE kind=? AND hash IS NOT NULL ORDER BY key",
                                    ('$."%s"' % name, kind)))

    def changed(self, kinds, since):
        """The changed-pieces queue: (kind, key) of every piece of `kinds` whose seq is past `since`, removals included."""
        out = []
        for kind in kinds:
            _note("r", kind)
            out.extend((kind, key) for key in self.moved(kind, since, self.seq_now()))
        return out

    def hashes(self, kinds):
        """[(kind, key, hash)] of every live piece of `kinds`, in kind and key order."""
        marks = ",".join("?" * len(kinds))
        for kind in kinds:
            _note("r", kind)
        return list(self.db.execute("SELECT kind, key, hash FROM piece WHERE kind IN (%s) AND hash IS NOT NULL ORDER BY kind, key" % marks, tuple(kinds)))

    def rows(self, kind):
        """{key: stored bytes} of every row of a kind, a removed piece's too (None)."""
        _note("r", kind)
        return {k: v for k, v in self.db.execute("SELECT key, value FROM piece WHERE kind=?", (kind,))}

    def moved(self, kind, after, upto):
        """The sorted keys of a kind whose seq is in (after, upto]: changed or removed."""
        _note("r", kind)
        return sorted(r[0] for r in self.db.execute("SELECT key FROM piece WHERE kind=? AND seq>? AND seq<=?", (kind, after, upto)))

    def kinds(self, like="%"):
        """The sorted piece kinds with a row, matching the LIKE pattern `like` (each noted as read)."""
        out = sorted(r[0] for r in self.db.execute("SELECT DISTINCT kind FROM piece WHERE kind LIKE ?", (like,)))
        for kind in out:
            _note("r", kind)
        return out

    def live_hashes(self, kind):
        """{key: hash} of every live piece of a kind."""
        _note("r", kind)
        return dict(self.db.execute("SELECT key, hash FROM piece WHERE kind=? AND hash IS NOT NULL", (kind,)))

    def live_kinds(self):
        out = sorted(r[0] for r in self.db.execute("SELECT DISTINCT kind FROM piece WHERE hash IS NOT NULL"))
        for kind in out:
            _note("r", kind)
        return out

    def step_codes(self):
        return dict(self.db.execute("SELECT name, code FROM step"))

    def has_live(self, kind):
        _note("r", kind)
        return self.db.execute("SELECT 1 FROM piece WHERE kind=? AND hash IS NOT NULL LIMIT 1", (kind,)).fetchone() is not None

    def live_counts(self, kinds=None):
        """{kind: live pieces} (each kind noted as read)."""
        if kinds is not None:
            out = {kind: self.db.execute("SELECT COUNT(*) FROM piece WHERE kind=? AND hash IS NOT NULL", (kind,)).fetchone()[0]
                   for kind in set(kinds)}
        else:
            out = dict(self.db.execute("SELECT kind, COUNT(*) FROM piece WHERE hash IS NOT NULL GROUP BY kind"))
        for kind in out:
            _note("r", kind)
        return out

    def seqs(self, kinds, single_keys=()):
        """Latest write or removal, restricted to one key for a kind whose reader names only that piece."""
        out = {}
        limited = dict(single_keys)
        for kind in sorted(set(kinds)):
            if kind in limited:
                row = self.db.execute("SELECT MAX(seq) FROM piece WHERE kind=? AND key=?", (kind, limited[kind])).fetchone()
            else:
                row = self.db.execute("SELECT MAX(seq) FROM piece WHERE kind=?", (kind,)).fetchone()
            out[kind] = row[0] or 0
        return out

    def seq_now(self):
        """The seq of the last transaction (0 for a new store)."""
        row = self.db.execute("SELECT value FROM meta WHERE name='seq'").fetchone()
        return int(row[0]) if row else 0

    def kinds_since(self, seq):
        """The kinds with a real change after `seq` (the journal): what was written since."""
        return [r[0] for r in self.db.execute("SELECT DISTINCT kind FROM journal WHERE seq>? ORDER BY kind", (seq,))]

    def steps_since(self, seq):
        """The transformers that ran after `seq` (their step row moved)."""
        return [r[0] for r in self.db.execute("SELECT name FROM step WHERE seen>? ORDER BY name", (seq,))]

    def forget(self, names):
        """The transformers `names` start from nothing at their next run (their code key and cursor removed)."""
        self.db.executemany("DELETE FROM step WHERE name=?", [(name,) for name in names])
        self.db.executemany("DELETE FROM held WHERE name=?", [(name,) for name in names])
        self.db.executemany("DELETE FROM held_key WHERE name=?", [(name,) for name in names])
        self.db.executemany("DELETE FROM meta WHERE name=?", [(LOOSE + name,) for name in names])

    def step(self, name):
        """{"code", "seen"} of a transformer: the code key it last ran with and the seq it has seen ({None, -1} for a new store)."""
        row = self.db.execute("SELECT code, seen FROM step WHERE name=?", (name,)).fetchone()
        return {"code": row[0], "seen": row[1]} if row else {"code": None, "seen": -1}

    def set_step(self, name, code):
        self.db.execute("INSERT OR REPLACE INTO step VALUES (?,?,?)", (name, code, self.seq))
        _note("s", name)

    def loose(self, name):
        """The parts of keyed tables the transformer's runs read with no room's reads open (code_ran.loose_parts()); None before any run kept them."""
        row = self.db.execute("SELECT value FROM meta WHERE name=?", (LOOSE + name,)).fetchone()
        return frozenset(json.loads(row[0])) if row else None

    def set_loose(self, name, parts):
        self.db.execute("INSERT OR REPLACE INTO meta VALUES (?,?)", (LOOSE + name, json.dumps(sorted(parts))))

    def made(self, step, call):
        """[(kind, key)] the call last made."""
        return [(r[0], r[1]) for r in self.db.execute("SELECT kind, key FROM made WHERE step=? AND call=? ORDER BY kind, key", (step, call))]

    def set_made(self, step, call, outputs):
        """The call's outputs now: `outputs` [(kind, key)] replace what it made before."""
        self.db.execute("DELETE FROM made WHERE step=? AND call=?", (step, call))
        self.db.executemany("INSERT OR IGNORE INTO made VALUES (?,?,?,?)", [(step, call, kind, key) for kind, key in outputs])

    def unmake(self, step, kind, key):
        """The output (kind, key) is no call's any more (it was removed)."""
        self.db.execute("DELETE FROM made WHERE step=? AND kind=? AND key=?", (step, kind, key))

    def makers(self, step, kind, key):
        """The calls that list (kind, key) among their outputs."""
        return [r[0] for r in self.db.execute("SELECT call FROM made WHERE step=? AND kind=? AND key=? ORDER BY call", (step, kind, key))]


class NoStore(RuntimeError):
    pass


class Store:
    def __init__(self, path, create=True):
        folder = os.path.dirname(os.path.abspath(path))
        self.path = path
        if not create:
            if not os.path.isfile(path):
                raise NoStore("no piece store at %s: this checkout has not baked" % path)
            self.db = _open_reader(path)
            self.db.execute("PRAGMA busy_timeout=%d" % BUSY_MS)
            return
        os.makedirs(folder, exist_ok=True)
        self.db = sqlite3.connect(path, isolation_level=None, timeout=BUSY_MS / 1000)
        self.db.execute("PRAGMA busy_timeout=%d" % BUSY_MS)
        self.db.execute("PRAGMA journal_mode=WAL")
        self.db.execute("PRAGMA synchronous=NORMAL")
        self.db.execute("PRAGMA cache_size=-65536")
        self.db.executescript(SCHEMA)

    def close(self):
        self.db.close()

    def reader(self):
        return Tx(self.db, 0)

    @contextlib.contextmanager
    def tx(self):
        """One transaction (BEGIN IMMEDIATE): its puts, its outputs index and its cursor move together, or not at all."""
        self.db.execute("BEGIN IMMEDIATE")
        try:
            row = self.db.execute("SELECT value FROM meta WHERE name='seq'").fetchone()
            seq = (int(row[0]) if row else 0) + 1
            self.db.execute("INSERT OR REPLACE INTO meta VALUES ('seq', ?)", (seq,))
            yield Tx(self.db, seq)
            self.db.execute("COMMIT")
        except BaseException:
            self.db.execute("ROLLBACK")
            raise
