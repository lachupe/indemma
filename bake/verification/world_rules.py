"""The rules of the other files a bake ships (edges, sides, spaces, frames, receipts, the shell), on plain data: each answers the lines of
its faults, [] on a correct world."""
from __future__ import annotations

import math

import numpy as np

from bake.edges import checks as edge_checks
from bake.edges import portals as portal_rules
from bake.edges import records
from bake.inputs import hand_receipts
from bake.planes import mouth_choice
from bake.planes.room_planes import WALK_CAP
from bake.shared import crossing_words, exit_rule, side_key, vocab
from bake.side_pieces import frame_land
from bake.side_plan import side_record

DECIDED = ("closed", "void", "opening", "drawn")
WALKED = ("north", "east", "south", "west")
OPPOSITE = vocab.opposite(4)
FLOOR_SLACK = 0.1
OUTWARD = {"west": (-1, 0), "north": (0, 1), "east": (1, 0), "south": (0, -1)}


def faces_of(edge):
    out = [("a", "%s:%s" % (edge["a"], edge["dir_a"]))]
    return out + [("b", "%s:%s" % (edge["b"], edge.get("dir_b") or OPPOSITE[edge["dir_a"]]))] if edge.get("b") else out


def edge_faults(table, rooms):
    """The edge step's own refusals (bake/edges/checks.py) over the table as shipped, whose rows leave their defaults out, and its counts."""
    default = records.new_edge()
    out = edge_checks.problems([{**default, **edge} for edge in table["edges"]], rooms)
    if sum(table["counts"].values()) != len(table["edges"]):
        out.append("counts of %d edges, %d rows" % (sum(table["counts"].values()), len(table["edges"])))
    return out


def off_model_faults(edges):
    """A way on a side into a place whose entrance model is off that is still drawn as that place's way in."""
    return [edge["key"] for edge in edges if edge.get("dir_a") in WALKED and portal_rules.unmodelled(edge)
            and (edge["kind"] == "drawn" or edge.get("way_kind") == "portal" or edge.get("passage") == "into-space")]


def secret_door_faults(edges, doors):
    """A face whose door look is secret where the edge says it is not, or the other way."""
    out = []
    for edge in edges:
        hidden = edge.get("discovery") or {}
        if not edge.get("b") or not edge.get("door") or edge.get("dir_a") not in WALKED or "secret_a" not in hidden:
            continue
        out += [face for k, face in faces_of(edge) if face in doors and bool(doors[face].get("secret")) != bool(hidden["secret_" + k])]
    return out


def open_hidden_faults(key, records):
    """[`key`] where a record of the edge is flagged hidden by the map and is no secret."""
    return [key] if any(hidden.get("hidden") and not hidden.get("secret") for hidden in (edge.get("discovery") or {} for edge in records)) else []


def secret_piece_faults(key, records, doors):
    """secret_door_faults() of an edge's `records` by the store's pieces: `key` the edge's own ("face|face" by room key), `doors` {face by room key: door}."""
    out = []
    for edge in records:
        named = {face: doors[own] for (_side, face), own in zip(faces_of(edge), key.split("|"), strict=False) if own in doors}
        out += secret_door_faults([edge], named)
    return out


def second_piece_faults(edges):
    """A way up or down into a place from a room where the place already stands a piece, that is not that piece's own door."""
    def entered(edge):
        portal = edge["portal"]
        return edge["a"] if portal.get("face", "a") == "a" else edge.get("b", ""), portal.get("space", "")
    into = [edge for edge in edges if edge.get("portal")]
    stood = {entered(edge) for edge in into if edge.get("dir_a") in WALKED and edge["portal"].get("look") == "model"}
    return [edge["key"] for edge in into if edge.get("passage") == "vertical" and entered(edge) in stood and not edge["portal"].get("in_piece")]


def face_word_faults(rooms):
    """A room whose `faces` word is not triples of a side, a family's letter and a variant digit."""
    letters = set(side_record.FAMILY_LETTER.values())
    return [room for room, row in rooms.items() if len(row.get("faces", "")) % 3 or any(
        side not in side_record.SIDE_ORDER or letter not in letters or not digit.isdigit()
        for side, letter, digit in zip(*(row.get("faces", "")[at::3] for at in range(3)), strict=True))]


