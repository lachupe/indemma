#!/usr/bin/env python3
"""Three-way merge of a hand layer (data/overlays/*_hand.json) that git left conflicted, keeping every entry's own text.

    python3 tools/hand_merge.py data/overlays/heights_hand.json [...]   # in a worktree mid-merge: writes the result, exit 0
    python3 tools/hand_merge.py --files BASE OURS THEIRS               # prints the merge of three files (tests)

The hand layers only grow by entries: statements in a list, each with its "id" (heights_hand, land_hand), or rooms and spaces
in an object keyed by room (layout_hand). Two branches that each add entries conflict in git's text merge although nothing
contradicts (2026-11-07: three landing packages dropped branches over such appends). Here, per top-level key and then per
entry: a side that left a value as the base had takes the other side's; entries are matched by "id" in lists and by key in
objects; one side's addition or removal is taken; the same entry changed differently on both sides REFUSES (exit 1, the id
named), as does any other value both sides changed differently. The text of each entry is copied as it stands in the file
it comes from, and a list or object that changed is joined with the separators the file already uses, so the merge does not
reformat a hand-formatted file and adds no conflicts with other branches. A joined layout_hand.json in which a room stands
on another, or lost its hand place, where neither did in ours is refused too, with both rooms, who placed each and which
side changed its line (tools/hand_conflicts.py joined(), FIX.2523).
"""
from __future__ import annotations

import json
import subprocess
import sys
from pathlib import Path

LAYOUT = "data/overlays/layout_hand.json"
_decoder = json.JSONDecoder()
_ws = " \t\n\r"


class Refused(Exception):
    pass


def _skip(text: str, i: int) -> int:
    while i < len(text) and text[i] in _ws:
        i += 1
    return i


def members(text: str, start: int) -> tuple[list[tuple[object, int, int, object]], int]:
    """The members of the object or array opening at text[start]: (key or None, value start, value end, value), and the
    index of its closing bracket."""
    out = []
    obj = text[start] == "{"
    close = "}" if obj else "]"
    i = _skip(text, start + 1)
    if text[i] == close:
        return out, i
    while True:
        key = None
        if obj:
            key, i = json.decoder.scanstring(text, i + 1)
            i = _skip(text, i)
            assert text[i] == ":"
            i = _skip(text, i + 1)
        value, end = _decoder.raw_decode(text, i)
        out.append((key, i, end, value))
        i = _skip(text, end)
        if text[i] == close:
            return out, i
        assert text[i] == ","
        i = _skip(text, i + 1)


def _join(text: str, start: int, close: int, items: list[tuple[str | None, str]], obj: bool) -> str:
    """The container text[start..close] written again with `items` (key, raw value text), in the file's own separators."""
    old, _ = members(text, start)
    if len(old) >= 2:
        first_end = old[0][2]
        sep = text[first_end:_key_start(text, old[1]) if obj else old[1][1]]
    else:
        indent = text[start + 1:old[0][1]] if old else "\n\t\t"
        sep = "," + (indent if indent.strip() == "" else "\n\t\t")
    head = text[start + 1:_key_start(text, old[0]) if obj else old[0][1]] if old else "\n\t\t"
    tail = text[old[-1][2]:close] if old else "\n\t"
    body = sep.join((json.dumps(k, ensure_ascii=False) + ": " + v) if obj else v for k, v in items)
    return text[start] + head + body + tail + text[close]


def _key_start(text: str, member: tuple) -> int:
    """Where a member's key string starts (the last quote-opened key before its value)."""
    i = member[1] - 1
    while text[i] != ":":
        i -= 1
    i -= 1
    while text[i] in _ws:
        i -= 1
    # i is the closing quote of the key; walk back to its opening quote (keys hold no escaped quotes in these files)
    i -= 1
    while text[i] != '"' or text[i - 1] == "\\":
        i -= 1
    return i


def _ident(value: object, index: int, obj: bool, key: object) -> object:
    if obj:
        return key
    if isinstance(value, dict) and "id" in value:
        return value["id"]
    return json.dumps(value, sort_keys=True)


