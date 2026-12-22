#!/usr/bin/env python3
"""One saved ShaderMaterial per shader file of ShaderCatalogue (every .gdshader under src/), so the export's shader
baker bakes each for Forward+ and Mobile: it visits exported Material resources only, never a bare shader (FIX.1418).

    python3 tools/shader_materials.py           # write data/render/shader_materials/ from the shader files
    python3 tools/shader_materials.py --check   # exit 1 when one is missing, stale or names no shader file

A shader file src/<path>.gdshader gets data/render/shader_materials/<path>.tres.
"""
import argparse
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.shared import paths as store_paths  # noqa: E402

ROOT = store_paths.ROOT
UNDER = "src"
EXTENSION = ".gdshader"
REMAP = ".remap"
FOLDER = "data/render/shader_materials"
MATERIAL = ".tres"


def shader_files(names):
    found = set()
    for name in names:
        name = name.removesuffix(REMAP)
        if name.startswith(UNDER + "/") and name.endswith(EXTENSION):
            found.add(name)
    return sorted(found)


def material_of(shader):
    return FOLDER + "/" + shader[len(UNDER) + 1:-len(EXTENSION)] + MATERIAL


def text_of(shader):
    return ('[gd_resource type="ShaderMaterial" load_steps=2 format=3]\n\n'
            f'[ext_resource type="Shader" path="res://{shader}" id="1"]\n\n'
            '[resource]\nshader = ExtResource("1")\n')


def tree_files(root, top):
    out = []
    for folder, _dirs, files in os.walk(os.path.join(root, top)):
        for name in files:
            out.append(os.path.relpath(os.path.join(folder, name), root).replace(os.sep, "/"))
    return out


def tree_shader_files(root=ROOT):
    return shader_files(tree_files(root, UNDER))


def wanted(root=ROOT):
    return {material_of(shader): text_of(shader) for shader in tree_shader_files(root)}


def differences(root=ROOT):
    want = wanted(root)
    found = []
    for path in sorted(p for p in tree_files(root, FOLDER) if p.endswith(MATERIAL)):
        if path not in want:
            found.append(f"{path} is no shader file's")
    for path, text in sorted(want.items()):
        full = os.path.join(root, path)
        if not os.path.exists(full):
            found.append(f"{path} is missing")
            continue
        with open(full, encoding="utf-8") as handle:
            if handle.read() != text:
                found.append(f"{path} differs")
    return found


def write(root=ROOT):
    want = wanted(root)
    for path in tree_files(root, FOLDER):
        if path.endswith(MATERIAL) and path not in want:
            os.remove(os.path.join(root, path))
    written = 0
    for path, text in sorted(want.items()):
        full = os.path.join(root, path)
        if os.path.exists(full):
            with open(full, encoding="utf-8") as handle:
                if handle.read() == text:
                    continue
        os.makedirs(os.path.dirname(full), exist_ok=True)
        with open(full, "w", encoding="utf-8") as handle:
            handle.write(text)
        written += 1
    for folder, dirs, files in os.walk(os.path.join(root, FOLDER), topdown=False):
        if not dirs and not files and folder != os.path.join(root, FOLDER):
            os.rmdir(folder)
    return written


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args(argv)
    if args.check:
        stale = differences()
        for line in stale:
            print(f"shader_materials: stale: {line}", file=sys.stderr)
        print("shader_materials: " + ("stale, run python3 tools/shader_materials.py" if stale else "current"))
        return 1 if stale else 0
    print(f"shader_materials: {write()} written")
    return 0


if __name__ == "__main__":
    sys.exit(main())
