#!/usr/bin/env python3
"""The real-map proof of the edge step on the piece store (FEAT.516, ADR 0257; SLICE2-PLAN section 6). Not a unit test: Godot runs of
the whole map (one at a time, through the slot) and real data. Prints PROOF lines; exit 1 on any difference.

    python3 tools/edges_proof.py [--work=DIR] [--proofs=1,2,3,4] [--reuse] [--map=MAP]

1. cold == today: the producer's own file (bake_edges.gd --out, while it exists) and the step into an empty store; equal on the
   decompressed bytes, the .gz compared and reported (D9).
2. moved room: room 11998 one cell north (coord y + 1). Incremental on a copy of the cold store == a cold store of the edited map == the
   edited map's own emit. The journal's changed pieces are reported, never asserted.
3. words edit: the first door whose growth comes from its room's words; that sentence removed from the room's description. The emit must
   differ from the base's in that door (else the next door, two tries). Incremental == cold == emit.
4. run orders: people, facts, edges in three orders on the moved map from one base store: the same three exports.
Every Godot run's producer output is kept in WORK/*.log; `--reuse` takes WORK's emits of an earlier run instead of starting Godot again
(the emits are the producer's files; the step itself reads them through prepare()'s `emit_from`, tools/edges_proof.py only).
"""
from __future__ import annotations

import argparse
import json
import os
import re
import shutil
import subprocess
import sys
import time
from xml.sax.saxutils import escape

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path[:0] = [ROOT, HERE]
from bake import edge_pieces, paths, transform, transform_edges, transform_people  # noqa: E402
from bake.store import Store  # noqa: E402

MOVED = "11998"
LIMIT = 600            # seconds: a Godot run over 10 minutes is killed and reported (stop rule 5)
failures = []


def say(line):
    print(line, flush=True)


def proof(name, ok, detail=""):
    say("PROOF %s: %s%s" % (name, "EQUAL" if ok else "DIFFERENT", (" (%s)" % detail) if detail else ""))
    if not ok:
        failures.append(name)


def godot(cmd, log):
    """One Godot run (the slot's own wait included), its output to `log`; the exit code."""
    t0 = time.time()
    with open(log, "w") as handle:
        try:
            code = subprocess.run(cmd, cwd=ROOT, stdout=handle, stderr=subprocess.STDOUT, timeout=LIMIT).returncode
        except subprocess.TimeoutExpired:
            code = "timeout"
    say("  godot: %s -> exit %s (%.0f s), log %s" % (" ".join(cmd[5:7]), code, time.time() - t0, log))
    with open(log) as handle:
        text = handle.read()
    for line in text.splitlines():
        if "found.json: computed" in line:
            say("  STOP (rule 2): the producer computed found.json instead of reading it: " + line.strip())
            sys.exit(1)
        if line.startswith("bake_edges: ") and " edges, " in line:
            say("  " + line.strip())
    return code


def emit(work, name, map_path, reuse):
    """The producer's table for `map_path` at WORK/emit-NAME.json.gz (made by Godot unless --reuse finds it)."""
    out = os.path.join(work, "emit-%s.json.gz" % name)
    if reuse and os.path.isfile(out):
        return out
    code = godot(transform_edges.producer(map_path, out, {}), os.path.join(work, "emit-%s.log" % name))
    if code != 0 or not os.path.isfile(out):
        say("PROOF %s: the producer failed (exit %s)" % (name, code))
        sys.exit(1)
    return out


def read(path):
    with open(path, "rb") as handle:
        return handle.read()


def copy_store(src, dst):
    for suffix in ("", "-wal", "-shm"):
        if os.path.exists(dst + suffix):
            os.remove(dst + suffix)
        if os.path.exists(src + suffix):
            shutil.copy(src + suffix, dst + suffix)


def step(T, store_path, map_path, out, options=None):
    store = Store(store_path)
    try:
        return transform.run(T, store, map_path, out, say=lambda line: None, options=options)
    finally:
        store.close()


def edges_run(store_path, map_path, emit_file, out):
    counts = step(transform_edges, store_path, map_path, out, {"emit_from": emit_file})
    store = Store(store_path)
    try:
        seq = int(store.db.execute("SELECT value FROM meta WHERE name='seq'").fetchone()[0])
        moved = store.db.execute("SELECT kind, key, new_hash IS NULL FROM journal WHERE seq=? AND by='edges' ORDER BY kind, key",
                                 (seq,)).fetchall()
    finally:
        store.close()
    return counts, moved


