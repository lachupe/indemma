"""Rebuild smooth player bodies at 1024 and 256 px from original Meshy rigs.

blender -b --factory-startup -P tools/blender/player_texture_variants.py -- \
    --source-root /path/to/storage/meshy

The canonical players directory holds High; players/low holds Low. Both use the
same rig and geometry. The fists trial is regenerated with its original recipe.
"""
import os as _guard_os, sys as _guard_sys  # tools/write_guard.py: never over the input without --in-place
_guard_sys.path.insert(0, _guard_os.path.join(_guard_os.path.dirname(_guard_os.path.abspath(__file__)), ".."))
import write_guard  # noqa: E402
import argparse
import json
import pathlib
import runpy
import struct
import sys


def write_texture_sidecars(output):
    """Godot may preserve manually extracted images instead of replacing them from the GLB."""
    data = output.read_bytes()
    length = struct.unpack_from("<I", data, 12)[0]
    document = json.loads(data[20:20 + length])
    binary = data[28 + length:]
    for index, image in enumerate(document.get("images", [])):
        if image.get("mimeType") != "image/jpeg" or "bufferView" not in image:
            raise ValueError(f"Expected embedded JPEG in {output}: {image}")
        view = document["bufferViews"][image["bufferView"]]
        offset = view.get("byteOffset", 0)
        name = image.get("name", f"Image_{index}")
        sidecar = output.with_name(f"{output.stem}_{name}.jpg")
        sidecar.write_bytes(binary[offset:offset + view["byteLength"]])


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--source-root", type=pathlib.Path, required=True)
    args = write_guard.parse(parser, sys.argv[sys.argv.index("--") + 1:])
    tools = pathlib.Path(__file__).resolve().parent
    project = tools.parent.parent
    players = project / "assets/creatures/meshy/players"
    low = players / "low"
    sources = {}
    for source in args.source_root.glob("*/rigged.glb"):
        slug = source.parent.name.split("-figures-", 1)[-1]
        sources.setdefault(slug, []).append(source)
    jobs = []
    for output in sorted(players.glob("*.glb")):
        if output.name == "Man_Warrior_Male_Fists_Meshy.glb":
            continue
        slug = output.stem.removesuffix("_Meshy").lower().replace("_", "-")
        matches = sources.get(slug, [])
        if len(matches) != 1:
            raise SystemExit(f"Expected one original rig for {output.name}, found {matches}")
        jobs.append((matches[0], output))
    low.mkdir(exist_ok=True)

    def run(script, *arguments):
        sys.argv = [str(tools / script), "--", *map(str, arguments)]
        runpy.run_path(str(tools / script), run_name="__main__")
        write_texture_sidecars(pathlib.Path(arguments[arguments.index("--output") + 1]))

    for source, output in jobs:
        run("meshy_finish.py", "--input", source, "--output", output, "--smooth", "--texture", "1024")
        run("meshy_finish.py", "--input", output, "--output", low / output.name, "--smooth", "--texture", "256")
        print("VARIANTS", output.name, flush=True)
    fists = players / "Man_Warrior_Male_Fists_Meshy.glb"
    if fists.exists():
        run("close_fists.py", "--input", players / "Man_Warrior_Male_Meshy.glb", "--output", fists,
            "--bend", "110", "--knuckle", "0.55")
        run("meshy_finish.py", "--input", fists, "--output", low / fists.name, "--smooth", "--texture", "256")
        print("VARIANTS", fists.name, flush=True)


if __name__ == "__main__":
    main()
