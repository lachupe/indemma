"""The bake's piece store (option A, ADR 0256; FABLE-per-room-bake.md B.2): one SQLite file of intermediate results, never committed,
never hashed, never compared as a file. Inputs stay text in git; the ingest (bake/ingest.py) turns them into pieces; transformers
(bake/transform.py) wake on changed pieces and put their outputs back; exporters write the files the bake reads.

    store = Store(path)
    with store.tx() as tx:              # BEGIN IMMEDIATE; one seq a transaction
        tx.put(kind, key, value, by)    # read-on-write: equal bytes do nothing, no seq moves
        tx.changed(kinds, since)        # [(kind, key)] whose seq is past `since` (a removal too)

Tables: `piece` (kind, key) -> hash, canonical value, seq, writer; `step` a transformer's code key and cursor; `journal` every real
change by hash (D9: hashes, not values; never pruned in this slice); `made` the outputs index (step, call) -> (kind, key); `meta`.
Where it lives: store_path() (D3), one store a checkout.
"""
from __future__ import annotations

import contextlib
import hashlib
import json
import os
import sqlite3

SCHEMA = """
CREATE TABLE IF NOT EXISTS piece (kind TEXT NOT NULL, key TEXT NOT NULL, hash BLOB, value BLOB, seq INTEGER NOT NULL, by TEXT NOT NULL,
                                  PRIMARY KEY (kind, key)) WITHOUT ROWID;
CREATE INDEX IF NOT EXISTS piece_changed ON piece (kind, seq);
CREATE TABLE IF NOT EXISTS step (name TEXT PRIMARY KEY, code TEXT NOT NULL, seen INTEGER NOT NULL);
CREATE TABLE IF NOT EXISTS journal (seq INTEGER NOT NULL, kind TEXT NOT NULL, key TEXT NOT NULL, by TEXT NOT NULL, old_hash BLOB, new_hash BLOB);
CREATE TABLE IF NOT EXISTS made (step TEXT NOT NULL, call TEXT NOT NULL, kind TEXT NOT NULL, key TEXT NOT NULL,
                                 PRIMARY KEY (step, call, kind, key)) WITHOUT ROWID;
CREATE INDEX IF NOT EXISTS made_by_output ON made (step, kind, key);
CREATE TABLE IF NOT EXISTS meta (name TEXT PRIMARY KEY, value);
"""
BUSY_MS = 120_000
ENV = "MUME_BAKE_STORE"


def store_path(project=None):
    """Where a checkout's store lives (D3): `MUME_BAKE_STORE`, else <storage>/bake-store/<checkout folder name>/pieces.sqlite. Not the
    scratch folder (swept; the store must outlive a bake), never in git."""
    if os.environ.get(ENV):
        return os.environ[ENV]
    from bake import paths
    from bake.common import PROJECT
    root = project or PROJECT
    return os.path.join(paths.storage(), "bake-store", os.path.basename(os.path.normpath(root)), "pieces.sqlite")


def _plain(o):
    if isinstance(o, (set, frozenset)):
        return {"__set__": sorted(o, key=lambda v: json.dumps(v, sort_keys=True))}
    if isinstance(o, tuple):
        return {"__tuple__": list(o)}
    raise TypeError(type(o))


def _hook(d):
    if "__set__" in d and len(d) == 1:
        return set(tuple(v) if isinstance(v, list) else v for v in d["__set__"])
    if "__tuple__" in d and len(d) == 1:
        return tuple(d["__tuple__"])
    return d


def canon(value):
    """A piece's canonical bytes: JSON, keys sorted, no spaces (the same value is the same bytes); a set as its sorted members."""
    return json.dumps(value, sort_keys=True, separators=(",", ":"), ensure_ascii=False, default=_plain).encode("utf-8")


def load(data):
    return json.loads(data, object_hook=_hook)


def digest(data):
    return hashlib.sha256(data).digest()


class Tx:
    """One transaction: every put, removal, outputs-index line and cursor of it carries the same seq, or none does."""

    def __init__(self, db, seq):
        self.db, self.seq = db, seq
        self.puts = {"changed": 0, "same": 0, "removed": 0}

    def _hash(self, kind, key):
        row = self.db.execute("SELECT hash FROM piece WHERE kind=? AND key=?", (kind, key)).fetchone()
        return row[0] if row is not None else None

    def put(self, kind, key, value, by):
        """Read-on-write: equal bytes do nothing (False); different bytes replace the value and move its seq to this one's (True)."""
        data = canon(value)
        new = digest(data)
        old = self._hash(kind, key)
        if old == new:
            self.puts["same"] += 1
            return False
        self.db.execute("INSERT OR REPLACE INTO piece VALUES (?,?,?,?,?,?)", (kind, key, new, data, self.seq, by))
        self.db.execute("INSERT INTO journal VALUES (?,?,?,?,?,?)", (self.seq, kind, key, by, old, new))
        self.puts["changed"] += 1
        return True

    def remove(self, kind, key, by):
        """A piece gone: its row stays with no hash, so changed() shows the removal. False where there was none."""
        old = self._hash(kind, key)
        if old is None:
            return False
        self.db.execute("UPDATE piece SET hash=NULL, value=NULL, seq=?, by=? WHERE kind=? AND key=?", (self.seq, by, kind, key))
        self.db.execute("INSERT INTO journal VALUES (?,?,?,?,?,?)", (self.seq, kind, key, by, old, None))
        self.puts["removed"] += 1
        return True

    def get(self, kind, key):
        row = self.db.execute("SELECT value FROM piece WHERE kind=? AND key=?", (kind, key)).fetchone()
        return load(row[0]) if row is not None and row[0] is not None else None

    def keys(self, kind):
        return [r[0] for r in self.db.execute("SELECT key FROM piece WHERE kind=? AND hash IS NOT NULL ORDER BY key", (kind,))]

    def all(self, kind):
        return {k: load(v) for k, v in self.db.execute("SELECT key, value FROM piece WHERE kind=? AND hash IS NOT NULL ORDER BY key", (kind,))}

    def changed(self, kinds, since):
        """The changed-pieces queue: (kind, key) of every piece of `kinds` whose seq is past `since`, removals included."""
        out = []
        for kind in kinds:
            out.extend((kind, r[0]) for r in self.db.execute("SELECT key FROM piece WHERE kind=? AND seq>? ORDER BY key", (kind, since)))
        return out

    def step(self, name):
        """{"code", "seen"} of a transformer: the code key it last ran with and the seq it has seen ({None, -1} for a new store)."""
        row = self.db.execute("SELECT code, seen FROM step WHERE name=?", (name,)).fetchone()
        return {"code": row[0], "seen": row[1]} if row else {"code": None, "seen": -1}

    def set_step(self, name, code):
        self.db.execute("INSERT OR REPLACE INTO step VALUES (?,?,?)", (name, code, self.seq))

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


class Store:
    def __init__(self, path):
        folder = os.path.dirname(os.path.abspath(path))
        os.makedirs(folder, exist_ok=True)
        self.path = path
        self.db = sqlite3.connect(path, isolation_level=None, timeout=BUSY_MS / 1000)
        self.db.execute("PRAGMA busy_timeout=%d" % BUSY_MS)
        self.db.execute("PRAGMA journal_mode=WAL")
        self.db.executescript(SCHEMA)

    def close(self):
        self.db.close()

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
