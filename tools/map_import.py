#!/usr/bin/env python3
from __future__ import annotations

import argparse
import os
import re
import sys
import xml.etree.ElementTree as ET

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from bake.shared import exit_rule, keys, map_seed  # noqa: E402
from bake.shared.map_seed import Exit, Room, Seed, SeedError  # noqa: E402

KNOWN_ROOM_ATTRS = ("id", "server_id", "name", "fingerprint")
MMAPPER_SEEDS_SOURCE = os.path.join("src", "map", "World-BaseMap.cpp")


def _text(el):
    if len(el):
        raise SeedError("<%s> holds elements" % el.tag)
    return el.text or ""


def _xyz(el, where):
    extra = set(el.attrib) - {"x", "y", "z"}
    if extra:
        raise SeedError("%s: <%s> attributes %s" % (where, el.tag, sorted(extra)))
    return "%d %d %d" % (int(el.get("x")), int(el.get("y")), int(el.get("z")))


def read_export(path):
    info, rooms, markers = [], [], []
    for _, el in ET.iterparse(path, events=("start", "end")):
        if _ == "start":
            if el.tag == "map":
                info = [("type", el.get("type") or ""), ("version", el.get("version") or "")]
            continue
        if el.tag == "room":
            rooms.append(_room(el))
            el.clear()
        elif el.tag == "marker":
            markers.append(_marker(el))
            el.clear()
        elif el.tag == "position" and info:
            info.append(("position", _xyz(el, "position")))
    if not info or info[0][1] not in ("mmapper2xml", ""):
        raise SeedError("%s: not an mmapper2xml map" % path)
    info[0] = ("type", "mmapper2xml")
    return Seed(info, rooms, markers)


def _room(el):
    rid = el.get("id")
    where = "room %s" % rid
    extra = [k for k in el.attrib if k not in KNOWN_ROOM_ATTRS]
    if extra:
        raise SeedError("%s: attributes %s" % (where, extra))
    items = [("id", str(int(rid)))]
    for k in ("name", "fingerprint"):
        if k in el.attrib:
            items.append((k, el.get(k)))
    for c in el:
        if c.tag == "coord":
            items.append(("coord", _xyz(c, where)))
        elif c.tag == "exit":
            extra = set(c.attrib) - {"dir", "doorname"}
            if extra:
                raise SeedError("%s: exit attributes %s" % (where, sorted(extra)))
            sub = [("doorname", c.get("doorname"))] if "doorname" in c.attrib else []
            for x in c:
                if x.tag not in ("to", "exitflag", "doorflag") + map_seed.SEED_EXIT_TAGS or x.attrib:
                    raise SeedError("%s: exit child <%s>" % (where, x.tag))
                sub.append((x.tag, _text(x)))
            items.append(("exit", Exit(c.get("dir") or "", sub)))
        else:
            if c.attrib:
                raise SeedError("%s: <%s> attributes" % (where, c.tag))
            items.append((c.tag, _text(c)))
    room = Room(map_seed.room_key(int(rid), el.get("server_id") or ""), items)
    map_seed._check_room(room, where)
    return room


def _marker(el):
    extra = set(el.attrib) - set(map_seed.MARKER_ATTRS)
    if extra:
        raise SeedError("marker attributes %s" % sorted(extra))
    items = [(k, el.get(k)) for k in map_seed.MARKER_ATTRS if k in el.attrib]
    for c in el:
        if c.tag in ("pos1", "pos2"):
            items.append((c.tag, _xyz(c, "marker")))
        elif c.tag == "text":
            items.append(("text", _text(c)))
        else:
            raise SeedError("marker child <%s>" % c.tag)
    return items


def mmapper_source():
    from bake.shared import paths
    return os.path.join(paths.sibling_checkout("MMapper"), MMAPPER_SEEDS_SOURCE)