def merge_container(base: str, bs: int, ours: str, os_: int, theirs: str, ts: int, where: str) -> str:
    """The merged text of the containers opening at base[bs], ours[os_], theirs[ts] (ours' formatting)."""
    obj = ours[os_] == "{"
    bm, _ = members(base, bs) if bs >= 0 else ([], -1)
    om, oc = members(ours, os_)
    tm, _ = members(theirs, ts)
    bmap = {_ident(v, n, obj, k): v for n, (k, _, _, v) in enumerate(bm)}
    omap = {_ident(v, n, obj, k): (k, ours[s:e], v) for n, (k, s, e, v) in enumerate(om)}
    tmap = {_ident(v, n, obj, k): (k, theirs[s:e], v) for n, (k, s, e, v) in enumerate(tm)}
    order = list(omap) + [i for i in tmap if i not in omap]
    items = []
    for ident in order:
        b = bmap.get(ident, _MISSING)
        o = omap.get(ident)
        t = tmap.get(ident)
        ov = o[2] if o else _MISSING
        tv = t[2] if t else _MISSING
        if ov == tv:
            pick = o
        elif ov == b:
            pick = t          # only theirs changed it (or added, or removed it)
        elif tv == b:
            pick = o          # only ours changed it
        else:
            raise Refused(f"{where}: {ident} changed differently on both sides")
        if pick is not None:
            items.append((pick[0], pick[1]))
    return _join(ours, os_, oc, items, obj)


_MISSING = object()


def merge_text(base: str, ours: str, theirs: str) -> str:
    """The merged file: per top-level key the side that changed it, entry by entry where both did."""
    b_top, _ = members(base, _skip(base, 0)) if base.strip() else ([], -1)
    o_start, t_start = _skip(ours, 0), _skip(theirs, 0)
    o_top, o_close = members(ours, o_start)
    t_top, _ = members(theirs, t_start)
    bmap = {k: (s, e, v) for k, s, e, v in b_top}
    tmap = {k: (s, e, v) for k, s, e, v in t_top}
    items = []
    for k, s, e, v in o_top:
        b = bmap.get(k)
        t = tmap.get(k)
        bv = b[2] if b else _MISSING
        tv = t[2] if t else _MISSING
        if tv == v or tv == bv:
            items.append((k, ours[s:e]))
        elif v == bv:
            if t is not None:
                items.append((k, theirs[t[0]:t[1]]))
        elif isinstance(v, (list, dict)) and isinstance(tv, type(v)):
            items.append((k, merge_container(base, b[0] if b else -1, ours, s, theirs, t[0], k)))
        else:
            raise Refused(f"{k}: changed differently on both sides")
    o_keys = {k for k, *_ in o_top}
    for k, s, e, v in t_top:
        if k not in o_keys and k not in bmap:
            items.append((k, theirs[s:e]))
    merged = _join(ours, o_start, o_close, items, True)
    out = ours[:o_start] + merged + ours[o_close + 1:]
    json.loads(out)
    return out


def _stage(n: int, path: str) -> str:
    done = subprocess.run(["git", "show", f":{n}:{path}"], capture_output=True, text=True)
    return done.stdout if done.returncode == 0 else ""


def placed_twice(path: str, base: str, ours: str, theirs: str, merged: str) -> list[str]:
    if path != LAYOUT:
        return []
    sys.path.insert(0, str(Path(__file__).resolve().parent))
    import hand_conflicts  # noqa: PLC0415
    try:
        return hand_conflicts.joined(path, base, ours, theirs, merged)
    except RuntimeError as why:
        print(f"hand_merge: {path}: NOT ASKED whether the joined layer stands a room on another: {why}; "
              "run tools/hand_conflicts.py check once the merge is whole", file=sys.stderr)
        return []


def main(argv: list[str]) -> int:
    if argv[:1] == ["--files"]:
        base, ours, theirs = (open(p, encoding="utf-8").read() for p in argv[1:4])
        try:
            sys.stdout.write(merge_text(base, ours, theirs))
        except Refused as why:
            print(f"hand_merge: refused: {why}", file=sys.stderr)
            return 1
        return 0
    for path in argv:
        sides = [_stage(stage, path) for stage in (1, 2, 3)]
        try:
            out = merge_text(*sides)
        except Refused as why:
            print(f"hand_merge: {path}: refused: {why}", file=sys.stderr)
            return 1
        clashes = placed_twice(path, *sides, out)
        if clashes:
            print(f"hand_merge: {path}: refused, nothing is written: joining the two sides gives {len(clashes)} conflicts:", file=sys.stderr)
            print("\n".join("  " + line for line in clashes), file=sys.stderr)
            return 1
        with open(path, "w", encoding="utf-8") as f:
            f.write(out)
        print(f"hand_merge: {path}: merged")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
