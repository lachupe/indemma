"""How a ground way's piece looks (GroundWays.look_of): the hand's kind, the pair's words, else a seeded pick by the pair's key among
the looks its climb allows."""
from __future__ import annotations

import math

from bake.room_rules.model_pool import godot_hash
from bake.room_rules.room_facts import words as room_words
from bake.ways import ground_faces as gf
from bake.ways.ground_piece import HAND_PIECES, SHEER_GRADE

SCRAMBLE_RISE = 3.5
SCRAMBLE_SHARE = 0.5
ROPE_SHARE = 0.4
CRACK_SHARE = 0.5
BOULDER_SHARE = 0.45
SAID = (("LOOK_LADDER_WORDS", "ladder"), ("LOOK_IRON_WORDS", "iron"), ("LOOK_ROPE_WORDS", "rope"), ("LOOK_CRACK_WORDS", "crack"))


def _said(key, text):
    return bool(text) and room_words.rx("ground_ways." + key).search(text) is not None


def seeded(key, salt):
    h = math.sin(float(abs(godot_hash(key)) % 1000003) * 12.9898 + float(salt) * 78.233) * 43758.5453
    return h - math.floor(h)


def _climb_look(way, hand, text, key):
    if hand in HAND_PIECES:
        return ("holds" if hand == "climb" else "rope" if hand in ("rope", "rope_ladder") else "ladder"), "hand"
    for words, look in SAID:
        if _said(words, text):
            return look, "words"
    if _said("LOOK_SCRAMBLE_WORDS", text) and gf.climb_measure(way)[0] <= SCRAMBLE_RISE:
        return "scramble", "words"
    highest, steepest = gf.climb_measure(way)
    if highest <= SCRAMBLE_RISE and seeded(key, 2) < SCRAMBLE_SHARE:
        return "scramble", "seed"
    if steepest > SHEER_GRADE and seeded(key, 3) < ROPE_SHARE:
        return "rope", "seed"
    if seeded(key, 4) < CRACK_SHARE:
        return "crack", "seed"
    return "holds", "wild"


def _steps_look(hand, text, key):
    if hand in HAND_PIECES:
        return "cut", "hand"
    if _said("LOOK_CUT_WORDS", text):
        return "cut", "words"
    if _said("LOOK_BOULDER_WORDS", text):
        return "boulders", "words"
    return ("boulders" if seeded(key, 1) < BOULDER_SHARE else "cut"), "seed"


def look_of(way, hand, text, key):
    piece = str(way.get("piece", ""))
    if piece == "ladder":
        look, by = _climb_look(way, hand, text, key)
    elif piece == "steps":
        look, by = _steps_look(hand, text, key)
    elif piece == "path":
        look, by = "stones", "piece"
    elif piece == "ledge":
        look, by = "ledge", "piece"
    else:
        look, by = piece, "piece"
    way["look"] = look
    way["look_by"] = by
    return look