def mmapper_seeds(path=None):
    path = path or mmapper_source()
    with open(path, encoding="utf-8") as handle:
        text = handle.read()
    block = re.search(r"seeds\s*=\s*\{(.*?)\};", text, re.S)
    if block is None:
        raise SeedError("%s: no seeds = { ... } list" % path)
    found = re.findall(r"ServerRoomId\{(\d+)\}", block.group(1))
    if not found:
        raise SeedError("%s: the seeds list names no room" % path)
    return [keys.room_key(None, n) for n in found]


def missing_seeds(seed, seeds):
    have = set(seed.by_key())
    return [key for key in seeds if key not in have]


def _walk(reference, start, have):
    by_id = reference.by_id()
    todo, found = [start.id], []
    while todo:
        rid = todo.pop(0)
        if rid in found:
            continue
        found.append(rid)
        for ex in by_id[rid].exits:
            if "HIDDEN" in ex.door_flags or exit_rule.unlisted(ex.flags):
                continue
            for to in exit_rule.targets(ex.flags, ex.to):
                target = by_id.get(int(to))
                if target is not None and target.key not in have:
                    todo.append(target.id)
    return [by_id[rid] for rid in found]


def _offset(reference, ours, start):
    held = ours.by_key()
    sx, sy, sz = start.coord()
    best = None
    for r in reference.rooms:
        mine = held.get(r.key)
        if mine is None or r.coord() is None or mine.coord() is None:
            continue
        x, y, z = r.coord()
        d = (abs(z - sz), abs(x - sx) + abs(y - sy), r.id)
        if best is None or d < best[0]:
            best = (d, tuple(a - b for a, b in zip(mine.coord(), r.coord())))
    if best is None:
        raise SeedError("the reference map shares no placed room with the seed")
    return best[1]


def add_seed_rooms(ours, reference, seeds):
    wanted = missing_seeds(ours, seeds)
    if not wanted:
        return ours, []
    have = set(ours.by_key())
    ref_keys = reference.by_key()
    absent = [key for key in wanted if key not in ref_keys]
    if absent:
        raise SeedError("MMapper's seed rooms %s are in neither the seed nor the reference map" % ", ".join(absent))
    groups = []
    for key in wanted:
        if key in have:
            continue
        group = _walk(reference, ref_keys[key], have)
        groups.append((ref_keys[key], group))
        have.update(r.key for r in group)
    next_id = max(r.id for r in ours.rooms) + 1
    new_id = {}
    for _, group in groups:
        for r in group:
            new_id[r.id] = next_id
            next_id += 1
    ours_id = {r.key: r.id for r in ours.rooms}
    ref_by_id = reference.by_id()
    taken = {r.coord(): r.key for r in ours.rooms if r.coord() is not None}
    added = []
    for start, group in groups:
        shift = _free_shift(group, _offset(reference, ours, start), taken)
        for r in group:
            items = []
            for tag, value in r.items:
                if tag == "id":
                    value = str(new_id[r.id])
                elif tag == "coord":
                    place = tuple(a + b for a, b in zip(r.coord(), shift))
                    taken[place] = r.key
                    value = "%d %d %d" % place
                elif tag == "exit":
                    value = Exit(value.dir, [(t, _target(v, r, ref_by_id, new_id, ours_id) if t == "to" else v)
                                             for t, v in value.items])
                items.append((tag, value))
            room = Room(r.key if r.server else map_seed.room_key(new_id[r.id], ""), items)
            map_seed._check_room(room, room.key)
            added.append(room)
    return Seed(ours.info, ours.rooms + added, ours.markers), added


FREE_SHIFT_REACH = 64


