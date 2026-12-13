"""Release step 1m: each area of data/world/pandora_areas.json resolved on MMapper's graph into its rooms (FEAT.607). The area is
defined on the graph alone: anchors (an outside room, the exit, the room entered), ways in, a traversal with stop rules (rooms, exits,
MMapper areas, terrain, a box, max rooms, max hops) and a hand list of rooms. The graph is the room.pm pieces (bake/inputs/ingest.py),
its exits those of bake/shared/exit_rule.py is_exit(); no Pandora map is read.

    python3 -m bake.inputs.area_masks [--areas=FILE] [--store=P]

Writes one `area_mask` piece per area, keyed by its name: name, kind, step, draft, rooms, mask (overlay keys in the traversal's order,
the hand list after), border (the rooms next to the mask, by MMapper id), entries, ok and, when not ok, problems and message. An area
that is not a draft fails the step when its mask is empty, when it names a room the map does not hold, when an anchor's exit does not
lead to its room or when a check's room is not reached; a draft keeps its problems in its piece and is never applied unless named.
Steps 1t, 1r, 5 and 7 read the pieces through load() (read() on a transaction)."""
from __future__ import annotations

import argparse
import collections
import hashlib
import itertools
import json
import os
import sys

from bake.shared import exit_rule
from bake.shared.paths import ROOT

NAME = "area_masks"
KIND = "area_mask"
SIX = frozenset("nesudw")
AREAS = os.path.join(ROOT, "data", "world", "pandora_areas.json")


def adjacency(mm):
    """Who is next to whom: every exit that is an exit (exit_rule.is_exit()), each target on the map, both ways, no self-loop."""
    adj = collections.defaultdict(set)
    for i, room in mm.items():
        flags = room.get("xf", {})
        for d, targets in room.get("exs", {}).items():
            if d not in SIX or not exit_rule.is_exit(flags.get(d, ())):
                continue
            for t in targets:
                if t in mm and t != i:
                    adj[i].add(t)
                    adj[t].add(i)
    return adj


class AreaGraph:
    """MMapper's rooms {id: load_mmapper() record}, their overlay keys {id: key} and the graph the areas are traversed on."""

    def __init__(self, mm, keys, adj=None):
        self.mm, self.keys = mm, keys
        self.by_key = {k: i for i, k in keys.items()}
        self.adj = adj if adj is not None else adjacency(mm)

    def room(self, ref):
        """A room of the config: an overlay key, `map:<MMapper id>` or a bare MMapper id (not stable across exports)."""
        if isinstance(ref, int) or str(ref).isdigit() or str(ref).startswith("map:"):
            i = int(str(ref).replace("map:", ""))
            if i not in self.mm:
                raise ValueError("no MMapper room %s" % ref)
            return i
        if ref not in self.by_key:
            raise ValueError("no room keyed %s in this map" % ref)
        return self.by_key[ref]

    def way(self, row, label):
        """An anchor or a check: {'from': outside room, 'exit': direction, 'room': the room entered}."""
        a, d = self.room(row["from"]), row["exit"]
        targets = self.mm[a]["exs"].get(d, [])
        b = self.room(row["room"]) if "room" in row else (targets[0] if len(targets) == 1 else None)
        if b is None or b not in targets or b not in self.mm:
            raise ValueError("%s: exit %s of %s (%s) does not lead to %s" % (label, d, row["from"], self.mm[a]["name"], row.get("room")))
        return a, d, b

    def mask(self, cfg):
        """The area's rooms, in the order the traversal found them, and its ways in [(outside, dir, inside)]."""
        mm, stop = self.mm, cfg.get("stop", {})
        ways = [self.way(row, row.get("id", "anchor")) for row in cfg.get("anchors", [])]
        for row in cfg.get("entries", []):
            a = self.room(row["room"])
            for b in mm[a]["exs"].get(row["exit"], []):
                if b in mm and (a, row["exit"], b) not in ways:
                    ways.append((a, row["exit"], b))
        closed = {self.room(r) for r in stop.get("rooms", [])} | {a for a, _, _ in ways}
        cut = set()
        for row in stop.get("exits", []):
            a = self.room(row["room"])
            cut |= {frozenset((a, b)) for b in mm[a]["exs"].get(row["exit"], [])}
        areas, terrain, box = stop.get("areas"), set(stop.get("terrain", [])), stop.get("box")
        most, far = stop.get("max_rooms", 10 ** 9), stop.get("max_hops", 10 ** 9)
        hand = [self.room(r) for r in cfg.get("rooms", [])]
        start = [self.way(row, row.get("id", "anchor"))[2] for row in cfg.get("anchors", [])]
        found = {i: 0 for i in start}
        queue = collections.deque(start)
        while queue and len(found) < most:
            a = queue.popleft()
            if found[a] >= far:
                continue
            for b in sorted(self.adj[a]):
                room = mm[b]
                if (b in found or b in closed or frozenset((a, b)) in cut or len(found) >= most
                        or (areas is not None and room["area"] not in areas) or room["terrain"] in terrain
                        or (box and not (box[0] <= room["x"] <= box[1] and box[2] <= room["y"] <= box[3]))):
                    continue
                found[b] = found[a] + 1
                queue.append(b)
        order = list(dict.fromkeys(list(found) + [i for i in hand if i not in found]))
        return order, ways

    def area(self, cfg):
        """The piece of one area (module doc)."""
        out = {"name": cfg["name"], "kind": cfg.get("kind", "surface"), "step": cfg.get("step", 2.3), "draft": bool(cfg.get("draft", False))}
        problems = []
        try:
            order, ways = self.mask(cfg)
        except ValueError as error:
            order, ways = [], []
            problems.append(str(error))
        inside = set(order)
        if not order and not problems:
            problems.append("the mask is empty")
        for row in cfg.get("checks", []):
            label = row.get("id", "check")
            try:
                _, _, b = self.way(row, label)
            except ValueError as error:
                problems.append(str(error))
                continue
            if b not in inside:
                problems.append("%s: the traversal does not reach %s" % (label, self.keys[b]))
        out["rooms"] = len(order)
        out["mask"] = [self.keys[m] for m in order]
        out["border"] = [self.keys[m] for m in sorted({b for a in order for b in self.adj[a]} - inside)]
        out["entries"] = [{"from": self.keys[a], "exit": d, "room": self.keys[b]} for a, d, b in ways]
        out["ok"] = not problems
        if problems:
            out["problems"] = problems
            out["message"] = "; ".join(problems)
        return out