def letter_faults(rooms, map_rooms):
    """A side whose final letter breaks the exits rule: no walked exit over a cliff or climb letter, a climb exit on the climb letter only."""
    terrain_of, out = {room.id: room.terrain for room in map_rooms}, []
    shut = (side_record.CLIFF_LETTER, side_record.CLIMB_LETTER)
    for room in map_rooms:
        row = rooms.get(room.id)
        if row is None or len(row.get("sides") or "") != len(side_record.SIDE_ORDER):
            continue
        exits = [(e.dir, list(e.to), list(e.flags), list(e.doorflags)) for e in room.exits]
        for side in side_record.SIDE_ORDER:
            kind, letter = side_record.exit_kind(exits, side, terrain_of), side_record.letter(row, side)
            if (kind in ("walk", "easy") and letter in shut) or (letter == side_record.CLIMB_LETTER) != (kind == "climb"):
                out.append("%s %s: %s exit on a side %s" % (room.id, side, kind or "no", letter))
    return out


def way_in_faults(floors, land_rooms, map_rooms):
    """A walked way between a room of the world and a land room of a miniature that steps more than a walk's cap."""
    out = []
    for room in map_rooms:
        if room.id not in floors:
            continue
        for e in room.exits:
            if e.dir not in WALKED or not exit_rule.is_exit(e.flags) or "CLIMB" in e.flags:
                continue
            for to in e.to:
                if (room.id in land_rooms) != (to in land_rooms) and to in floors and abs(floors[room.id] - floors[to]) > WALK_CAP + FLOOR_SLACK:
                    out.append("%s %s -> %s: %.2f" % (room.id, e.dir, to, abs(floors[room.id] - floors[to])))
    return out


def footprint_faults(report, spaces):
    """A world footprint with no level, or whose level heights.json does not hold with the spaces it meets."""
    if not report or not spaces:
        return ["the bake made no footprint levels"]
    out = ["%s: no level" % space for space in report["unlevelled"]]
    out += ["%s: in one of the two files" % space for space in sorted(set(report["by"]) ^ set(spaces))]
    return out + ["%s: no list of what it meets" % space for space, row in spaces.items() if not isinstance(row.get("meets"), list)]


def frame_water_faults(head, lands, frames):
    """The frames whose water breaks the river rules (frame_land.water_faults())."""
    if int(head.get("water_rules", 0)) < frame_land.WATER_RULES:
        return ["frame_land.bin of water rules %s, not %d" % (head.get("water_rules"), frame_land.WATER_RULES)]
    out = []
    for frame, land in sorted(lands.items()):
        faults = {k: v for k, v in frame_land.water_faults(land, frames[frame]["rooms"]).items() if v} if frame in frames else {}
        if faults:
            out.append("%s: %s" % (frame, faults))
    return out


def tells_of_water(name, text, bridge=False):
    said = crossing_words.over_water_sentences(text) if bridge or crossing_words.on_a_bridge(name) else []
    return said[0] if said else ""


def dry_bridges(map_rooms, facts, lands, frames):
    placed = {rid: (frame, row) for frame, table in frames.items() for rid, row in table["rooms"].items()}
    lost, bare = [], []
    for room in map_rooms:
        fact = facts.get(room.id) or {}
        said = tells_of_water(room.name, room.desc, fact.get("bridge"))
        if not said or fact.get("watery") or room.id not in placed:
            continue
        frame, row = placed[room.id]
        told, sheet = "%s %s: %s" % (room.id, room.name, said), fact.get("over_water") or fact.get("water_under")
        if frame not in lands or frame_land.row_field(row, "sky") == frame_land.UNDERGROUND:
            if not sheet:
                bare.append(told)
        elif not (lands[frame].wet_middle(row) or lands[frame].holds_water(fact.get("water_under"))):
            (lost if sheet or crossing_words.crosses_water(room.desc) else bare).append(told)
    return lost, bare


def dry_decks(map_rooms, under):
    said = {room.id: tells_of_water(room.name, room.desc, True) for room in map_rooms if under.get(room.id, "water") != "water"}
    return {rid: words for rid, words in said.items() if words}


def receipt_faults(receipts, asked, whole=()):
    """A receipt with no verdict or no why, a hand line of `asked` {field: {(file, row)}} with none; a field of `whole` holds no other."""
    out, by_field = [], {}
    for entry in receipts:
        by_field.setdefault(entry["field"], set()).add((entry["file"], entry["row"]))
        if entry["verdict"] not in hand_receipts.VERDICTS or (entry["verdict"] != "taken" and not entry["why"]):
            out.append("%s %s: %s with no why" % (entry["field"], entry["row"], entry["verdict"]))
    for field, lines in asked.items():
        got = by_field.get(field, set())
        out += ["%s %s: no receipt" % (field, " ".join(line)) for line in sorted(lines - got)]
        out += ["%s %s: a receipt of no hand line" % (field, " ".join(line)) for line in sorted(got - lines) if field in whole]
    noted = {field for field in by_field if field in hand_receipts.ROOM_FIELD_ANSWERS} - set(hand_receipts.receipt_fields())
    return out + ["%s: noted, though the table does not call it a receipt" % field for field in sorted(noted)]