def _free_shift(group, shift, taken):
    places = [r.coord() for r in group if r.coord() is not None]
    steps = sorted(((dx, dy) for dx in range(-FREE_SHIFT_REACH, FREE_SHIFT_REACH + 1)
                    for dy in range(-FREE_SHIFT_REACH, FREE_SHIFT_REACH + 1)),
                   key=lambda d: (abs(d[0]) + abs(d[1]), d))
    for dx, dy in steps:
        moved = (shift[0] + dx, shift[1] + dy, shift[2])
        if not any(tuple(a + b for a, b in zip(p, moved)) in taken for p in places):
            return moved
    raise SeedError("%s: no free place within %d rooms of where the reference puts it" % (group[0].key, FREE_SHIFT_REACH))


def _target(to, room, ref_by_id, new_id, ours_id):
    if int(to) in new_id:
        return str(new_id[int(to)])
    target = ref_by_id.get(int(to))
    if target is not None and target.key in ours_id:
        return str(ours_id[target.key])
    raise SeedError("%s: an exit to the reference room %s, which neither map holds" % (room.key, to))


def _groups(room):
    out = {"key": [room.key]}
    for tag, value in room.items:
        group = ("exit", value.dir) if tag == "exit" else tag
        out.setdefault(group, []).append((tag, value))
    return out


def _three(b, o, t):
    if o == t:
        return o, False
    if o == b:
        return t, False
    if t == b:
        return o, False
    return o, True


def merge_room(b, o, t, conflicts, where):
    gb, go, gt = (_groups(r) if r is not None else {} for r in (b, o, t))
    order = list(go)
    for n, g in enumerate(gt):
        if g not in order:
            before = [x for x in list(gt)[:n] if x in order]
            order.insert(order.index(before[-1]) + 1 if before else len(order), g)
    merged = {}
    for g in order:
        value, clash = _three(gb.get(g), go.get(g), gt.get(g))
        if clash:
            conflicts.append("%s %s: ours %r, MMapper's %r (base %r): ours kept" % (where, _name(g), go.get(g), gt.get(g), gb.get(g)))
        if value is not None:
            merged[g] = value
    key = merged.pop("key")[0]
    return Room(key, [item for items in merged.values() for item in items])


def _name(g):
    return "exit %s" % g[1] if isinstance(g, tuple) else g


def merge(base, ours, theirs):
    conflicts = []
    b, o, t = base.by_id(), ours.by_id(), theirs.by_id()
    rooms = []
    counts = {"taken": 0, "kept ours": 0, "added": 0, "removed": 0, "conflicts": 0}
    for rid in sorted(set(b) | set(o) | set(t)):
        rb, ro, rt = b.get(rid), o.get(rid), t.get(rid)
        where = "room %s (id %d)" % ((ro or rt or rb).key, rid)
        if ro is None and rt is None:
            continue
        if ro is None:
            if rb is None:
                rooms.append(rt)
                counts["added"] += 1
            elif rt != rb:
                conflicts.append("%s: removed in the seed, changed by MMapper: stays removed" % where)
            continue
        if rt is None:
            if rb is None:
                rooms.append(ro)
            elif ro == rb:
                counts["removed"] += 1
            else:
                conflicts.append("%s: removed by MMapper, edited in the seed: ours kept" % where)
                rooms.append(ro)
            continue
        n = len(conflicts)
        room = merge_room(rb, ro, rt, conflicts, where)
        if room != ro:
            counts["taken"] += 1
        elif ro != rt and len(conflicts) == n:
            counts["kept ours"] += 1
        rooms.append(room)
    markers, clash = _three(base.markers, ours.markers, theirs.markers)
    if clash:
        conflicts.append("markers: changed in the seed and by MMapper: ours kept")
    info = {}
    for tag in ("type", "version", "position"):
        value, clash = _three(base.info_value(tag, None), ours.info_value(tag, None), theirs.info_value(tag, None))
        if clash:
            conflicts.append("map %s: ours kept" % tag)
        if value is not None:
            info[tag] = value
    counts["conflicts"] = len(conflicts)
    return Seed(list(info.items()), rooms, markers), conflicts, counts


