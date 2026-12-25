"""The ways of the open land the user named to stand in a kit wall with the kit's gate (tools/place_by_hand/house_exceptions.json `kit_ways`,
{edge key: {"kit", "why", "words"}}, an exception to the open world's rule, ADR 0135). `kit` is the city's wall kit the way's two faces wear."""
from __future__ import annotations

import json
import os

from bake.shared import code_ran

HERE = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
FILE = os.path.join(HERE, "tools", "place_by_hand", "house_exceptions.json")


@code_ran.memo(maxsize=4)
def _read(path, stamp):
    with open(path, encoding="utf-8") as handle:
        return {key: str(row.get("kit", "")) for key, row in (json.load(handle).get("kit_ways") or {}).items()}


def kits():
    """{edge key: wall kit} of every named way, read again only when the file changes."""
    return dict(_read(FILE, os.stat(FILE).st_mtime_ns))


def kit_of(record):
    """The wall kit the named way of edge `record` (its a/dir_a and b/dir_b, either order) wears; "" when it is no named way."""
    a = "%s:%s" % (record.get("a", ""), record.get("dir_a", ""))
    b = "%s:%s" % (record.get("b", ""), record.get("dir_b", ""))
    table = kits()
    return table.get(a + "|" + b) or table.get(b + "|" + a) or ""
