"""What the bake as a whole reads and writes: the declaration of its inputs, their sums, the record written beside a bake and the
gate's kind of a path (BAKE.2). The code keys, knobs and outputs it is built on are bake/shared/manifest.py.

    python3 -m bake.bake_inputs kind PATH...      bake / godot / not: is PATH a bake input or code, or in the Godot reach (tools/gate_auto.py)
    python3 -m bake.bake_inputs stamp [--map M] [FILE...]   one key over every input and the code
    python3 -m bake.bake_inputs files            the inputs, the code and the outputs, one a line
    python3 -m bake.bake_inputs commits          the files a release commits (bake/release.sh)
    python3 -m bake.bake_inputs release DIR --out=OUT   release step 9: OUT/manifest.json and the game's files of the release in DIR

INPUTS   the files of the checkout the bake reads (paths under the project, a trailing `/` a folder, a `*` a pattern), each with the
         stage that first opens it; the map, the Arda folder and the release's scratch files (settle, census, readings' facts)
         are named by the bake's arguments (ARGUMENT_INPUTS). Checked against audited release trials (sys.addaudithook on `open` in
         every Python step, the stage read off the stack: 2026-10-29, and 2026-10-30 for BAKE.17 / FEAT.163). Only data/world/world.json
         (store_check's map warning in run.sh) is read under data/ and is no input. A tag says where a file is first opened; where a
         change counts is the story passes' (the story passes run read..fine_field before the bake, so a file read there counts
         from `read`)."""
from __future__ import annotations

import argparse
import fnmatch
import json
import os
import sys

from bake.inputs import hand_layers
from bake.shared import code_ran, data_sums, found_layer, hand_layer_files, keyed_table
from bake.shared.manifest import PROJECT, OUTPUTS, SCHEMA, code_trigger_paths, file_sha, key, knobs, godot_reach, release_commits, stamp_code, step_row, tree_sums

VIEWED = tuple(keyed_table.TABLES)
PART = data_sums.PART

