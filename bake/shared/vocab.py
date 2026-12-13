"""The vocabularies the client and the tools share, read from data/vocab/*.json (ARCH.6): one data file each, GDScript's `Vocab`
the same files' reader (in the bake package so that a gate's scratch copy of tools/ keeps no byte code beside it). tests/test_vocab_parity.py and tests/vocab_parity_smoke.gd check both readers against the files.

    from bake.shared import vocab
    vocab.terrain("enclosed")        # a tuple of MMapper terrain names, in the file's order
    vocab.step_rows("elevation")     # [(word, step, compiled pattern)] strongest first; MapElevation.STEP_WORDS' table
    vocab.directions(4) / letters() / names() / opposite(4, as_letters=True)    # the six ways of directions.json
    vocab.ground_colour("FIELD")    # a terrain's ground colour (RGB hex), ground_colours.json's `none` for a terrain it does not name
    vocab.ground_colours()          # {terrain: colour} of ground_colours.json
"""
import json
import os
import re
from bake.shared import code_ran

HERE = os.path.dirname(os.path.abspath(__file__))
DIR = os.path.join(os.path.dirname(os.path.dirname(HERE)), "data", "vocab")
@code_ran.memo()
def table(name):
    """The parsed file data/vocab/NAME.json (kept)."""
    with open(os.path.join(DIR, name + ".json"), encoding="utf-8") as handle:
        return json.load(handle)


def terrain(kind):
    """The terrain names of the named set `kind` of terrain_kinds.json, in the file's order."""
    return tuple(table("terrain_kinds")[kind])


def ground_colours():
    """{terrain: RGB hex} of ground_colours.json."""
    return table("ground_colours")["colours"]


def ground_colour(terrain):
    """The ground colour of `terrain`, ground_colours.json's `none` where the table names no such terrain."""
    return ground_colours().get(terrain, table("ground_colours")["none"])


def step_rows(which):
    """The step table `which` of step_words.json: "elevation" gives [(word, step, pattern)] and its default is step_default(which)."""
    return [(row["word"], float(row["step"]), re.compile(row["pattern"], re.I)) for row in table("step_words")[which]["rows"]]


def step_default(which):
    return float(table("step_words")[which]["default"])


def planes_faces_steps(column):
    """planes_faces.py's table, `column` "far" or "neighbour": [(compiled pattern, step)] and the column's default."""
    spec = table("step_words")["planes_faces"]
    return [(re.compile(row["pattern"], re.I), float(row[column])) for row in spec["rows"]], float(spec[column + "_default"])


def directions(count=6):
    """The first `count` ways of directions.json's order: 4 is the compass, 6 adds up and down."""
    return tuple(table("directions")["order"][:count])


def letters(count=6):
    """{name: letter} over directions(count), in its order."""
    spec = table("directions")["letter"]
    return {name: spec[name] for name in directions(count)}


def names(count=6):
    """{letter: name} over directions(count), in its order."""
    return {letter: name for name, letter in letters(count).items()}


def opposite(count=6, as_letters=False):
    """{name: opposite name} over directions(count); with `as_letters` the same table of letters ({"n": "s"}, ...)."""
    spec = table("directions")
    back = {name: spec["opposite"][name] for name in directions(count)}
    if not as_letters:
        return back
    return {spec["letter"][name]: spec["letter"][other] for name, other in back.items()}
