"""The one landform lexicon (FEAT.226): data/vocab/landform_words.json read for the bake and the tools. No module keeps a private list of
landform words; tests/test_one_land_owner.py forbids new ones.

    from bake.shared import lexicon
    lexicon.words("hill")              # the words of a form, a tuple
    pattern("hill", "ridge")   # one compiled whole-word, case-blind regex of those forms' words (no form: every form)
    lexicon.hill_name()                # the regex of the hill forms (HILL_FORMS): "is this room named for a hill?"
    lexicon.name_facts("Top of a Hill")    # {"forms": ["hill"], "words": {"hill": "hill"}} or None (land_compile's name_facts)
    lexicon.beside_hill("Foot of the Hills")   # True: the room is by the hill, its name names no hill form
    lexicon.family("hilltop")          # "high" / "low" / "cut" / "under" / "built" / None: one land or different land
    lexicon.separator()                # the natural separators' regex (side_compose, bake/tools/separator_audit.py)
    lexicon.CANYON_FORMS               # the forms that make a room a canyon member (FEAT.227)
    lexicon.canyon_word("narrow")      # one regex of a `canyon_words` group (deep, shallow, narrow, wide, overhang)
    lexicon.FALL_DEPTH                 # {"crevice": 9.0, "cliff": 14.0, "drop": 12.0}: a fall's depth class in units (bake/water/falls.py)
    lexicon.canyon_name()              # the regex of the canyon forms' words (a bridge's cut, a fall's crevice class)
    lexicon.crest_word("knife")        # one regex of a `crest_words` group (names, knife, narrow, broad, sheer, both, top, over, drop)
    lexicon.HILL_FORMS, lexicon.PATH
"""
import json
import os
import re

from bake.shared import words as word_lists
from bake.shared import code_ran

PATH = os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))), "data", "vocab", "landform_words.json")


@code_ran.memo()
def table(path=PATH):
    with open(path, encoding="utf-8") as handle:
        return json.load(handle)


def forms():
    """{form: (word, ...)} in the file's order."""
    return {form: tuple(ws) for form, ws in table()["forms"].items()}


def words(form):
    return tuple(table()["forms"].get(form, ()))


def _compile(ws):
    return re.compile(r"\b(" + "|".join(sorted(map(re.escape, set(ws)), key=lambda w: (-len(w), w))) + r")\b", re.I)


@code_ran.memo()
def pattern(*names):
    """A whole-word, case-blind regex of the words of the forms `names` (every form when none is given)."""
    names = names or tuple(table()["forms"])
    return _compile([w for name in names for w in words(name)])


HILL_FORMS = tuple(table()["hill_forms"])


def ground():
    """The nouns of the ground a way runs over, as a regex group (the facts step's reading of "the path descends to the west")."""
    return "(?:" + "|".join(table()["ground_words"]) + ")"


def compared():
    """The nouns a sentence compares the room's height with ("The ground here is a bit lower than the grassy plains"), as a regex group."""
    return "(?:" + "|".join(table()["compared_words"]) + ")"


def dry_nouns():
    """The nouns that run, wind or turn in a river room and are not its water ("the hills run north"), as a regex group."""
    return "(?:" + "|".join(table()["dry_nouns"]) + ")"


@code_ran.memo()
def slope_side():
    """A whole-word, case-blind regex of the words of a slope that boulders lie on (bake/side_pieces/side_strewn.py)."""
    return re.compile(r"\b(?:" + "|".join(table()["slope_side_words"]) + r")\b", re.I)


def hill_name():
    return pattern(*HILL_FORMS)


CANYON_FORMS = tuple(table()["canyon_forms"])
FALL_DEPTH = dict(table()["fall_depths"])


def canyon_name():
    """The regex of the canyon forms' words (crevice, gully, ravine, gorge, canyon and theirs)."""
    return pattern(*CANYON_FORMS)


@code_ran.memo()
def canyon_word(group):
    """A whole-word, case-blind regex of one `canyon_words` group of the lexicon (a canyon member's depth, width, overhang)."""
    return _compile(table()["canyon_words"][group])


@code_ran.memo()
def crest_word(group):
    """A whole-word, case-blind regex of one `crest_words` group of the lexicon (a crest's names, cross-section, a pass's top; Ridges A)."""
    return _compile(table()["crest_words"][group])


@code_ran.memo()
def mouth_word(group):
    """A whole-word, case-blind regex of one `mouth_words` group of the lexicon ("grand": the words that keep a cave mouth's way in grand,
    bake/planes/mouth_sunk.py grand())."""
    return _compile(table()["mouth_words"][group])


@code_ran.memo()
def separator():
    return _compile(table()["separators"])


@code_ran.memo()
def _form_patterns():
    return tuple((form, _compile(ws)) for form, ws in sorted(table()["forms"].items()))


@code_ran.memo()
def _beside_patterns():
    return _compile(table()["hill_beside"]["words"]), _compile(["along"]), pattern(*table()["hill_beside"]["along"]), \
        _compile(table()["hill_beside"]["under"]), _compile(table()["hill_beside"]["top"])


def beside_hill(name):
    """Whether the name puts the room by a hill, not on it ("Foot of the Hills", "Path along Some Hills"; "Along the Ridge" and "Below the
    Crest" are on it)."""
    first = hill_name().search(name or "")
    if not first:
        return False
    beside, along, passed, under, top = _beside_patterns()
    before = name[:first.start()]
    if under.search(before) and top.fullmatch(first.group(1)):
        return False
    return bool(beside.search(before) or (along.search(before) and passed.fullmatch(first.group(1))))


def name_facts(name, high=False):
    """{"forms": sorted forms named, "words": {form: the word found}} for a room name, or None when it names none. A hyphen splits
    words ("Hill-top" is hill and top). A name that puts the room beside a hill names no hill form,
    unless the room itself is `high` ground."""
    found = {}
    low = (name or "").lower()
    left_out = HILL_FORMS if beside_hill(low) and not high else ()
    for form, regex in _form_patterns():
        match = regex.search(low)
        if match and form not in left_out:
            found[form] = match.group(1)
    return {"forms": sorted(found), "words": found} if found else None


@code_ran.memo()
def _families():
    return {w: family for family, ws in table()["families"].items() for w in ws}


def family(word):
    """The land family of a form name or an rr-6 landform verdict ("high", "low", "cut", "under", "built"), or None."""
    return _families().get(word)


def drop_kind(text):
    """A fall's depth class by its words: a crevice (a gully), a cliff, else a drop (DROP_DEPTH)."""
    if pattern("crevice", "gully").search(text):
        return "crevice"
    if word_lists.SHEER.search(text):
        return "cliff"
    return "drop"