def compare(name, a, b, what):
    """Equal on the decompressed bytes (the proof); the .gz compared and reported (D9: a container difference alone is a NOTE)."""
    da, db = edge_pieces.ungz(read(a)), edge_pieces.ungz(read(b))
    proof(name, da == db, "%s, %d bytes" % (what, len(da)))
    if da == db and read(a) != read(b):
        say("NOTE %s: the .gz bytes differ, the JSON is equal (D9: the zlib build)" % name)


def report(moved, limit=40):
    say("  journal: %d pieces changed (%d removed)" % (len(moved), sum(1 for m in moved if m[2])))
    for kind, key, gone in moved[:limit]:
        say("    %s %s%s" % (kind, key, " (removed)" if gone else ""))


def edited_map(src, dst, edit):
    with open(src, encoding="utf-8") as handle:
        text = handle.read()
    new = edit(text)
    if new == text:
        raise SystemExit("edges_proof: the edit changed nothing in %s" % src)
    with open(dst, "w", encoding="utf-8") as handle:
        handle.write(new)
    return dst


def room_block(text, room):
    start = text.index('<room id="%s"' % room)
    return start, text.index("</room>", start)


def move_north(text):
    start, end = room_block(text, MOVED)
    block = re.sub(r'(<coord x="-?\d+" y=")(-?\d+)', lambda m: m.group(1) + str(int(m.group(2)) + 1), text[start:end], count=1)
    return text[:start] + block + text[end:]


def word_doors(table):
    """(face, room, sentence) of the doors whose growth was read from their room's words, in the table's order."""
    for face, door in sorted(table["doors"].items(), key=lambda kv: kv[0]):
        growth = door.get("growth") or {}
        found = re.match(r'(\d+)\'s words "(.+)"$', str(growth.get("evidence", "")))
        if growth.get("origin") == "words" and found:
            yield face, found.group(1), found.group(2)


