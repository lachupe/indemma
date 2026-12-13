"""The small inputs of the land stages as pieces of the store (FEAT.517 slice): the relief reading stamped with the map (step 1r, kind
`relief`, one piece an area), the readings' facts (step 2's own kind `fact`), the settle input and the story-off census (step 4, kinds
`settle_input` and `census_storyoff`, one piece a section reshaped from step 3l and 3r pieces). Each kind has one writer;
steps 5 and 7 read them here, no file passes between the steps.

    put_sections(tx, kind, doc, by)   a document's sections put read-on-write, a section gone removed
    document(kind)                    the document again from its sections ({} when the store holds none)
    reading_facts()                   step 2's facts, by id
    relief(name)                      the stamped relief reading of area `name`, None for none
    digest(value)                     sha1 hex of a value's canonical store bytes
    label(kind)                       what a report names as the source of a document read here"""
from __future__ import annotations

import contextlib
import hashlib

RELIEF = "relief"
FACT = "fact"
SETTLE = "settle_input"
CENSUS = "census_storyoff"
TERRAIN_FACT = "terrain_fact"
TERRAIN_FACT_AREA = "terrain_fact_area"


def put_sections(tx, kind, doc, by):
    changed = sum(1 for key, value in doc.items() if tx.put(kind, key, value, by))
    for key in tx.keys(kind):
        if key not in doc and tx.remove(kind, key, by):
            changed += 1
    return changed


@contextlib.contextmanager
def reader(store_file=None):
    from bake.shared.store import Store, store_path
    store = Store(store_file or store_path(), create=False)
    try:
        yield store.reader()
    finally:
        store.close()


def document(kind, store_file=None):
    with reader(store_file) as tx:
        return tx.all(kind)


def reading_facts(store_file=None, require_step=False):
    with reader(store_file) as tx:
        rows = tx.all(FACT)
        if require_step and not rows and tx.step("facts")["code"] is None:
            raise LookupError("step 2 (facts) has not run")
        return [value for _key, value in sorted(rows.items())]


def terrain_facts(store_file=None, require_step=False):
    with reader(store_file) as tx:
        raw_areas = tx.all(TERRAIN_FACT_AREA)
        rows = tx.all(TERRAIN_FACT)
        if require_step and not raw_areas and not rows and tx.step("terrain_facts")["code"] is None:
            raise LookupError("step 1t (terrain_facts) has not run")
    areas = {}
    map_sha1 = ""
    for name, info in sorted(raw_areas.items()):
        clean = dict(info)
        sha1 = clean.pop("map_sha1", "")
        if sha1 and not map_sha1:
            map_sha1 = sha1
        areas[name] = clean
    facts = [value for _key, value in sorted(rows.items())]
    return {
        "schema": 1,
        "generated_by": "bake/facts/terrain_facts.py",
        "map": {"sha1": map_sha1},
        "areas": areas,
        "facts": facts,
    }


def relief(name, store_file=None):
    with reader(store_file) as tx:
        return tx.get(RELIEF, name)


def digest(value):
    from bake.shared import store
    return hashlib.sha1(store.canon(value)).hexdigest()


def kinds_digest(kinds, store_file=None):
    from bake.shared.store import NoStore
    try:
        with reader(store_file) as tx:
            rows = tx.hashes(kinds)
    except NoStore:
        return {}
    by_kind = {}
    for kind, key, h in rows:
        by_kind.setdefault(kind, hashlib.sha256()).update(key.encode("utf-8") + b"\0" + bytes(h))
    return {kind: d.hexdigest() for kind, d in sorted(by_kind.items())}


def label(kind):
    return "store:" + kind
