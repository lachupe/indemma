"""The six ways of data/vocab/directions.json for the tools that are not part of the bake (the bake's own files read bake/shared/vocab.py, which holds the same functions). One owner for the order, the letters and the
opposites; GDScript's twin is Vocab.directions()/letter()/opposite(), tests/test_vocab_parity.py and tests/vocab_parity_smoke.gd
hold both to the file.

    import vocab_directions as ways
    ways.directions(4)               # ("north", "east", "south", "west"); no count: all six, with up and down
    ways.letters() / ways.names() / ways.opposite(letters=True)    # {name: letter} / {letter: name} / {letter: letter}
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.shared import vocab  # noqa: E402


directions = vocab.directions
letters = vocab.letters
names = vocab.names


def opposite(count=6, letters=False):
    """{name: opposite name} over directions(count); with `letters` True the same table of letters ({"n": "s"}, ...)."""
    return vocab.opposite(count, as_letters=letters)
