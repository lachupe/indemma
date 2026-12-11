#!/usr/bin/env python3
"""Writes the credits and licence notice every release ships beside the game (FEAT.418: the CC-BY credits and the GPL
source offer owed before anything public).

    python3 tools/release/credits.py OUT.md

One file, CREDITS.md, made from the repository's own records so that it never drifts: NOTICE.md (what the GPL covers
and what keeps its own terms), every data/asset-provenance.json row that requires attribution with the line its
author asks for, the full licence text of every such row naming a `license_file` (the OFL fonts of the logo screen,
ADR 0209: the OFL asks for its text to go with the font), where the source of this release is, and Godot Engine's MIT
notice. build.sh ships it, with the GPL's
text as LICENSE.txt, among the engine's files, so a launcher install has both beside the executable.
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
from bake.shared import paths  # noqa: E402

ROOT = paths.ROOT
REPOSITORY = "https://github.com/lachupe/indemma"
LIBS = "https://github.com/lachupe/indemma-libs"
GODOT_MIT = """Copyright (c) 2014-present Godot Engine contributors (see AUTHORS.md).
Copyright (c) 2007-2014 Juan Linietsky, Ariel Manzur.

Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated
documentation files (the "Software"), to deal in the Software without restriction, including without limitation the
rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit
persons to whom the Software is furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all copies or substantial portions of the
Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE
WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR
COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR
OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.

Godot's third-party components and their licences: https://github.com/godotengine/godot/blob/4.7.2-stable/COPYRIGHT.txt
"""


def attributions(rows):
    """(name, licence, line) of every row that requires attribution, in the file's order, each line once."""
    seen, out = set(), []
    for row in rows:
        if not row.get("attribution_required"):
            continue
        line = (row.get("attribution_offered") or row.get("author") or row.get("name") or "").strip()
        if not line or line in seen:
            continue
        seen.add(line)
        out.append((row.get("name", row.get("id", "")), row.get("license", ""), line, row.get("url", "")))
    return out


def licence_texts(rows, root=ROOT):
    """(name, licence, text) of every row that requires attribution and names a `license_file`, in the file's order
    (a CC0 pack's licence file asks nothing of us)."""
    out = []
    for row in rows:
        path = row.get("license_file")
        if path and row.get("attribution_required"):
            with open(os.path.join(root, path), encoding="utf-8") as handle:
                out.append((row.get("name", row.get("id", "")), row.get("license", ""), handle.read().rstrip() + "\n"))
    return out


def text(root=ROOT):
    with open(os.path.join(root, "NOTICE.md")) as handle:
        notice = handle.read().rstrip() + "\n"
    with open(os.path.join(root, "data/asset-provenance.json")) as handle:
        rows = json.load(handle)["packs"]
    parts = [notice, "\n## Attributions\n\nWorks this release uses under licences that ask for credit:\n"]
    for name, licence, line, url in attributions(rows):
        parts.append(f"- {name}: {line}" + (f" ({url})" if url else "") + (f". Licence: {licence}" if licence not in line
                                                                             else "") + "\n")
    for name, licence, body in licence_texts(rows, root):
        parts.append(f"\n## {name} ({licence})\n\n{body}")
    parts.append(f"""
## The source of this release (GPL-3.0)

The complete source of this release is the game's repository at this release's tag: {REPOSITORY} (each release on
{REPOSITORY}/releases names its tag), and the core library's at the commit the release names: {LIBS}
(GPL-2.0-or-later, from MMapper). Both are public, at no charge, from the same place as the release
(GPL-3.0 section 6(d)). The GPL's text is LICENSE.txt beside this file.

## Godot Engine (MIT)

""")
    parts.append(GODOT_MIT)
    return "".join(parts)


def main(argv):
    if len(argv) != 1:
        print(__doc__.splitlines()[2].strip(), file=sys.stderr)
        return 2
    with open(argv[0], "w") as handle:
        handle.write(text())
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