INPUTS = {
    "data/world/bake.json": "read",                       # the recipe
    found_layer.REL: "read",
    "data/vocab/step_words.json": "read",                  # bake/shared/vocab.py, read when bake/land/story.py and planes_faces.py are imported
    "data/vocab/terrain_kinds.json": "read",               # bake/shared/vocab.py (bake/shared/common.py WATER_TERRAINS, at import)
    "data/vocab/directions.json": "read",                  # bake/shared/vocab.py, at import: the compass of most bake modules and the reading facts'
                                                           # rules (bake/facts/terrain_facts.py; tests/test_transform_rules.py's open() audit)
    "data/vocab/landform_words.json": "read",              # bake/shared/lexicon.py, the one landform lexicon (FEAT.226): land_compile at the bake's
                                                           # start (world_bake.py land_objects()), the sides' hill words
    "data/overlays/readings_ceilings.json": "read",        # land_compile's inputs (land_world.load(): ceilings, places, the readings),
                                                           # compiled at the bake's start into OUT/landform_groups.json, room_land.json
    "data/overlays/readings_places.json": "read",          # bake/land/fine.py (planes) and land_compile (the bake's start)
    "data/overlays/readings_land.json.gz": "read",         # land_compile (the bake's start): the land reading's form, rock and sides
    "data/overlays/readings_places_over.json": "planes",
    "data/overlays/house_census.json": "read",            # FIX.797 H1: the census's models, through the Godot steps' settle house_floors
    "data/overlays/readings_skies.json": "planes",
    "data/overlays/readings_instances.json": "read",       # bake/planes/sites.py (the planes stage); bake/inputs/folk.py's people step (a site reading's people), before Godot
    "data/folk_sizes.json": "read",                        # bake/inputs/folk.py: the people rows (the people step, before Godot) and their sizes
    "data/overlays/regions.json": "read",                  # bake/inputs/regions.py; bake/inputs/folk.py's people step (a room's area's and region's people), before Godot
    "data/world/pandora_areas.json": "solve",
    "data/world/relief.json": "solve",
    "data/world/map_lineage.json": "read",
    "data/world/readings/": "read",                        # land_compile (the bake's start), the side kinds' readings, and the reading facts
                                                           # step (bake/facts/transform_facts.py) before the bake -> reading_facts.json (arg:readings)
    "data/overlays/*.json": "planes",                      # the side kinds' hand sides: every overlay's rooms' `boundaries` but
                                                           # readings_sides.json (PART_SUMS: readings_sides.hand_sides())
    "data/overlays/massifs.json": "planes",                # the planes stage (planes_faces_stage.py, massifs.py)
    "data/sides/barrier_words.json": "planes",             # the planes stage's side-kinds stage (tools/side_kinds.py stage(), BAKE.12):
    "data/overlays/sides_hand.json": "solve",              # FIX.798 call C: a face line's height statement is a story bound (bake/side_plan/side_hand.py
                                                           # faces_across(), room_heights()); the planes' side kinds read it again. The side
                                                           # kinds' table is made on the bake's own land, not read from a file; these are
    "data/overlays/place_culture.json": "read",            # tools/place_culture.py's spread: bake/inputs/folk.py's people step (a room's people), before Godot
    "data/overlays/readings_place.json": "planes",         # its words, the hand's lines and the waterfronts (the layers' hand sides are
                                                           # readings.json, layout_hand.json, sea_sides_hand.json, listed here)
    keyed_table.PIECES: "solve",
    "data/vocab/road_words.json": "planes",                # bake/surface/road_surfaces.py (the cover stage): a way's words to its road surface
    "data/props/aloft_tree.json": "read",
    "data/props/side_families.json": "planes",             # FIX.963: bake/side_pieces/side_variants.py, a side piece's model by its family (side_pieces.after_planes)
    "data/props/mouth_frames.json": "planes",              # bake/planes/mouth_frames.py: the cave mouths' frame models (mouth_land.py)
    "data/props/wall_kits.json": "fine_field",
    "data/cave_shell_waves.json": "planes",                # FEAT.212: the caves the shell draws (bake/cave_shell/step.py in_bake(), after the planes)
    "data/cave_shell_pilot.json": "planes",                # FEAT.212: the shell's hand table (a room's finish, shape, tone, a place's rock)
    "data/props/murals.json": "planes",                    # FEAT.212: the sides wall art is on, where the shell dresses a flat face
    "data/world/features.json.gz": "planes",               # land_features.py
    "data/floor_kinds.json": "planes",                     # bake/rooms/room_floors.py: the table of the floors the game has a texture for
    "data/world_overlay.json": "planes",
    "data/overlays/readings_water.json": "planes",
    "data/overlays/rock_hand.json": "planes",
    "data/vocab/cover_areas.json": "planes",
    "data/vocab/desolation_words.json": "fine_field",
    "data/props/hobbit_holes.json": "planes",
    "data/model_doors.json": "planes",
    "data/house_kit/house_types.json": "planes",
    "data/house_kit/plain_houses.json": "planes",
    "data/house_kit/plot_houses.json": "planes",
    "data/vocab/room_words.json": "fine_field",
    "data/course_heights.json": "read",
    "data/tree_heights.json": "read",
    "data/overlays/readings_materials.json": "read",       # bake/inputs/folk.py's people step (a room's own reading of its people), before Godot; bake/rooms/room_floors.py
    "data/overlays/pandora_seed.json": "read",
    "data/overlays/relief_climbs.json": "read",
    "data/overlays/relief_scale.json": "read",
    "data/overlays/readings_light.json": "read",
    "data/overlays/readings_mist.json": "read",
    "data/overlays/readings_ground.json": "read",
    "data/overlays/places_envelopes.json": "read",
    "data/overlays/readings_climbs.json": "read",
}
# the hand's layers, named once in bake/inputs/hand_layers.py (BAKE.8: its LAYERS; the only module that names their files)
# (FEAT.137 P3: the landmarks layer is an input since its `fall` facts compile into the story's solve and the water stage, world_bake.py
# bake_water_falls(); a layer read only by verify's verdicts would wait here)
NOT_YET_INPUTS = ()
# each layer with the stage that first opens it (the 2026-10-30 audit; `read` for a layer not seen; land and sea_sides `read`: land_compile
# at the bake's start keeps a canyon wall off their open-water sides, FEAT.289)
HAND_STAGES = {"growth": "planes", "heights": "solve", "land": "read", "rivers": "land", "sea_sides": "read", "facts": "solve", "layout": "read",
               "readings": "solve", "landmarks": "solve",
               "instances": "read",       # bake/inputs/folk.py's people step, before the Godot steps (O1); bake/planes/sites.py at the planes stage
               "gems": "solve",
               "play_zones": "planes"}    # FEAT.268: bake/play_zones.py, at the start of the planes stage (beside the sites)           # FEAT.287: an AWAY gem's bed is a node of the height solve (bake/sockets/gem_nodes.py), the beds plates of the surface