def drop_sentence(room, sentence):
    def edit(text):
        start, end = room_block(text, room)
        block = text[start:end]
        for form in (sentence, escape(sentence), escape(sentence, {'"': "&quot;", "'": "&apos;"})):
            if form in block:
                return text[:start] + block.replace(form, "", 1) + text[end:]
        return text
    return edit


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--work", default=os.path.join(paths.storage(), "bake-model", "edges-proof"))
    parser.add_argument("--proofs", default="1,2,3,4")
    parser.add_argument("--reuse", action="store_true")
    parser.add_argument("--map", default=None)
    a = parser.parse_args(argv)
    wanted = set(a.proofs.split(","))
    work = a.work
    os.makedirs(work, exist_ok=True)
    base_map = a.map or paths.map_path()
    cold_store = os.path.join(work, "cold.sqlite")

    # the base: the step itself into an empty store (the bake's command, its producer included), unless --reuse finds its export
    base_export = os.path.join(work, "cold-base.json.gz")
    if not (a.reuse and os.path.isfile(base_export) and os.path.isfile(cold_store)):
        copy_store(os.path.join(work, "none"), cold_store)
        t0 = time.time()
        with open(os.path.join(work, "cold-base.log"), "w") as handle:
            code = subprocess.run([sys.executable, "-m", "bake.transform_edges", "--map=" + base_map, "--out=" + base_export,
                                   "--store=" + cold_store], cwd=ROOT, stdout=handle, stderr=subprocess.STDOUT, timeout=LIMIT + 300).returncode
        say("  the step, cold, base map: exit %d (%.0f s), log %s" % (code, time.time() - t0, os.path.join(work, "cold-base.log")))
        with open(os.path.join(work, "cold-base.log")) as handle:
            for line in handle:
                if line.startswith(("edges:", "bake_edges: ")) and ("pieces" in line or " edges, " in line):
                    say("  " + line.strip())
        if code != 0:
            say("PROOF cold: the step failed (exit %d)" % code)
            return 1

    if "1" in wanted:
        old = os.path.join(work, "old-base.json.gz")
        if not (a.reuse and os.path.isfile(old)):
            code = godot(["tools/godot_slot.sh", "./run.sh", "--headless", "--script", transform_edges.PRODUCER, "--",
                          "--map=" + base_map, "--out=" + old], os.path.join(work, "old-base.log"))
            if code != 0:
                say("PROOF 1: the old writer failed (exit %s)" % code)
                return 1
        compare("1 cold == today's full run", old, base_export, "bake_edges.gd --out vs the step into an empty store")

    moved_map = edited_map(base_map, os.path.join(work, "moved.xml"), move_north) if wanted & {"2", "4"} else None
    if "2" in wanted:
        moved_emit = emit(work, "moved", moved_map, a.reuse)
        inc_store = os.path.join(work, "inc-moved.sqlite")
        copy_store(cold_store, inc_store)
        counts, moved = edges_run(inc_store, moved_map, moved_emit, os.path.join(work, "inc-moved.json.gz"))
        copy_store(os.path.join(work, "none"), os.path.join(work, "cold-moved.sqlite"))
        edges_run(os.path.join(work, "cold-moved.sqlite"), moved_map, moved_emit, os.path.join(work, "cold-moved.json.gz"))
        compare("2 moved: incremental == cold", os.path.join(work, "inc-moved.json.gz"), os.path.join(work, "cold-moved.json.gz"), "room %s 1N" % MOVED)
        compare("2 moved: cold == emit", os.path.join(work, "cold-moved.json.gz"), moved_emit, "the edited map's own emit")
        report(moved)

    if "3" in wanted:
        base_table = json.loads(edge_pieces.ungz(read(base_export)))
        tries = 0
        for face, room, sentence in word_doors(base_table):
            words_map = edited_map(base_map, os.path.join(work, "words.xml"), drop_sentence(room, sentence))
            words_emit = emit(work, "words", words_map, a.reuse and tries == 0)
            new_door = json.loads(edge_pieces.ungz(read(words_emit)))["doors"].get(face)
            if new_door != base_table["doors"][face]:
                say("  words edit: door %s, room %s, sentence removed: %r" % (face, room, sentence[:80]))
                break
            say("  words edit: door %s did not change; next" % face)
            tries += 1
            if tries == 2:
                proof("3 words: the edit shows in its door", False, "two doors tried")
                break
        else:
            proof("3 words: a door read from words", False, "none found")
        if tries < 2:
            inc_store = os.path.join(work, "inc-words.sqlite")
            copy_store(cold_store, inc_store)
            counts, moved = edges_run(inc_store, words_map, words_emit, os.path.join(work, "inc-words.json.gz"))
            copy_store(os.path.join(work, "none"), os.path.join(work, "cold-words.sqlite"))
            edges_run(os.path.join(work, "cold-words.sqlite"), words_map, words_emit, os.path.join(work, "cold-words.json.gz"))
            compare("3 words: incremental == cold", os.path.join(work, "inc-words.json.gz"), os.path.join(work, "cold-words.json.gz"), face)
            compare("3 words: cold == emit", os.path.join(work, "cold-words.json.gz"), words_emit, "the edited map's own emit")
            report(moved)

    if "4" in wanted:
        import transform_facts
        moved_emit = emit(work, "moved", moved_map, True)
        steps = {"facts": (transform_facts, "reading_facts.json", None), "people": (transform_people, "people.json", None),
                 "edges": (transform_edges, "edges.json.gz", {"emit_from": moved_emit})}
        base_store = os.path.join(work, "orders-base.sqlite")
        copy_store(cold_store, base_store)
        for name in ("facts", "people"):
            T, file, options = steps[name]
            step(T, base_store, base_map, os.path.join(work, "orders-base-" + file), options)
        orders = (("facts", "people", "edges"), ("edges", "facts", "people"), ("people", "edges", "facts"))
        outs = []
        for n, order in enumerate(orders):
            folder = os.path.join(work, "order%d" % n)
            os.makedirs(folder, exist_ok=True)
            store_file = os.path.join(folder, "s.sqlite")
            copy_store(base_store, store_file)
            for name in order:
                T, file, options = steps[name]
                step(T, store_file, moved_map, os.path.join(folder, file), options)
            outs.append(folder)
        for file in ("reading_facts.json", "people.json", "edges.json.gz"):
            same = all(read(os.path.join(o, file)) == read(os.path.join(outs[0], file)) for o in outs[1:])
            proof("4 orders: %s" % file, same, " / ".join(",".join(o) for o in orders))
        compare("4 orders: edges == the moved emit", os.path.join(outs[0], "edges.json.gz"), moved_emit, "the edited map's own emit")

    say("PROOF: %s" % ("all EQUAL" if not failures else "DIFFERENT: " + "; ".join(failures)))
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