def configs(path=AREAS):
    with open(path, encoding="utf-8") as handle:
        return json.load(handle)["areas"]


def rooms_of(tx):
    """MMapper's rooms {id: record} and their keys {id: key} from the room.pm pieces."""
    mm, keys = {}, {}
    for key, value in tx.all("room.pm").items():
        record = dict(value)
        i = record.pop("id")
        mm[i], keys[i] = record, key
    return mm, keys


def build(mm, keys, areas):
    """{name: piece} of every area of `areas` (the config's rows), in the config's order."""
    graph = AreaGraph(mm, keys)
    return {cfg["name"]: graph.area(cfg) for cfg in areas}


def failures(pieces):
    """The problems of the areas that are not drafts, one line each."""
    return ["%s: %s" % (name, line) for name, piece in pieces.items() if not piece["draft"] for line in piece.get("problems", [])]


def put(tx, pieces):
    """Every area's piece put read-on-write; a piece of an area the config no longer holds removed. Returns the changed count."""
    changed = sum(1 for name, piece in pieces.items() if tx.put(KIND, name, piece, NAME))
    for name in tx.keys(KIND):
        if name not in pieces and tx.remove(KIND, name, NAME):
            changed += 1
    return changed


def read(tx):
    """{name: piece} of every area mask in the store."""
    return tx.all(KIND)


def load(store_file=None):
    """read() on the checkout's piece store (bake/shared/paths.py bake_store()), opened read-only."""
    from bake.shared.store import Store, store_path
    store = Store(store_file or store_path(), create=False)
    try:
        return read(store.reader())
    finally:
        store.close()


def graph_digest(mm, keys):
    """Digest of the map graph fields AreaGraph reads: room keys, area, terrain, coords and exits."""
    h = hashlib.sha256()
    for i, key in sorted(keys.items(), key=lambda kv: kv[1]):
        room = mm[i]
        flags = room.get("xf", {})
        exits = sorted((d, sorted(keys[t] for t in targets if t in keys))
                       for d, targets in room.get("exs", {}).items() if d in SIX and exit_rule.is_exit(flags.get(d, ())))
        h.update(json.dumps([key, room.get("area", ""), room.get("terrain", ""), room.get("x"), room.get("y"), exits],
                            separators=(",", ":")).encode("utf-8"))
        h.update(b"\n")
    return h.hexdigest()


def load_for_map(mm, keys, store_file=None):
    """(pieces, problem) for `mm`/`keys` from the piece store: verifies the store exists, `room.pm` has not moved since step 1m ran,
    the graph digest matches this map and every room named by a mask exists on this map."""
    from bake.shared.store import NoStore, Store, store_path
    try:
        store = Store(store_file or store_path(), create=False)
    except NoStore as error:
        return {}, "%s (release step 1m makes the area masks)" % error
    try:
        tx = store.reader()
        state = tx.step(NAME)
        pieces = read(tx)
        if state["code"] is None or tx.changed(("room.pm",), state["seen"]) or state["code"] != graph_digest(mm, keys):
            return {}, "the area masks were made from another map: release step 1m makes them from the map"
    finally:
        store.close()
    stale = unknown_rooms(pieces, keys.values())
    if stale:
        return {}, "the area masks of %s name rooms this map has not: release step 1m makes them from the map" % ", ".join(stale)
    return pieces, ""


def unknown_rooms(pieces, keys):
    """The areas whose mask, border or ways in name a key the map does not hold: pieces made from another map."""
    held = set(keys)
    return sorted(name for name, piece in pieces.items()
                  if any(k not in held for k in itertools.chain(
                      piece.get("mask") or (), piece.get("border") or (),
                      (row[end] for row in piece.get("entries") or () for end in ("from", "room")))))


def run(store, areas, say=print):
    with store.tx() as tx:
        mm, keys = rooms_of(tx)
        pieces = build(mm, keys, areas)
        bad = failures(pieces)
        if bad:
            raise SystemExit("area masks: %d problems in areas that are not drafts:\n  %s" % (len(bad), "\n  ".join(bad)))
        changed = put(tx, pieces)
        tx.set_step(NAME, graph_digest(mm, keys))
    for name, piece in pieces.items():
        say("%s%s: %d rooms, %d on the border%s" % (name, " [draft]" if piece["draft"] else "", piece["rooms"], len(piece["border"]),
                                                    "" if piece["ok"] else "; " + piece["message"]))
    say("area masks: %d areas from %d rooms, %d pieces changed" % (len(pieces), len(mm), changed))
    return pieces


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("--areas", default=AREAS)
    parser.add_argument("--store", default=None)
    a = parser.parse_args(argv)
    from bake.shared.store import Store, store_path
    store = Store(a.store or store_path())
    try:
        run(store, configs(a.areas))
    finally:
        store.close()
    return 0


if __name__ == "__main__":
    sys.exit(main())