INPUTS.update({os.path.relpath(hand_layer_files.path_of(layer), PROJECT).replace(os.sep, "/"): HAND_STAGES.get(layer, "read") for layer in hand_layer_files.LAYERS
               if layer not in NOT_YET_INPUTS})
INPUTS["data/overlays/readings_sides.json"] = "read"
INPUTS.update({rel: "read" for rel in step_row("props").data if rel not in INPUTS})
NOT_READ = tuple(os.path.relpath(hand_layer_files.path_of(layer), PROJECT).replace(os.sep, "/") for layer in NOT_YET_INPUTS)
ARGUMENT_INPUTS = {"map": "read", "arda": "fit",
                   "front_stairs": "planes",
                   "people": "read",
                   "recipe": "read", "found": "read", "spaces": "read", "statements": "solve", "facts_hand": "solve",
                   "pandora_areas": "solve",
}


def source_arguments(map_path=None):
    """The arguments every step reads outside the project: the map (default paths.map_path())."""
    from bake.shared import paths
    return {"map": map_path or paths.map_path()}


@code_ran.for_caller
def _found_sum(path):
    """found.json by what the bake reads of it (bake/shared/found_layer.py): a rewrite that changes no part of its view leaves the bake fresh."""
    from bake.shared.found_layer import digest, exact, load
    return digest(load(path, parse=exact))


@code_ran.for_caller
def _waterfall_sum(path):
    """An overlay by the rooms' `waterfall` alone (bake/water/mouth_water.py waterfalls()): the one part the bake reads of it."""
    from bake.water.mouth_water import waterfalls
    try:
        with open(path) as handle:
            doc = json.load(handle)
    except ValueError:
        return file_sha(path)
    return "falls:" + key(waterfalls(doc))


@code_ran.for_caller
def _water_readings_sum(path):
    """readings_water.json by what its readers read: the planes stage's falls (bake/water/mouth_water.py waterfalls()) and the rooms step's
    layer (bake/room_rules/room_facts/overlay.py layer_read())."""
    from bake.water.mouth_water import waterfalls
    from bake.room_rules.room_facts.overlay import layer_read
    try:
        with open(path) as handle:
            doc = json.load(handle)
    except ValueError:
        return file_sha(path)
    return "water:" + key({"falls": waterfalls(doc), "layer": layer_read(doc)})


@code_ran.for_caller
def _hand_sides_sum(project):
    """The hand sides the planes stage's side kinds read (tools/readings_sides.py build(): every overlay's rooms' `boundaries` but its
    own layer's), as one key: an overlay edit outside its rooms' boundaries is no change of the bake's input."""
    import glob
    from bake.inputs.readings_sides import hand_sides
    folder = os.path.join(project, "data", "overlays")
    paths = [p for p in sorted(glob.glob(os.path.join(folder, "*.json")))
             if os.path.relpath(p, project).replace(os.sep, "/") != "data/overlays/readings_sides.json"]
    return "sides:" + key({k: {side: list(v) for side, v in sorted(sides.items())} for k, sides in hand_sides(paths).items()})


def picked(doc, fields):
    """The part of `doc` that `fields` name (FIELD_PARTS): each a dotted path of keys, `*` every key of a level; a row that holds none is left out."""
    out = {}
    for field in fields:
        _pick(out, doc, field.split("."))
    return out


def _pick(out, doc, path):
    for name in doc if path[0] == "*" else path[:1]:
        if name in doc and len(path) == 1:
            out[name] = doc[name]
        elif isinstance(doc.get(name), dict):
            part = out.get(name, {})
            _pick(part, doc[name], path[1:])
            if part:
                out[name] = part


@code_ran.for_caller
def _fields_sum(path, fields):
    """A layer by the fields one step takes from it (FIELD_PARTS)."""
    try:
        with open(path, encoding="utf-8") as handle:
            doc = json.load(handle)
    except ValueError:
        return file_sha(path)
    return "part:" + key(picked(doc, fields))