def one_hidden(edge, doors=None):
    """Whether one face only shows a way's door (bake/side_portals.shared()), hidden from the other alone or hidden from both and covered on one
    (FIX.1508), and that face holds a door of `doors` (FIX.632)."""
    hidden = edge.get("discovery") or {}
    if not edge.get("b") or edge.get("dir_a") not in WALKED or "secret_a" not in hidden:
        return False
    word = "secret_" if bool(hidden["secret_a"]) != bool(hidden.get("secret_b")) else "covered_"
    if bool(hidden.get(word + "a")) == bool(hidden.get(word + "b")):
        return False
    return doors is None or bool(doors.get(dict(faces_of(edge))["b" if hidden.get(word + "a") else "a"]))


def header_rows(header, drawn):
    """The edge keys side_pieces.bin holds a row of; `drawn` the indices its pieces name."""
    return {key for i, key in enumerate(header["edges"]) if i in drawn}.union(*(header.get(name) or () for name in ("land", "city", "interface", "held")))


def unrecorded_faces(edges, rows):
    """The faces of an edge whose side the bake decided that have a row neither of their own nor of their edge in `rows` (header_rows())."""
    return [face for edge in edges if edge.get("kind") in DECIDED and edge.get("dir_a") in WALKED
            for _side, face in faces_of(edge) if face + "|" not in rows and edge["key"] not in rows]


def bare_edges(header, drawn):
    """The edges side_pieces.bin lists that have no piece and that neither the land, a city, its interface nor a named reason holds."""
    held = header_rows(header, drawn)
    return [key for key in header["edges"] if key not in held]


def secret_face_faults(edges, header, held=frozenset(), doors=None):
    """A door hidden from one face only whose pair row does not name its faces, or that has no row at all."""
    entrances, out = header.get("entrances") or {}, []
    for edge in edges:
        if not one_hidden(edge, doors):
            continue
        row, faces = entrances.get(edge["key"]), [face + "|" for _k, face in faces_of(edge)]
        if row is not None:
            if not (isinstance(row, list) and len(row) > 4 and isinstance(row[4], dict) and row[4].get("secret_faces")):
                out.append("%s: a pair row without its faces" % edge["key"])
        elif not any(face in entrances or face in held for face in faces) and edge["key"] not in held:
            out.append("%s: no row" % edge["key"])
    return out


SIDES, WAY_TOLD = ("west", "north", "east", "south"), ("opening", "door", "mouth")


def known_back_ways(edges):
    """The ways a room beside a face shows into its room by itself, (its room, the face's side, the room beside): each secret from neither end that has it."""
    out = set()
    for edge in edges:
        hidden = edge.get("discovery") or {}
        for (name, face), other in zip(faces_of(edge), (edge.get("b"), edge["a"]), strict=False):
            room, _colon, side = face.rpartition(":")
            if other and edge.get("exit_" + name) and not hidden.get("secret_" + name) and side in SIDES:
                out.add((other, OPPOSITE[side], room))
    return out


def wall_facts_secret_faults(edges, facts):
    """The faces of `edges` whose secret the walls of wall_facts.bin (`facts`) tell. A face hidden from its room names no exit and holds no way. A way hidden
    from both its rooms opens, has a door or a mouth, or lacks its wall, only where the edge's own answer for the unfound way says so."""
    columns, seen = facts["columns"], known_back_ways(edges)
    row_of, out = {str(room): at for at, room in enumerate(columns["ids"])}, []
    for edge in edges:
        hidden = edge.get("discovery") or {}
        both = bool(hidden.get("secret_a")) and bool(hidden.get("secret_b"))
        for name, face in faces_of(edge):
            room, _colon, side = face.rpartition(":")
            if not hidden.get("secret_" + name) or side not in SIDES or room not in row_of:
                continue
            row = row_of[room] * len(SIDES)
            if columns["side_at"][row] < 0:
                continue
            told = columns["sides"][columns["side_at"][row + SIDES.index(side)]]
            unfound = [run[word] for run in (edge.get("runs_" + name) or {}).values() for word in ("hidden", "hidden_still") if run.get(word)]
            bare = all(part["kind"] == "none" for at in columns["side_at"][row:row + len(SIDES)] for part in parts_of(columns["sides"][at]))
            house = (edge.get("portal") or {}).get("look") == "model"
            walled = unfound and all((run.get("kind") or "none") != "none" for run in unfound) and not bare and not house
            fault = told["segmented"] and not summed_up(told)
            for part in parts_of(told):
                fault = fault or bool(part["entry"]) or bool(part.get("way"))
                if both and not any((room, side, beside) in seen for beside in part.get("rooms", ())):
                    says = [part, part.get("boundary") or {}]
                    fault = fault or bool(part.get("open")) or any(any(said.get(word) for said in says) and not any(run.get(word) for run in unfound) for word in WAY_TOLD)
                    fault = fault or (bool(walled) and part["kind"] == "none")
            if fault:
                out.append(face)
    return out


