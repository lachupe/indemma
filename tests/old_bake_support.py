"""A test of the shipped baked world waits for the bake that writes its schema: it skips, saying "needs bake", where data/world/side_pieces.bin is of an
OLDER schema than the writer's (side_pieces_file.OldSidePieces, no old reader: docs/contracts/bake-rules.md 5.11), and runs in full after the bake.
A newer schema, a missing or damaged file and every other error stay red."""
import functools
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake.side_pieces import side_pieces_file  # noqa: E402


def is_older(error):
    schema = getattr(error, "schema", None)
    return isinstance(schema, int) and not isinstance(schema, bool) and schema < side_pieces_file.SCHEMA


def needs_bake(test):
    @functools.wraps(test)
    def run(*args, **kwargs):
        try:
            return test(*args, **kwargs)
        except side_pieces_file.OldSidePieces as error:
            if not is_older(error):
                raise
            raise unittest.SkipTest("needs bake: side_pieces.bin is of schema %d, the bake writes %d" % (error.schema, side_pieces_file.SCHEMA)) from None
    return run