@code_ran.for_caller
def input_sums(arguments=None, project=PROJECT, *, names=None):
    """{input name: sha256} of INPUTS (a folder by its files' sums; a file PART_SUMS names by the part the bake reads; a keyed table, VIEWED,
    by its bytes read as the machinery reads, data_sums.file_sha(), so no step that writes this record is keyed by the whole table; a name of
    FIELD_PARTS, `<file>#<part>`, by the fields one step takes from the file) and of
    ARGUMENT_INPUTS named in `arguments` ({name: path or None}; "arg:<name>" in the result). A missing file is "missing"."""
    sums = {}
    for rel in INPUTS if names is None else names:
        path = os.path.join(project, rel.partition(PART)[0])
        if rel in PATTERN_SUMS:
            sums[rel] = PATTERN_SUMS[rel](project)
        elif rel in VIEWED:
            sums[rel] = data_sums.file_sha(path)
        elif not os.path.exists(path):
            sums[rel] = "missing"
        elif rel.endswith("/"):
            sums[rel] = key(tree_sums(path))
        elif PART in rel:
            sums[rel] = _fields_sum(path, FIELD_PARTS[rel])
        else:
            sums[rel] = PART_SUMS.get(rel, file_sha)(path)
    for name, path in sorted((arguments or {}).items()):
        if name not in ARGUMENT_INPUTS or not path:
            continue
        if path == os.devnull or path == "off":
            sums["arg:" + name] = path
        elif not os.path.exists(path):
            sums["arg:" + name] = "missing"
        else:
            sums["arg:" + name] = key(tree_sums(path)) if os.path.isdir(path) else ARGUMENT_PART_SUMS.get(name, file_sha)(path)
    return sums


@code_ran.for_caller
def write(out, arguments, say=None, project=PROJECT):
    """OUT/manifest.json: the inputs' sums, the knobs seen and every output's sha256 and bytes. Files in OUT that
    OUTPUTS does not name are listed under `undeclared` (and said), except in the project's data/world, which holds the hand's
    files, the readings and the play-written exits beside the bake's."""
    return _write(out, input_sums(arguments, project), {}, [out], say, project)


@code_ran.for_caller
def write_release(release, out, say=None, project=PROJECT):
    """Release step 9: OUT/manifest.json of the release whose files RELEASE holds (the release steps' files, the world bake's manifest.json
    among them): OUT holds manifest.json alone, the twins are the steps' own. Its inputs
    are the world bake's manifest's, the bake that read them; its code is every earlier step's record of the code it ran (RELEASE/done/,
    bake/step_folders.py ran_of()); the knobs and every output's sum are this run's."""
    path = os.path.join(release, "manifest.json")
    if not os.path.isfile(path):
        raise FileNotFoundError("%s: no manifest.json of the world bake (release step 7)" % release)
    with open(path) as handle:
        inputs = json.load(handle)["inputs"]
    from bake import step_folders
    return _write(out, inputs, step_folders.ran_records(os.path.join(release, step_folders.DONE_LINKS)), [release, out], say, project)


@code_ran.for_caller
def _write(out, inputs, code, folders, say, project):
    outputs, undeclared = {}, []
    beside = os.path.realpath(out) == os.path.realpath(os.path.join(project, "data", "world"))
    for name in sorted({name for folder in folders for name in os.listdir(folder)}):
        path = [os.path.join(folder, name) for folder in folders if os.path.lexists(os.path.join(folder, name))][-1]
        if not os.path.isfile(path) or name == "manifest.json" or name.endswith((".part", ".tmp")):
            continue
        if name in OUTPUTS:
            outputs[name] = {"sha256": file_sha(path), "bytes": os.path.getsize(path)}
        elif not beside:
            undeclared.append(name)
    record = {"schema": SCHEMA, "inputs": inputs, "code": code, "knobs": knobs(),
              "outputs": outputs, "missing": sorted(set(n for n, (k, _r) in OUTPUTS.items() if k == "world") - set(outputs)),
              "undeclared": undeclared}
    record["key"] = key({"inputs": record["inputs"], "code": record["code"]})
    if undeclared and say:
        say("  manifest: files the manifest does not name: %s" % ", ".join(undeclared))
    tmp = os.path.join(out, "manifest.json.%d.part" % os.getpid())
    with open(tmp, "w") as handle:
        json.dump(record, handle, indent=1, sort_keys=True)
        handle.write("\n")
    os.replace(tmp, os.path.join(out, "manifest.json"))
    return record


def trigger_paths():
    """Every path under the project whose change can change a bake: INPUTS (folders end in `/`) and the code of every step."""
    return set(INPUTS) | code_trigger_paths()


