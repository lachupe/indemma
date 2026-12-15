"""Step 2 of land_compile (FEAT.226): `name_facts`, from the one landform lexicon (bake/shared/lexicon.py, data/vocab/landform_words.json).

A room's name is matched on whole words only (so "Bridge" is not "ridge"), case folded; a hyphen splits words ("Hill-top" is hill and
top). name_facts(name) -> {"forms": [...], "words": {form: word}} or None. The names win over a reading (spec: "name wins").
"""
from bake.surface import land_world  # noqa: F401 (puts the project on the path)
from bake.shared import lexicon  # noqa: E402

LEXICON = lexicon.PATH
name_facts = lexicon.name_facts


def facts_of(rooms):
    """{room id: name_facts} for the rooms whose name names a form."""
    out = {}
    for i, room in rooms.items():
        facts = name_facts(room.name)
        if facts:
            out[i] = facts
    return out
