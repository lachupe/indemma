#!/usr/bin/env python3
"""Writes tools/place_by_hand/mapedit854_rivendell_shift.json: the Last Homely Home moved west (MAPEDIT.855, 856, 859; the user,
2026-11-16). The courtyard block (the Courtyard 8007 and everything east of the gap, the Grand Hallway 111247's storey above it)
moves four cells west and the Entrance column (8037 with the Stairway 8050 over it, the Large Field, the Yard, the Ranger's
Quarters, the Graceful Terrace's row) two, so that Meeting of the Trails 8036 -- 8037 -- 8007 and the Stairway 8050 -- the Grand
Hallway 111247 meet side by side. Read together: 855/856 move the block 2 west onto 8037 (gap 393-394 closed, "this connection is the
most important one"), then 859 at 8037 moves "this room and the block east" 2 more (gap 390-391 to 8036 closed). Where rows meet,
hand placements (fractions of a cell, a longer Path to the Fields) keep each way across one side. The east (Vineyards, Fields, the
river path, the Hall of Swords) stays: "Eastern side may face the consequences".

    python3 tools/place_by_hand/mapedit854_rivendell_shift.py BOX.json   # BOX: geo.gd --json query box 384 -34 404 -14 --frame=space:rivendell-2
"""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
FRAME = "space:rivendell-2"
W855 = '"i think this block of room can and should be moved west by 2 rooms. Eastern side may face the consequences, this conneciton is the most important one" (MAPEDIT.855 at the Grand Hallway 111247; MAPEDIT.856 the same at the Courtyard 8007)'
W859 = '"actually this room and the block east should be moved west by 2 room. Including the upper section" (MAPEDIT.859 at 8037)'
COLUMN = "96845 8037 8040 105212 8050 104122 104123".split()  # two west
BLOCK = ("8039 114373 114372 8010 115621 8007 8006 8014 114395 114396 8004 8038 8005 8013 7992 7991 7990 7989 20660 7988 7987 8030 "
         "8012 8011 8059 8061 8062 8057 8056 8055 111247 8051 8052 8053 8046 8073 18142 18143 18144 18147 103727 115014").split()  # four west
# Hand places where the two shifts meet (centre x, y, storey, size, why).
SPECIAL = {
    "8043": (389.625, -27, -2, [0.25, 1], "the Pet Stand the west quarter of the Large Field's cell (its way east), the cell west of it the Trail 8044"),
    "96836": (390.0, -27, -2, [0.5, 1], "the Large Field the middle half of its cell over the Entrance 8037 (south), the Yard 96845 north, Pet Stand west, Stables east; the cell was the Entrance Hall 97059's, now a legend home (MAPEDIT.858)"),
    "8042": (390.375, -27, -2, [0.25, 1], "the Stables the east quarter of the Large Field's cell (its way west); the cell east is the Courtyard 114373's with the Herbalist"),
    "104131": (390.75, -30, -1, [0.5, 1], "the Bridge Overlook the west half of its cell under the Balcony of the Sunset 104123 (north), the Balcony over the River 18141 east of it in the other half"),
    "18141": (391.25, -30, -1, [0.5, 1], "the Balcony over the River 18141 the east half of the Bridge Overlook's cell (was two cells), its way east on 18142"),
    "18145": (396, -30, -1, None, "the last Balcony over the River four west"),
    "18146": (396, -28.5, -1, [1, 2], "the Balcony of the Sunrise four west, two cells deep: south on 18145, north on 18147"),
    "8045": (396.5, -29, -2, [6, 1], "the Path to the Fields stretched from the Courtyard 8013 (west) to the Fields 8034 (east), which stay: the eastern side takes the gap"),
    "8054": (392, -24, -2, None, "Naril's Chambers: the street (101330-101335) holds its old row, so Naril's three rooms go one row north, 8064 beside the Patio 8062 it climbs to"),
    "8063": (393, -24, -2, None, "Naril's Library one row north with its chambers"),
    "8064": (394, -24, -2, None, "Naril's Entrance one row north, its way up one cell north of the Patio 8062"),
}


def main(box_path):
    box = json.load(open(box_path))
    layer = json.load(open(os.path.join(HERE, "..", "..", "data", "overlays", "layout_hand.json")))["rooms"]
    by = {r["ids"]["map"]: r for r in box["rooms"]}
    rooms = []
    for id, shift, words in [(i, 2, W859) for i in COLUMN] + [(i, 4, W855 + "; " + W859) for i in BLOCK]:
        r = by[id]
        x, y, z = r["at"]
        w, d = r["size"]
        x, y = x + (w - 1) / 2.0, y + (d - 1) / 2.0
        held = layer.get(r["key"], {})  # a hand line's own centre and size (half cells) in this frame, where one stands
        if held.get("local", {}).get("space") == FRAME:
            x, y = held["local"]["at"][0], held["local"]["at"][1]
            w, d = held.get("size", {}).get("cells", [w, d])
        line = {"room": "map:" + id, "frame": FRAME, "at": [x - shift, y, z]}
        if [w, d] != [1, 1]:
            line["size"] = [w, d]
        line["evidence"] = "%s %s %d cells west: the user, 2026-11-16: %s. Undo: drop this line" % (id, r["name"], shift, words)
        rooms.append(line)
    for id, (x, y, z, size, why) in SPECIAL.items():
        line = {"room": "map:" + id, "frame": FRAME, "at": [x, y, z]}
        if size:
            line["size"] = size
        line["evidence"] = "%s %s: %s; the user, 2026-11-16: %s; %s. Undo: drop this line" % (id, by[id]["name"], why, W855, W859)
        rooms.append(line)
    spec = {"name": "mapedit854-rivendell-shift", "who": "the user, 2026-11-16 (MAPEDIT.855, 856, 859: the Last Homely Home west)",
            "rooms": rooms, "spaces": {}, "watch": [8036, 8044, 101330, 101335, 8020, 8034, 8029]}
    with open(os.path.join(HERE, "mapedit854_rivendell_shift.json"), "w") as out:
        json.dump(spec, out, indent=1, ensure_ascii=False)
        out.write("\n")
    print(len(rooms), "lines")


if __name__ == "__main__":
    main(sys.argv[1])