def parts_of(told):
    return told["pieces"] if told["segmented"] else [told]


def summed_up(told):
    parts = told["pieces"]
    return told["summary"] in parts and told["opened"] == any(part["opening"] for part in parts) and told["with_door"] == any(part["door"] for part in parts)


def art_window_faults(edges, header, pieces, windows):
    """A window panel on a face whose words fill that wall with art (KitFace's `art`); `windows` the kit files with a window."""
    filled = {tuple(face.rsplit(":", 1)) for edge in edges for name, face in faces_of(edge) if (edge.get("kit_" + name) or {}).get("art")}
    glazed = {i for i, mesh in enumerate(header["meshes"]) if mesh.startswith("kit:") and mesh.split(":")[1] in windows}
    out = []
    for at, key in enumerate(header["edges"]):
        for room, side in filled.intersection(side_key.sides_of(key)):
            east, north = OUTWARD[side]
            rows = pieces[pieces["edge"] == at]
            yaw = rows["yaw"] / 65535.0 * math.tau
            inside = np.sin(yaw) * east - np.cos(yaw) * north > 0.5
            if glazed.intersection(rows["mesh"][inside].tolist()):
                out.append("%s:%s: a window in a wall filled with art" % (room, side))
    return out


def masonry_faults(frames, hand, form):
    """A room the shell draws in another form than its owner's `form(room)` or the hand's; `frames` the shell file's header rows."""
    out = [] if frames else ["no frames"]
    for frame, row in frames.items():
        if "forms" not in row:
            out.append("%s: no forms" % frame)
        out += ["%s %s: drawn %s, the owner %s" % (frame, room, drawn, form(room)) for room, drawn in (row.get("forms") or {}).items()
                if drawn != hand.get(room, form(room))]
    return out


def way_in_word_faults(edges, drawn):
    """A way into a place with no word of what it draws, a word of no list, a `none` without its reason or a reason on a drawn way."""
    out = ["%s: no word" % key for key, _edge, _portal in mouth_choice.ways_in(edges) if key not in drawn]
    for key, row in drawn.items():
        word = row.get("drawn") if isinstance(row, dict) else None
        if word not in mouth_choice.DRAWN:
            out.append("%s: %s" % (key, word or row))
        elif (word == "none") != (row.get("why") in mouth_choice.WHY_NONE):
            out.append("%s: %s because %s" % (key, word, row.get("why")))
    return out


def sheet_spikes(runs, heights, model, width):
    """[(column, row, rise)] of the wet points of the shipped sheet that stand SPIKE_LEAST or more over the water beside them they run into."""
    from bake.water.water_spikes import SPIKE_LEAST
    counts = runs[:, 2]
    starts = np.repeat(np.cumsum(counts) - counts, counts)
    column = np.repeat(runs[:, 1], counts) + np.arange(len(starts)) - starts
    row, reach = np.repeat(runs[:, 0], counts), np.repeat(runs[:, 3], counts)
    wet = reach > 0
    key = row[wet].astype(np.int64) * width + column[wet]
    order = np.argsort(key)
    key, reach, height = key[order], reach[wet][order].astype(np.int64), np.asarray(heights)[wet][order].astype(np.float64)
    found = {}
    for step in (1, width, width + 1, width - 1):
        at = np.minimum(np.searchsorted(key, key + step), len(key) - 1)
        beside = key[at] == key + step
        here, there = np.nonzero(beside)[0], at[beside]
        rise = np.where(model.joined_with(reach[here], reach[there]), height[here] - height[there], 0.0)
        for i in np.nonzero(np.abs(rise) >= SPIKE_LEAST)[0]:
            top = int(key[here[i] if rise[i] > 0 else there[i]])
            found[top] = max(found.get(top, 0.0), abs(float(rise[i])))
    return [(top % width, top // width, rise) for top, rise in sorted(found.items())]
