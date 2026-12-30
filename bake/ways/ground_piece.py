"""Which piece draws a ground way (GroundWays.choose): the hand's kind, then the door's own name (a path: the ledge cut up a face), the words of the pair (ladder,
ledge), then the profile:
a face climbed by a ladder or a ledge (a face taller than a ladder climbs, ladder_most(), always a ledge: the switchback cut up it), a slope
walked as a path or steps; an arrow where no piece can be drawn off the land."""
from __future__ import annotations

from bake.room_rules.room_facts import words as room_words
from bake.shared import grid, way_shape as ws
from bake.ways import ground_faces as gf

HAND_PIECES = {"stairs": "steps", "winding": "steps", "slope": "path", "climb": "ladder", "ladder": "ladder", "rope": "rope",
               "rope_ladder": "rope", "trapdoor": "ladder", "ledge": "ledge"}
SHEER_GRADE = 2.4


def stair_most():
    return grid.LEVEL_HEIGHT * ws.number("stair_most_storeys")


def ladder_most():
    return grid.LEVEL_HEIGHT * ws.number("ladder_most_storeys")


def tallest_face(section, faces):
    return max((abs(section[int(last)][1] - section[int(first)][1]) for first, last in faces), default=0.0)


def _said(key, text):
    return bool(text) and room_words.rx(key).search(text) is not None


def _with_faces(way, face):
    way["face"] = face
    faces = gf.faces_of(way["profile"])
    way["faces"] = faces if faces else [face]


def choose(way, hand, said="", wide=True, path=False):
    rise, run = float(way["rise"]), float(way["run"])
    way["chosen_by"] = "profile"
    if hand == "ledge":
        faced = gf.face_of(way["profile"], False) if way["land"] and run >= gf.SAMPLE else []
        if faced:
            way["chosen_by"] = "hand"
            _with_faces(way, faced)
            return "ledge"
        hand = ""
    if hand in HAND_PIECES:
        way["chosen_by"] = "hand"
        chosen = HAND_PIECES[hand]
        if chosen == "ladder":
            _with_faces(way, gf.face_of(way["profile"], True))
        return chosen
    if run < gf.SAMPLE:
        return "arrow" if abs(rise) > gf.FLAT else "path"
    section = way["profile"]
    ladder_said = not path and _said("ground_ways.LADDER_WORDS", said)
    ledge_said = path or (not ladder_said and _said("ground_ways.LEDGE_WORDS", said))
    if not way["land"]:
        if abs(rise) <= gf.FLAT:
            return "path"
        step = gf.face_of(section, False)
        if ladder_said and abs(rise) >= gf.CLIMB_RISE_LEAST and step:
            way["chosen_by"] = "words"
            way["face"] = step
            way["faces"] = [step]
            return "ladder"
        if abs(rise) <= stair_most():
            return "steps"
        return "arrow"
    face = gf.face_of(section, False)
    if face:
        _with_faces(way, face)
        if ladder_said:
            way["chosen_by"] = "words"
            return "ladder"
        if ledge_said:
            way["chosen_by"] = "words"
            return "ledge"
        if wide and tallest_face(section, way["faces"]) > ladder_most():
            return "ledge"
        sheer = False
        for one in way["faces"]:
            first, last = int(one[0]), int(one[1])
            for i in range(first, last):
                sheer = sheer or abs(section[i + 1][1] - section[i][1]) / gf.SAMPLE > SHEER_GRADE * 1.5
            grade = abs(section[last][1] - section[first][1]) / max((last - first) * gf.SAMPLE, gf.SAMPLE)
            sheer = sheer or grade > SHEER_GRADE
        return "ladder" if sheer or not wide else "ledge"
    steepest = abs(rise) / max(run, 0.001)
    window = max(int(round(2.0 / gf.SAMPLE)), 1)
    for i in range(len(section) - window):
        steepest = max(steepest, abs(section[i + window][1] - section[i][1]) / (window * gf.SAMPLE))
    return "path" if steepest <= ws.number("path_grade") else "steps"
