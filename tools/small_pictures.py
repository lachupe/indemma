#!/usr/bin/env python3
"""Generated pictures in git are the size the game imports; the full-size originals live outside.

Godot imports item pictures, item defaults and avatars at 256px and the generated UI pictures
at 128px (`process/size_limit` in each `.png.import`), so the 1254px originals were dead weight
in git. The repository keeps a copy shrunk to that limit; the original is kept in
`../storage/full-size-pictures/<same path>` (or `$MUME_FULL_SIZE_PICTURES`) and in the GitHub
release `full-size-pictures`, listed with checksums in that folder's SHA256SUMS.

    small_pictures.py shrink PATH.png ...   shrink in place to each file's import limit
    small_pictures.py check                 list pictures in git larger than their limit
"""
import argparse
import hashlib
import io
import os
from pathlib import Path
import re
import sys

from PIL import Image, PngImagePlugin

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # the project, for the package bake
from bake.shared import paths as store_paths  # noqa: E402
ROOT = Path(store_paths.ROOT)
FOLDERS = ('assets/items/generated', 'assets/items/defaults', 'assets/ui/avatars', 'assets/ui/generated')
ITEM_LIMIT = 256  # what adopt shrinks a new item picture to, before Godot has written its .import


def originals_root(root=ROOT):
    return Path(os.environ.get('MUME_FULL_SIZE_PICTURES') or Path(root).resolve().parent / 'storage/full-size-pictures')


def size_limit(png_path, default=None):
    """The import's size limit; `default` for a file Godot does not import (a reference picture stays whole)."""
    path = Path(str(png_path) + '.import')
    if path.exists():
        found = re.search(r'^process/size_limit=(\d+)', path.read_text(), re.M)
        return int(found.group(1)) or None if found else None
    return default


def shrink(data, limit):
    """PNG bytes no larger than `limit` on either side, text chunks kept; the same input gives the same bytes."""
    image = Image.open(io.BytesIO(data))
    if not limit or max(image.size) <= limit:
        return data
    info = PngImagePlugin.PngInfo()
    for name, value in getattr(image, 'text', {}).items():
        info.add_text(name, value)
    info.add_text('mume.original_sha256', hashlib.sha256(data).hexdigest())
    scale = limit / max(image.size)
    size = (max(1, round(image.width * scale)), max(1, round(image.height * scale)))
    mode = image.mode
    if mode == 'RGBA':
        small = image.convert('RGBa').resize(size, Image.LANCZOS).convert('RGBA')
    else:
        small = image.convert('RGBA' if 'transparency' in image.info else 'RGB').resize(size, Image.LANCZOS)
    out = io.BytesIO()
    small.save(out, 'PNG', optimize=True, pnginfo=info)
    return out.getvalue()


def keep_original(root, relative, data):
    """Copy a full-size picture to the originals folder under its repository path."""
    target = originals_root(root) / relative
    if target.exists() and target.read_bytes() != data:
        raise ValueError(f'A different original is already kept at {target}')
    target.parent.mkdir(parents=True, exist_ok=True)
    target.write_bytes(data)
    return target


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = parser.add_subparsers(dest='command', required=True)
    shrink_cmd = sub.add_parser('shrink')
    shrink_cmd.add_argument('paths', nargs='+', type=Path)
    sub.add_parser('check')
    args = parser.parse_args()
    if args.command == 'shrink':
        for path in args.paths:
            data = path.read_bytes()
            small = shrink(data, size_limit(path))
            if small != data:
                # A new file renamed over the old: a worktree's picture may be a hard link to the main checkout's
                # (tools/worktree_setup.sh, S1), which writing in place would change too.
                part = path.with_name(path.name + '.part')
                part.write_bytes(small)
                part.replace(path)
        return 0
    # The pictures on disk: assets/items/generated's are kept in the store since S1 (2026-10-21), not in git.
    listed = sorted(p for f in FOLDERS for p in (ROOT / f).rglob('*.png') if not p.is_symlink())
    large = []
    for path in listed:
        limit = size_limit(path)
        if limit and max(Image.open(path).size) > limit:
            large.append(str(path.relative_to(ROOT)))
    print('\n'.join(large) if large else 'All generated pictures are at their import size.')
    return 1 if large else 0


if __name__ == '__main__':
    sys.exit(main())
