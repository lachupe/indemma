"""The baked shader caches of one or more exports of the same project, as one pack: the macOS `shaders-macos` pack
(Metal, baked on a Mac editor; PERF.136). A path baked by two exports must hold the same bytes.

    python3 tools/release/macapp/shader_pack.py OUT.pck EXPORT.pck [EXPORT.pck ...]
"""
import collections
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
import packer  # noqa: E402


def baked(exports):
    found = {}
    godot = None
    for path in exports:
        version, files = packer.read_pck(path)
        godot = godot or version
        for entry in files:
            if not entry.path.startswith(packer.SHADER_CACHE):
                continue
            data = bytes(entry.data)
            kept = found.get(entry.path)
            if kept is not None and kept.data != data:
                raise SystemExit(f"shader_pack: {entry.path} was baked by two exports with other bytes")
            found[entry.path] = packer.Entry(entry.path, data)
    return godot, sorted(found.values(), key=lambda e: e.path)


def main(argv):
    if len(argv) < 2:
        raise SystemExit(__doc__)
    godot, files = baked(argv[1:])
    if not files:
        raise SystemExit("shader_pack: the exports hold no baked shaders")
    classes = collections.Counter(f.path.split("/")[2] for f in files)
    kinds = collections.Counter(f.path.rsplit("/", 1)[-1].split(".", 1)[-1] for f in files)
    size = packer.write_pck(argv[0], godot, files)
    print(f"shader_pack: {len(files)} files, {size / 1048576:.1f} MB in {argv[0]}")
    print(f"shader_pack: by kind {dict(kinds)}")
    print(f"shader_pack: scene shaders Forward+ {classes.get('SceneForwardClusteredShaderRD', 0)}, "
          f"Mobile {classes.get('SceneForwardMobileShaderRD', 0)}")


if __name__ == "__main__":
    main(sys.argv[1:])