def is_godot(path, reach=None):
    """Whether a change of `path` is in the Godot reach (godot_reach()) and no bake trigger: it can change the Godot steps' outputs; its
    own gate kind, `godot`."""
    return path.replace(os.sep, "/") in (godot_reach() if reach is None else reach)


def kind_of_path(path, triggers=None, reach=None):
    """bake (an input or Python code of the bake), godot (the Godot steps' reach only) or not."""
    if is_bake(path, triggers):
        return "bake"
    return "godot" if is_godot(path, reach) else "not"


def is_bake(path, triggers=None):
    """Whether a change of `path` (under the project) can change a bake: an input or the bake's code, never an output. The Godot reach
    is not here (is_godot)."""
    triggers = trigger_paths() if triggers is None else triggers
    path = path.replace(os.sep, "/")
    if path in NOT_READ:
        return False
    if path in triggers:
        return True
    return any(t.endswith("/") and path.startswith(t) for t in triggers) or any(fnmatch.fnmatch(path, t) for t in triggers if "*" in t)


@code_ran.for_caller
def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    sub = parser.add_subparsers(dest="command", required=True)
    kind = sub.add_parser("kind")
    kind.add_argument("paths", nargs="+")
    stamp = sub.add_parser("stamp")
    stamp.add_argument("--map", default=None)
    stamp.add_argument("--manifest", required=True)
    stamp.add_argument("files", nargs="*", help="more files the stamp holds (by their bytes)")
    sub.add_parser("files")
    sub.add_parser("commits", help="the files a release commits, one line (bake/release.sh)")
    release = sub.add_parser("release", help="release step 9: OUT/manifest.json and the game's files of the release in RELEASE (write_release())")
    release.add_argument("release")
    release.add_argument("--out", required=True)
    args = parser.parse_args(argv)
    if args.command == "release":
        record = write_release(args.release, args.out, say=print)
        print("  manifest: %d outputs, key %s" % (len(record["outputs"]), record["key"][:12]))
        return 0
    if args.command == "commits":
        print(" ".join(release_commits()))
        return 0
    if args.command == "kind":
        triggers, reach = trigger_paths(), godot_reach()
        for path in args.paths:
            print("%s %s" % (kind_of_path(path, triggers, reach), path))
        return 0
    if args.command == "stamp":
        parts = {"inputs": input_sums({"map": args.map}), "code": stamp_code(args.manifest)}
        parts.update({"file " + p: file_sha(p) if os.path.exists(p) else "missing" for p in args.files})
        print(key(parts))
        return 0
    for rel in sorted(INPUTS):
        print("input  " + rel)
    for path in sorted(trigger_paths() - set(INPUTS)):
        print("code   " + path)
    for path in sorted(godot_reach() - trigger_paths()):
        print("godot  " + path)
    for name in sorted(OUTPUTS):
        print("output " + name)
    return 0


# input -> its sum where the bake reads only a part of the file (the default: the file's sha256); a pattern's sum takes the project
PART_SUMS = {found_layer.REL: _found_sum, "data/world_overlay.json": _waterfall_sum,
             "data/overlays/readings_water.json": _water_readings_sum}
FIELD_PARTS = {
    "data/overlays/readings_materials.json#states_and_floors": (
        "rooms.*.materials.state", "rooms.*.materials.culture", "rooms.*.materials.floor", "rooms.*.materials.how.floor"),
    "data/overlays/readings_ceilings.json#cave": ("rooms.*.ceiling_unseen", "rooms.*.ceiling_rise"),
    "data/overlays/places_envelopes.json#cave": ("rooms.*.ceiling_unseen", "rooms.*.envelope"),
    "data/overlays/layout_hand.json#below": ("spaces.*.below",),
    "data/overlays/regions.json#town_edges": ("areas.*.town_edge", "areas.*.region", "regions.*.filler", "regions.*.biome"),
    "data/overlays/regions.json#land": (
        "terrain.*.ground_color", "regions.*.land", "areas.*.region", "areas.*.land", "rooms.*.region", "rooms.*.land"),
    "data/overlays/readings.json#side_kinds": ("rooms.*.side_kinds.*.kind", "rooms.*.side_kinds.*.cliff"),
    "data/overlays/readings_sides.json#side_kinds": ("rooms.*.side_kinds.*.kind", "rooms.*.side_kinds.*.cliff"),
}
PATTERN_SUMS = {"data/overlays/*.json": _hand_sides_sum}
ARGUMENT_PART_SUMS = {"found": _found_sum}


if __name__ == "__main__":
    sys.exit(main())
