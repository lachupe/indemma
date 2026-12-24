#!/usr/bin/env python3
"""Assets whose import is stale: the source file and its .import are there, but a file the .import names under
dest_files is missing from .godot/imported.

That happens when a landing changes an asset's import settings (2026-11-25: the meshy icons' pictures turned to VRAM
compression, a new .s3tc.ctex) and nothing imports the checkout again: the game, which does not import, then cannot
load the asset ("Failed loading resource: res://assets/props/meshy-icons/Fornost_Citadel.glb", the user's play of
2026-11-28). run.sh asks this before it starts Godot and imports once where it answers stale.

A model imported before its pictures changed UID is stale in a second way: its imported scene still names the old
picture UID, so Godot loads the model without that picture ("invalid UID", FIX.1098). The scene is where the old UID
lives, not the picture's .import; deleting the scene and its .md5 makes Godot import the model again.

    tools/stale_imports.py [--root=DIR] [--quiet]     exit 1 and the stale assets listed (--quiet: none), 0 when current
    tools/stale_imports.py [--root=DIR] --scenes      exit 1 and each model with a stale scene, the files to delete named

run.sh does not ask --scenes: an import does not replace a scene whose source is unchanged, so it would repeat for nothing.
"""
from __future__ import annotations

import os
import re
import struct
import sys
from compression import zstd

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from import_cache import IMPORTED, imported_names  # noqa: E402

SKIP = {".godot", ".git", "storage", "node_modules"}
UID_CHARS = "abcdefghijklmnopqrstuvwxy012345678"
PICTURES = (".png", ".jpg", ".jpeg", ".webp")
IMPORT_UID = re.compile(r'(?m)^uid="(uid://[a-y0-8]+)"$')
SCENE_PATH = re.compile(r'(?m)^path="res://\.godot/imported/([^"]+\.scn)"$')
HAS_UIDS = 2


def uid_text(value: int) -> str:
    chars = []
    while True:
        chars.append(UID_CHARS[value % len(UID_CHARS)])
        value //= len(UID_CHARS)
        if not value:
            break
    return "uid://" + "".join(reversed(chars))


def scene_bytes(raw: bytes) -> bytes:
    mode, block, total = struct.unpack_from("<III", raw, 4)
    if raw[:4] != b"RSCC" or mode != 2:
        raise ValueError("not a zstd-compressed binary resource")
    count = total // block + 1
    sizes = struct.unpack_from(f"<{count}I", raw, 16)
    at = 16 + 4 * count
    out = []
    for size in sizes:
        out.append(zstd.decompress(raw[at:at + size]))
        at += size
    return b"".join(out)


def scene_pictures(raw: bytes) -> dict[str, str]:
    data = scene_bytes(raw)
    at = 20

    def number(fmt: str):
        nonlocal at
        (value,) = struct.unpack_from(fmt, data, at)
        at += struct.calcsize(fmt)
        return value

    def text() -> str:
        nonlocal at
        size = number("<I")
        value = data[at:at + size].rstrip(b"\0").decode("utf-8", "replace")
        at += size
        return value

    text()
    number("<Q")
    flags = number("<I")
    number("<Q")
    if flags & 8:
        text()
    at += 4 * 11
    for _ in range(number("<I")):
        text()
    found = {}
    for _ in range(number("<I")):
        text()
        path = text()
        uid = number("<Q") if flags & HAS_UIDS else None
        if uid is not None and path.lower().endswith(PICTURES) and path.startswith("res://"):
            found[path[len("res://"):]] = uid_text(uid)
    return found


def stale_scenes(root: str) -> tuple[list[tuple[str, str, str]], list[str]]:
    """((model, picture, imported scene) for each model whose imported scene names a picture UID that is not the
    UID in the picture's .import, the imported scenes that cannot be read); the scene and its .md5 are what to delete."""
    found = []
    unreadable = []
    for top, folders, files in os.walk(root):
        folders[:] = [name for name in folders if name not in SKIP]
        for name in files:
            if not name.endswith(".import"):
                continue
            path = os.path.join(top, name)
            try:
                with open(path, encoding="utf-8", errors="replace") as handle:
                    scene = SCENE_PATH.search(handle.read())
                if not scene:
                    continue
                with open(os.path.join(root, IMPORTED, scene.group(1)), "rb") as handle:
                    named = scene_pictures(handle.read())
            except FileNotFoundError:
                continue
            except (OSError, ValueError, struct.error, zstd.ZstdError):
                unreadable.append(scene.group(1))
                continue
            for picture, uid in sorted(named.items()):
                try:
                    with open(os.path.join(root, picture + ".import"), encoding="utf-8", errors="replace") as handle:
                        current = IMPORT_UID.search(handle.read())
                except OSError:
                    continue
                if current and current.group(1) != uid:
                    found.append((os.path.relpath(path[: -len(".import")], root), picture, scene.group(1)))
                    break
    return sorted(found), sorted(unreadable)


def deletions(root: str, scene: str) -> list[str]:
    return [os.path.join(IMPORTED, scene), os.path.join(IMPORTED, scene[: -len(".scn")] + ".md5")]


def stale(root: str) -> list[str]:
    """The res:// paths of the sources whose import is stale, sorted."""
    found: list[str] = []
    for top, folders, files in os.walk(root):
        # Godot's importer skips a folder holding .gdignore or another project's project.godot (godot-cpp's test project).
        folders[:] = [name for name in folders if name not in SKIP
                      and not os.path.exists(os.path.join(top, name, ".gdignore"))
                      and not os.path.exists(os.path.join(top, name, "project.godot"))]
        for name in files:
            if not name.endswith(".import"):
                continue
            path = os.path.join(top, name)
            source = path[: -len(".import")]
            if not os.path.exists(source):
                continue
            try:
                with open(path, encoding="utf-8", errors="replace") as handle:
                    text = handle.read()
            except OSError:
                continue
            for name in imported_names(text):
                if not os.path.exists(os.path.join(root, IMPORTED, name)):
                    found.append(os.path.relpath(source, root))
                    break
    return sorted(found)


def main(argv: list[str]) -> int:
    root = "."
    quiet = False
    scenes = False
    for word in argv:
        if word.startswith("--root="):
            root = word.split("=", 1)[1]
        elif word == "--quiet":
            quiet = True
        elif word == "--scenes":
            scenes = True
        else:
            print(__doc__, file=sys.stderr)
            return 5
    if scenes:
        wrong, unreadable = stale_scenes(root)
        for model, picture, scene in wrong:
            print(f"res://{model} names an old UID of {picture}; delete {' and '.join(deletions(root, scene))}")
        for scene in unreadable:
            print(f"{os.path.join(IMPORTED, scene)} cannot be read; delete it and its .md5 to import the model again")
        return 1 if wrong or unreadable else 0
    found = stale(root)
    if found and not quiet:
        print(f"{len(found)} assets with a stale import:")
        for path in found[:20]:
            print(f"  res://{path}")
    return 1 if found else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
