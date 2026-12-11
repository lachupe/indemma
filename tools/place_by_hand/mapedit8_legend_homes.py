#!/usr/bin/env python3
"""Writes tools/place_by_hand/mapedit8_legend_homes.json: Rivendell's legend homes (the user, 2026-10-18), each a space drawn as a
legend home -- a door in the entering room's side and nothing else on the map.

The user's rule, verbatim: "I actually always give the entrance room as legendhome. If there are rooms deeper, they are legendhome.
Sometimes as in greys case there may be a oneway out". A home is the room the user named and every room reached from it without going
back through the room that leads in or out into a room of the world (a room with an area, or one the user calls an ordinary room: the
residency street 101336-101335, the Entrance Hall 97059). The street: "this whole line from 101336 to 101335 is legendhomes resedewncy
area all exits w n s etc there are legendhomes": every way off it that does not run along it nor into a room with an area.

    python3 tools/place_by_hand/mapedit8_legend_homes.py MAP.xml      # then tools/place_by_hand.py apply the .json
"""
import json
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))  # the project, for the package bake
from bake.shared import mapxml  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
# How a legend home is drawn (the kind's one switch): its own display kind.
LEGEND = {"display": "legendhome", "family": "legend"}
TREES = ["113456", "113466", "113467", "113479", "113480", "113481", "113482", "113483", "113484", "113485", "113486", "113488", "113489", "113497", "113498", "113499", "113500", "113501", "113502", "113503"]  # "All up from 113466 and all up 113456 are trail and all doors are legendhomes": the two trees' branches
LEDGE = ["111186", "111187", "111188", "111189"]  # "111186 all rooms to the east legendhomes": the ledge walk east of it, its side rooms homes
STREET = ["101336", "101329", "101330", "101331", "101332", "101333", "101334", "101335"]
ORDINARY = set(STREET) | {"97059", "8020", "104156", "113458", "111185"} | set(LEDGE) | set(TREES)  # 8020 Vineyards: the fields, no area
# (first room, the user's words); the room leading in is found from the map.
W1 = '"109998 legendhome 110065 legendhome 115659 legendhome 95142, 18151, 18150, 119852, 119837, 97482, 95139 97483, 98947, 97484 and rooms behind all legendhome 17943, 97487 and all rooms behind legendhomes 97481, 97480 legendhomes 8074 legendhome 8072 and eastr i think also legendhome"'
W2 = '"110125, 110126 legendhome / 105083 legendhome / 105142, 105143, 119838 119839 legendhome"; "110124 104157 legendhoimes"; "116487 legendhome"; "113474, legendhoime"'
W3 = '"111186 all rooms to the east legendhomes"'
W4 = '"All up from 113466 and all up 113456 are trail and all doors are legendhomes, can mark the whole branch as such"'
NAMED = [
    ("95771", '"All west south etc from 95771 -> instance, instance squashed into 7990. 7990 itself moved 1s of 8013"'),
    ("97061", '"97059 1n and 1s legendhome."'), ("97060", '"97059 1n and 1s legendhome."'),
    ("96867", '"96867 instance, 96846 and d w also instance"; "95149 and 96867 legendhomes"'),
    ("96846", '"96867 instance, 96846 and d w also instance"'),
    ("115011", '"115011 - instance. Lets actually separate instances and make a special case for legendhome ..."'),
    ("97460", '"97460 legendhome"'), ("115387", '"115387 legenhome, 99000 legendhome"'), ("99000", '"115387 legenhome, 99000 legendhome"'),
    ("95144", '"95144 legendhome"'), ("8022", '"8022 legendhome"'), ("119836", '"119836 legendhome"'),
    ("119443", '"119443 legend home, This and eastern room"'), ("17892", '"17892 and 2 west legendhome"'),
    ("95149", '"95149 and 96867 legendhomes"'), ("103420", '"103420 legendhome"'), ("103423", '"103423 legendhome"'),
    ("105144", '"and this one too 105144"'), ("103417", '"103417 legendhome"'),
    ("109998", W1),
    ("110065", W1),
    ("115659", W1),
    ("95142", W1),
    ("18151", W1),
    ("18150", W1),
    ("119852", W1),
    ("119837", W1),
    ("97482", W1),
    ("95139", W1),
    ("97483", W1),
    ("98947", W1),
    ("97484", W1),
    ("17943", W1),
    ("97487", W1),
    ("97481", W1),
    ("97480", W1),
    ("8072", W1),
    ("110125", W2),
    ("105083", W2),
    ("105142", W2),
    ("105143", W2),
    ("119838", W2),
    ("110124", W2),
    ("104157", W2),
    ("116487", W2),
    ("113474", W2),
    ("113475", W3),
    ("113477", W3),
    ("113476", W3),
    ("114374", W3),
    ("113411", W3),
    ("116577", W4),
    ("116490", W4),
    ("119745", W4),
    ("116489", W4),
    ("116491", W4),
    ("114377", W4),
    ("113525", W4),
    ("116488", W4),
    ("119842", W4),
    ("115200", W4),
    ("116467", W4),
    ("119743", W4),
    ("120181", W4),
    ("116465", W4),
    ("120180", W4),
    ("119744", W4),
    ("119840", W4)]
