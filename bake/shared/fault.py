"""A step's own judgement of its finished result, told in one place (BAKE.173). A real bake stops on it: tell() answers False and the caller
raises, at its place and in its words. In a look-ahead (bake/look_ahead.py, a throwaway copy of the store and the run folder) tell() writes
the lines down and answers True: the caller goes on and writes its result, so that the steps after it can be looked at too.

Only a judgement of a result that is whole belongs here. A missing input, a crash and a result nobody could go on from stay exceptions.
NONE_JUDGED: the exit code of a verify whose every check needs what a crashed step never made."""
from __future__ import annotations

import json

from bake.shared import common

ENV = "BAKE_LOOK_AHEAD"
NONE_JUDGED = 3


def notes():
    """The file a look-ahead collects the told lines in, "" in a real bake."""
    return common.env("BAKE_LOOK_AHEAD", "")


def tell(lines):
    """Whether the caller goes on past the broken rule `lines` (a text or a list of them) states: never in a real bake."""
    path = notes()
    if not path:
        return False
    rows = [lines] if isinstance(lines, str) else [str(line) for line in lines]
    with open(path, "a", encoding="utf-8") as handle:
        handle.write("".join(json.dumps(row) + "\n" for row in rows))
    return True


def told(path):
    """The lines told so far in the look-ahead's file `path`."""
    with open(path, encoding="utf-8") as handle:
        return [json.loads(line) for line in handle]
