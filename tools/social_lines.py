#!/usr/bin/env python3
"""The mapper's social table (indemma-libs mumetext/src/mumetext/SocialLines.inc, read by MMapper.Room.Social's parser),
made from data/socials/socials.json: one row {social, form, text} per line of each social, in the file's order.

    python3 tools/social_lines.py check [--table=PATH]   exit 1 and name the first difference when the table is not
                                                          what socials.json makes; exit 0 when they agree
    python3 tools/social_lines.py write [--table=PATH]   write the table from socials.json (then commit it in indemma-libs)

PATH defaults to the table in the indemma-libs checkout (tools/native_libs.py libs-dir)."""
from __future__ import annotations

import argparse
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.shared import paths as store_paths  # noqa: E402

ROOT = store_paths.ROOT
SOCIALS = os.path.join(ROOT, "data", "socials", "socials.json")
TABLE_IN_LIBS = os.path.join("mumetext", "src", "mumetext", "SocialLines.inc")
HEADER = (
    "// SPDX-License-Identifier: GPL-2.0-or-later\n"
    "// Copyright (C) 2026 The MMapper Authors\n"
    "\n"
    "// MUME's social lines, one per row: {social, form, text}. Tokens: {actor} {target} {his} {him}\n"
    "// {he} {self}. Generated from Indemma's data/socials/socials.json; regenerate rather than edit.\n"
    "\n"
)


def rows(table: dict) -> list[tuple[str, str, str]]:
    return [(str(social["name"]), str(line["form"]), str(line["text"])) for social in table["socials"] for line in social["lines"]]


def quoted(text: str) -> str:
    return json.dumps(text, ensure_ascii=False)


def render(table: dict) -> str:
    return HEADER + "".join("{%s, %s, %s},\n" % (quoted(a), quoted(b), quoted(c)) for a, b, c in rows(table))


def table_rows(text: str) -> list[tuple[str, str, str]]:
    out = []
    for line in text.splitlines():
        line = line.strip()
        if line.startswith("{") and line.endswith("},"):
            out.append(tuple(json.loads("[" + line[1:-2] + "]")))
    return out


def difference(table: dict, text: str) -> str:
    want, got = rows(table), table_rows(text)
    for index, (a, b) in enumerate(zip(want, got)):
        if a != b:
            return "row %d: socials.json makes %s, the table has %s" % (index + 1, list(a), list(b))
    if len(want) != len(got):
        return "socials.json makes %d rows, the table has %d" % (len(want), len(got))
    if text != render(table):
        return "the rows agree but the text is not what socials.json renders (header or quoting)"
    return ""


def libs_table() -> str:
    from tools import native_libs
    return os.path.join(native_libs.core_dir(), TABLE_IN_LIBS)


def main(argv=None) -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("command", choices=("check", "write"))
    parser.add_argument("--table", default="")
    args = parser.parse_args(argv)
    path = args.table or libs_table()
    with open(SOCIALS, encoding="utf-8") as handle:
        table = json.load(handle)
    if args.command == "write":
        with open(path, "w", encoding="utf-8") as handle:
            handle.write(render(table))
        print("social_lines: wrote %d rows to %s" % (len(rows(table)), path))
        return 0
    if not os.path.exists(path):
        print("social_lines: no table at %s" % path)
        return 1
    with open(path, encoding="utf-8") as handle:
        said = difference(table, handle.read())
    print("social_lines: %s" % (said or "the table is what socials.json makes (%d rows)" % len(rows(table))))
    return 1 if said else 0


if __name__ == "__main__":
    sys.exit(main())