STREET_WORDS = '"this whole line from 101336 to 101335 is legendhomes resedewncy area all exits w n s etc there are legendhomes"'
RULE = '"I actually always give the entrance room as legendhome. If there are rooms deeper, they are legendhome. Sometimes as in greys case there may be a oneway out"'
ENTRANCE_ROOM = {"17892": "8015", "98947": "8048", "17943": "8047", "8072": "8073"}
# The rules' spaces that held these homes' rooms (and the rooms round them), turned down: each home is a space of its own.
REJECT = ["house:mume:11570877", "house:mume:72436", "house:mume:1647928", "house:mume:1457434", "house:mume:14818248",
          "house:mume:437789", "cave:mume:437789", "cave:mume:8229673", "house:mume:1799422", "house:map:103423",
          "stack:map:103418", "stack:map:111189", "stack:map:119840"]  # 17892 Stairwell is reached down from 8015 (its up)


def load(path):
    rooms = {}
    for r in mapxml.rooms_of(path):
        rooms[r.id] = {"name": r.name, "area": r.area, "exits": [(e.dir, list(e.to)) for e in r.exits]}
    return rooms


def main(map_path):
    R = load(map_path)
    def exits(i):
        return [(d, j) for d, t in R[i]["exits"] for j in t if j in R and j != i]
    def leads_in(first):
        if first in ENTRANCE_ROOM:
            return ENTRANCE_ROOM[first]
        return next(i for d, i in exits(first) if world(i) and any(j == first for _, j in exits(i)))
    def world(i):
        return bool(R[i]["area"]) or i in ORDINARY
    homes = [(f, leads_in(f), w) for f, w in NAMED]
    named = {f for f, _ in NAMED}
    for s in STREET:
        for d, j in exits(s):
            if j in STREET or R[j]["area"] or j in named or j in ORDINARY:
                continue
            homes.append((j, s, STREET_WORDS))
    spaces = {}
    table = []
    for first, door, words in homes:
        side = next(d for d, j in exits(door) if j == first)
        rooms, seen, todo, outs = [first], {first, door}, [first], []
        while todo:
            i = todo.pop()
            for d, j in exits(i):
                if j in seen:
                    continue
                if world(j) and not (first == "17892" and j in ("17893", "17894")):
                    outs.append("%s %s to %s" % (i, d, j))
                    continue
                seen.add(j)
                rooms.append(j)
                todo.append(j)
        entry = dict(LEGEND)
        entry.update({"name": R[first]["name"], "rooms": ["map:" + r for r in rooms],
                      "anchor": {"room": "map:" + door, "side": side, "to": "map:" + first},
                      "evidence": "%s (%s) a legend home: %s, entered from %s (%s) by its %s way, drawn only as a door there; the user, 2026-10-18: %s; the rule: %s%s" % (
                          R[first]["name"], first, ", ".join("%s %s" % (r, R[r]["name"]) for r in rooms[1:]) or "one room",
                          R[door]["name"], door, side, words, RULE, ("; its way out: " + "; ".join(outs)) if outs else "")})
        spaces["legend:hand:%s" % first] = entry
        big = " LARGE (%d rooms: check)" % len(rooms) if len(rooms) > 4 else ""
        table.append("| %s | %s | %s | %s %s | %s |" % (first, R[first]["name"], " ".join(rooms), door, side, ("; ".join(outs) or "-") + big))
    for id in REJECT:
        spaces[id] = {"state": "rejected", "evidence": "the rules' space of Rivendell's legend homes turned down: each home is its own legend home (legend:hand:<first room>), the rooms round them rooms of Rivendell (the user, 2026-10-18: %s)" % RULE}
    # The displaced patch east of Rivendell along the Bruinen keeps its other rooms; the homes off its ledge leave it.
    spaces["patch:mume:14392795"] = {"remove": ["map:114374", "map:114375", "map:113411"], "evidence": "the legend homes off the ledge east of 111186 (Mangkubumi's Garden 114374 with Thiwzan's Study 114375, Budach's Treehouse 113411) out of this place, homes of their own (the user, 2026-10-18: %s)" % W3}
    spec = {"name": "mapedit8-legend-homes", "who": "the user, 2026-10-18 (Rivendell's legend homes)", "queries": [], "rooms": [],
            "spaces": spaces, "watch": sorted({int(h[1]) for h in homes})}
    with open(os.path.join(HERE, "mapedit8_legend_homes.json"), "w") as out:
        json.dump(spec, out, indent="\t", ensure_ascii=False)
        out.write("\n")
    print("| first | name | rooms | door (room side) | way out |\n|---|---|---|---|---|")
    print("\n".join(table))


if __name__ == "__main__":
    sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
    from bake.shared import paths as store_paths
    main(sys.argv[1] if len(sys.argv) > 1 else os.path.join(store_paths.beside_checkout(), "adra.xml"))
