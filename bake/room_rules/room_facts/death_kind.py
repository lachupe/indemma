"""What a deathtrap's words say kills there (SpaceRulesMap.death_kind): the first of fire, water and fall whose list
(data/vocab/room_words.json "space_rules_map.DEATH_*") its name and description match, else other. A fall is a deathtrap whose
way in is a step off an edge: the layout's fall cells, the water's falls, the shell's and the surface's air."""
from __future__ import annotations

from bake.room_rules.room_facts.words import SEAM, normalize, rx

KINDS = ("fire", "water", "fall")
OTHER = "other"


def death_kind(text):
    return next((kind for kind in KINDS if rx("space_rules_map.DEATH_" + kind.upper()).search(text)), OTHER)


def death_words(name, description):
    return normalize((name or "") + SEAM + (description or ""))


def is_fall(name, description):
    return death_kind(death_words(name, description)) == "fall"