def store_rel(path, folder):
    """The base line of a seed in `folder`: the export's path in the store; a seed of the project refuses an export outside it."""
    from bake.shared import paths
    from bake.shared.common import PROJECT
    store = os.path.realpath(paths.store_repo())
    real = os.path.realpath(path)
    if real.startswith(store + os.sep):
        return os.path.relpath(real, store)
    if os.path.realpath(folder).startswith(os.path.realpath(PROJECT) + os.sep):
        raise SeedError("the export %s is not in the store (%s): a seed of the project names its base by its store path" % (path, store))
    return real


def base_path(seed):
    from bake.shared import paths
    rel = seed.info_value("base", "")
    return os.path.join(paths.store_repo(), rel) if rel else rel


def run(export, folder, base=None, dry_run=False, say=print, seeds=(), reference=None):
    if export is None:
        merged, conflicts, counts = map_seed.read(folder), [], {}
    elif map_seed.is_seed(folder):
        theirs = read_export(export)
        ours = map_seed.read(folder)
        base = base or base_path(ours)
        if not base or not os.path.isfile(base):
            raise SeedError("the base export %r is not there: name it with --base" % base)
        merged, conflicts, counts = merge(read_export(base), ours, theirs)
    else:
        theirs = read_export(export)
        merged, conflicts, counts = theirs, [], {"added": len(theirs.rooms)}
    lacking = missing_seeds(merged, seeds)
    if lacking and reference is None:
        raise SeedError("MMapper's seed rooms %s are not in the map: name a map that holds them with --reference"
                        % ", ".join(lacking))
    if lacking:
        merged, added = add_seed_rooms(merged, read_export(reference), seeds)
        counts["seed rooms added"] = len(added)
    if export is not None:
        merged.info = [(t, v) for t, v in merged.info if t != "base"] + [("base", store_rel(export, folder))]
    for line in conflicts:
        say("CONFLICT " + line)
    say("map_import: " + ", ".join("%s %d" % kv for kv in counts.items()))
    if dry_run:
        return conflicts, counts, []
    changed = map_seed.write(folder, merged)
    say("map_import: %d files changed in %s" % (len(changed), folder))
    return conflicts, counts, changed


def fresh_seed(export, folder=None):
    import shutil
    folder = folder or (export[:-4] if export.endswith(".xml") else export) + ".seed"
    if os.path.isdir(folder):
        shutil.rmtree(folder)
    run(export, folder, say=lambda *_: None)
    return folder


def main(argv=None):
    from bake.shared import paths
    ap = argparse.ArgumentParser(description="Import an MMapper XML export into the map seed (docs/current/map-seed.md)")
    ap.add_argument("export", nargs="?", default=None, help="none: only add MMapper's seed rooms the seed lacks")
    ap.add_argument("--seed", default=paths.seed_dir())
    ap.add_argument("--base", default=None)
    ap.add_argument("--report", default=None, help="write the conflicts here too")
    ap.add_argument("--dry-run", action="store_true")
    ap.add_argument("--mmapper", default=None, help="MMapper's World-BaseMap.cpp, the seed rooms (default: the MMapper checkout beside)")
    ap.add_argument("--reference", default=None, help="an MMapper XML map holding the seed rooms the export lacks (MUME's arda map)")
    a = ap.parse_args(argv)
    conflicts, _, changed = run(a.export, a.seed, a.base, a.dry_run, seeds=mmapper_seeds(a.mmapper), reference=a.reference)
    if changed and a.seed == paths.seed_dir():
        # A map edit makes the stored room readings of the changed rooms out of date: say so now, not at the next bake.
        from bake.inputs import room_reading
        print(room_reading.stale_summary(a.seed))
    if a.report:
        with open(a.report, "w", encoding="utf-8") as handle:
            handle.write("".join(line + "\n" for line in conflicts))
    return 3 if conflicts else 0


if __name__ == "__main__":
    sys.exit(main())
