#!/usr/bin/env python3
from __future__ import annotations

import argparse
import os
import sys
import xml.etree.ElementTree as ET

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from bake.shared import map_seed  # noqa: E402
from bake.shared.map_seed import Exit, Room, Seed, SeedError  # noqa: E402

KNOWN_ROOM_ATTRS = ("id", "server_id", "name", "fingerprint")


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


def run(export, folder, base=None, dry_run=False, say=print):
    theirs = read_export(export)
    if map_seed.is_seed(folder):
        ours = map_seed.read(folder)
        base = base or base_path(ours)
        if not base or not os.path.isfile(base):
            raise SeedError("the base export %r is not there: name it with --base" % base)
        merged, conflicts, counts = merge(read_export(base), ours, theirs)
    else:
        merged, conflicts, counts = theirs, [], {"added": len(theirs.rooms)}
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
    ap.add_argument("export")
    ap.add_argument("--seed", default=paths.seed_dir())
    ap.add_argument("--base", default=None)
    ap.add_argument("--report", default=None, help="write the conflicts here too")
    ap.add_argument("--dry-run", action="store_true")
    a = ap.parse_args(argv)
    conflicts, _, _ = run(a.export, a.seed, a.base, a.dry_run)
    if a.report:
        with open(a.report, "w", encoding="utf-8") as handle:
            handle.write("".join(line + "\n" for line in conflicts))
    return 3 if conflicts else 0


if __name__ == "__main__":
    sys.exit(main())
